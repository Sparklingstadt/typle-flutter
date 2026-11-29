import 'package:collection/collection.dart';

import 'models.dart';
import 'hangul.dart';
import 'nfc_pairs.dart';
import 'records.dart' show PracticeMode;
import 'support.dart';
import 'typing.dart';

// src/lib/writing.ts: Typle Handwriting。各単語の `display` を手で写し、1 語ずつ判定する。

/// 印をつけたリストを手書きで認識する言語（src/lib/wordLists.ts の WRITING_LANGUAGES）。
/// [value] が保存の文字列。
enum WritingLanguage {
  en('en'),
  ja('ja'),
  zhHans('zh-Hans'),
  zhHant('zh-Hant'),
  ko('ko'),
  fr('fr'),
  de('de'),
  es('es'),
  ru('ru'),
  cs('cs');

  final String value;
  const WritingLanguage(this.value);

  static WritingLanguage? fromValue(String value) {
    for (final l in values) {
      if (l.value == value) {
        return l;
      }
    }
    return null;
  }
}

/// 手書きで練習できるリストの印。許すのは `language` だけ（isWritingMark）。
class WritingMark {
  final WritingLanguage language;

  const WritingMark({required this.language});

  factory WritingMark.fromJson(Map<String, Object?> json) {
    if (json.length != 1 || !json.containsKey('language')) {
      throw const FormatException('writing has only a language');
    }
    final value = json['language'];
    final language = value is String ? WritingLanguage.fromValue(value) : null;
    if (language == null) {
      throw const FormatException('unknown writing language');
    }
    return WritingMark(language: language);
  }

  Map<String, Object?> toJson() => {'language': language.value};

  @override
  bool operator ==(Object other) =>
      other is WritingMark && other.language == language;

  @override
  int get hashCode => language.hashCode;
}

const _spaceless = {
  WritingLanguage.ja,
  WritingLanguage.zhHans,
  WritingLanguage.zhHant,
};

/// Unicode の White_Space（Swift の `scalar.properties.isWhitespace`）。
bool _isWhitespace(int c) =>
    (c >= 0x9 && c <= 0xD) ||
    c == 0x20 ||
    c == 0x85 ||
    c == 0xA0 ||
    c == 0x1680 ||
    (c >= 0x2000 && c <= 0x200A) ||
    c == 0x2028 ||
    c == 0x2029 ||
    c == 0x202F ||
    c == 0x205F ||
    c == 0x3000;

/// 正規化 C（NFC）。Dart には正規化がまったくなく、依存も足せないので、書く文字で要る分だけを移す：
/// (1) それ自体が別の文字になる文字（互換漢字・Ω・Å・K など、[nfcSingletons]）、
/// (2) 基底文字 + 結合文字（ラテン・キリル・ギリシャ・かなの濁点など、[nfcPairs]。合成した文字も基底なので重ねた並びも引ける）、
/// (3) ハングルの字母（計算）。表は scripts/gen-nfc-pairs.mjs が作る。
/// 移していないもの：U+3200 以降の基底文字と U+0300–036F・かなの濁点以外の結合文字の合成（インド系文字など）、
/// 結合文字の正準順序への並べ替え（連鎖の表で足りる範囲を超えて結合クラスの違う記号を重ねた並び）。
List<int> _compose(Iterable<int> input) {
  const sBase = hangulSBase, lBase = hangulLBase, vBase = hangulVBase;
  const tBase = hangulTBase;
  const lCount = hangulLCount, vCount = hangulVCount, tCount = hangulTCount;
  final out = <int>[];
  for (final c in input.expand((c) => nfcSingletons[c] ?? [c])) {
    if (out.isNotEmpty) {
      final last = out.last;
      // ハングル: L + V、LV + T。
      if (last >= lBase &&
          last < lBase + lCount &&
          c >= vBase &&
          c < vBase + vCount) {
        out[out.length - 1] =
            sBase + ((last - lBase) * vCount + (c - vBase)) * tCount;
        continue;
      }
      if (last >= sBase &&
          last < sBase + lCount * vCount * tCount &&
          (last - sBase) % tCount == 0 &&
          c > tBase &&
          c < tBase + tCount) {
        out[out.length - 1] = last + (c - tBase);
        continue;
      }
      final composed = nfcPairs[last]?[c];
      if (composed != null) {
        out[out.length - 1] = composed;
        continue;
      }
    }
    out.add(c);
  }
  return out;
}

/// [_compose] の届く範囲での NFC。Swift の String の比較（正準等価）の代わりに使う。
String composedText(String text) => String.fromCharCodes(_compose(text.runes));

/// NFC・前後と間の空白を 1 つの空白に。書くのに空白を使わない言語では空白なし。
String normalizeWriting(String text, {required WritingLanguage language}) {
  final composed = _compose(text.runes);
  final parts = <String>[];
  var current = <int>[];
  for (final c in composed) {
    if (_isWhitespace(c)) {
      if (current.isNotEmpty) {
        parts.add(String.fromCharCodes(current));
      }
      current = [];
    } else {
      current.add(c);
    }
  }
  if (current.isNotEmpty) {
    parts.add(String.fromCharCodes(current));
  }
  return parts.join(_spaceless.contains(language) ? '' : ' ');
}

/// 候補を前から、打つ 1 文字ずつ読む。候補は使い切ること。
bool _matchesOne(
  List<String> candidate,
  List<String> target,
  TypingOptions options,
) {
  var p = 0;
  String fold(String value) => options.ignoreCase ? value.toLowerCase() : value;
  bool same(String a, String b) => fold(a) == fold(b);
  String slice(int count) => candidate
      .sublist(
        p < candidate.length ? p : candidate.length,
        p + count < candidate.length ? p + count : candidate.length,
      )
      .join();
  for (final t in target) {
    if (p < candidate.length &&
        matchesCharacter(candidate[p], t, options: options)) {
      p += 1;
      continue;
    }
    if (!options.ignoreAccents) {
      return false;
    }
    if (t == 'ß' || t == 'ẞ') {
      if (!same(slice(2), t == 'ß' ? 'ss' : 'SS')) {
        return false;
      }
      p += 2;
      continue;
    }
    final alternative = cyrillicAlternatives(
      options.ignoreCase ? t.toLowerCase() : t,
    ).firstWhereOrNull((a) => same(slice(a.runes.length), a));
    if (alternative == null) {
      return false;
    }
    p += alternative.runes.length;
  }
  return p == candidate.length;
}

bool matchesWriting(
  List<String> candidates, {
  required String target,
  required WritingLanguage language,
  TypingOptions options = const TypingOptions(),
}) {
  final expected = codePoints(normalizeWriting(target, language: language));
  return candidates.any(
    (c) => _matchesOne(
      codePoints(normalizeWriting(c, language: language)),
      expected,
      options,
    ),
  );
}

/// 時計を動かす：最初の呼び出しで始め、止めていたら続ける。
TypingSession startWriting(TypingSession session, {required double now}) {
  if (session.finishedAt != null) {
    return session;
  }
  var resumed = resumeSession(session, now);
  if (resumed.startedAt == null) {
    resumed = resumed.copyWith(startedAt: now);
  }
  return resumed;
}

TypingSession _advance(TypingSession session, List<Word> words, double now) {
  if (session.index >= words.length - 1) {
    return session.copyWith(finishedAt: now);
  }
  return session.copyWith(index: session.index + 1, input: '');
}

/// 合えば次へ。合わないのは、書き手が求めた（explicit、例：Return）うえで何か書いてあるときだけ数える。
/// 黙って認識した結果がまだ合わないときは何も変えない。
TypingSession judgeWriting(
  TypingSession session, {
  required List<Word> words,
  required List<String> candidates,
  required double now,
  required WritingLanguage language,
  required TypingOptions options,
  required bool explicit,
}) {
  if (session.finishedAt != null || session.index >= words.length) {
    return session;
  }
  if (matchesWriting(
    candidates,
    target: words[session.index].display,
    language: language,
    options: options,
  )) {
    final started = startWriting(session, now: now);
    return _advance(
      started.copyWith(attempts: started.attempts + 1, missed: false),
      words,
      now,
    );
  }
  if (!explicit ||
      !candidates.any(
        (c) => normalizeWriting(c, language: language).isNotEmpty,
      )) {
    return session;
  }
  final started = startWriting(session, now: now);
  final typed =
      candidates
          .where((c) => normalizeWriting(c, language: language).isNotEmpty)
          .firstOrNull ??
      '';
  return started.copyWith(
    wordMistakes: noteMistake(started, wrong: (position: null, typed: typed)),
    attempts: started.attempts + 1,
    mistakes: started.mistakes + 1,
    missed: true,
  );
}

TypingSession skipWord(
  TypingSession session, {
  required List<Word> words,
  required double now,
}) {
  if (session.finishedAt != null || session.index >= words.length) {
    return session;
  }
  final started = startWriting(session, now: now);
  return _advance(
    started.copyWith(
      wordMistakes: noteMistake(started, skipped: true),
      attempts: started.attempts + 1,
      mistakes: started.mistakes + 1,
      missed: false,
    ),
    words,
    now,
  );
}

/// リストの練習のしかた（src/lib/writingMode.ts の practiceMode）：印のないリストは、前に何を選んでいても打つ。
PracticeMode practiceMode(WordList? list, {required bool writing}) =>
    list?.writing != null && writing
    ? PracticeMode.writing
    : PracticeMode.normal;

/// 認識の候補。各行の候補（よいものから）すべて、そして複数行に読んだときは各行の先頭を順に、空白なし・ありでつないだもの。
List<String> writingCandidates(List<List<String>> lines) {
  final candidates = [for (final l in lines) ...l];
  final tops = [
    for (final l in lines)
      if (l.isNotEmpty) l.first,
  ];
  if (tops.length > 1) {
    candidates.addAll([tops.join(), tops.join(' ')]);
  }
  final seen = <String>{};
  return candidates.where(seen.add).toList();
}

/// 認識を始めたときの回・単語・画。どれかが変わっていたら結果は古い：書き足す・消す・飛ばす・合う・やり直すで古くなる。
class RecognitionToken {
  final int run;
  final int index;
  final int generation;

  const RecognitionToken({
    required this.run,
    required this.index,
    required this.generation,
  });

  @override
  bool operator ==(Object other) =>
      other is RecognitionToken &&
      other.run == run &&
      other.index == index &&
      other.generation == generation;

  @override
  int get hashCode => Object.hash(run, index, generation);
}
