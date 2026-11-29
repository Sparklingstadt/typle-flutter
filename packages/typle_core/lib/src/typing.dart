import 'dart:math';

import 'package:collection/collection.dart';

import 'latin_bases.dart';
import 'models.dart';
import 'romaji.dart';
import 'support.dart';

const Object _unset = Object();

/// リストを 1 回打つ間の状態（src/lib/typing.ts）。時刻は 1970 年からのミリ秒。
class TypingSession {
  final int index;
  final String input;
  final double? startedAt;
  final double? finishedAt;
  final int attempts;
  final int mistakes;

  /// 練習を途中で止めた時刻。再開するまで時計は進まない。
  final double? pausedAt;

  /// 最後のキーが次の文字に合わなかった（手書きでは、最後の判定が合わなかった）。正しい文字を打つ・
  /// 単語を判定し直す・次の単語に進むまで印が残る。
  final bool missed;

  /// 今のかなに受け付けたキーのうち、まだ 1 つのかなにならないもの。かなになったものだけが input に入る。
  final String pendingKana;

  /// 今の単語に受け付けたローマ字のキーすべて（案内用）。次の単語に進むと消える。
  final String romajiTyped;

  /// ß を 2 つのキーで打つときの 1 つ目の s を受け付けた。input は打つ文字の位置のまま。
  final bool pendingSharpS;

  /// 今のキリル文字に受け付けたラテン文字のキー（簡易入力）。1 文字になったものだけが input に入る。
  final String pendingCyrillic;

  /// 今の単語の答えを見た（思い出して打つ）。次の単語に進むと消える。
  final bool revealed;

  /// この練習で間違えた単語。練習した順。結果と記録に使う。
  final List<WordMistake> wordMistakes;

  const TypingSession({
    this.index = 0,
    this.input = '',
    this.startedAt,
    this.finishedAt,
    this.attempts = 0,
    this.mistakes = 0,
    this.pausedAt,
    this.missed = false,
    this.pendingKana = '',
    this.romajiTyped = '',
    this.pendingSharpS = false,
    this.pendingCyrillic = '',
    this.revealed = false,
    this.wordMistakes = const [],
  });

  /// 渡した項目だけ変える。null を渡すと null にする（startedAt・finishedAt・pausedAt）。
  TypingSession copyWith({
    int? index,
    String? input,
    Object? startedAt = _unset,
    Object? finishedAt = _unset,
    int? attempts,
    int? mistakes,
    Object? pausedAt = _unset,
    bool? missed,
    String? pendingKana,
    String? romajiTyped,
    bool? pendingSharpS,
    String? pendingCyrillic,
    bool? revealed,
    List<WordMistake>? wordMistakes,
  }) => TypingSession(
    index: index ?? this.index,
    input: input ?? this.input,
    startedAt: identical(startedAt, _unset)
        ? this.startedAt
        : (startedAt as num?)?.toDouble(),
    finishedAt: identical(finishedAt, _unset)
        ? this.finishedAt
        : (finishedAt as num?)?.toDouble(),
    attempts: attempts ?? this.attempts,
    mistakes: mistakes ?? this.mistakes,
    pausedAt: identical(pausedAt, _unset)
        ? this.pausedAt
        : (pausedAt as num?)?.toDouble(),
    missed: missed ?? this.missed,
    pendingKana: pendingKana ?? this.pendingKana,
    romajiTyped: romajiTyped ?? this.romajiTyped,
    pendingSharpS: pendingSharpS ?? this.pendingSharpS,
    pendingCyrillic: pendingCyrillic ?? this.pendingCyrillic,
    revealed: revealed ?? this.revealed,
    wordMistakes: wordMistakes ?? this.wordMistakes,
  );

  @override
  bool operator ==(Object other) =>
      other is TypingSession &&
      other.index == index &&
      other.input == input &&
      other.startedAt == startedAt &&
      other.finishedAt == finishedAt &&
      other.attempts == attempts &&
      other.mistakes == mistakes &&
      other.pausedAt == pausedAt &&
      other.missed == missed &&
      other.pendingKana == pendingKana &&
      other.romajiTyped == romajiTyped &&
      other.pendingSharpS == pendingSharpS &&
      other.pendingCyrillic == pendingCyrillic &&
      other.revealed == revealed &&
      const ListEquality<WordMistake>().equals(
        other.wordMistakes,
        wordMistakes,
      );

  @override
  int get hashCode => Object.hash(
    index,
    input,
    startedAt,
    finishedAt,
    attempts,
    mistakes,
    pausedAt,
    missed,
    pendingKana,
    romajiTyped,
    pendingSharpS,
    pendingCyrillic,
    revealed,
    const ListEquality<WordMistake>().hash(wordMistakes),
  );

  @override
  String toString() =>
      'TypingSession(index: $index, input: $input, attempts: $attempts, mistakes: $mistakes, missed: $missed)';
}

/// 練習の 1 語がどう間違ったか。`count` は間違えたキー（タイピング）か間違えた答え（手書き）の数。
/// `position` と `typed` は最初の誤打：打つはずだった文字の位置と、代わりに押したキー。答えを見た
/// （思い出して打つ）・飛ばした（手書き）だけで、誤打のない語も載る。
class WordMistake {
  final int index;
  final int count;
  final int? position;
  final String? typed;
  final bool revealed;
  final bool skipped;

  const WordMistake({
    required this.index,
    required this.count,
    this.position,
    this.typed,
    this.revealed = false,
    this.skipped = false,
  });

  WordMistake _with({
    int? count,
    int? position,
    String? typed,
    bool? revealed,
    bool? skipped,
  }) => WordMistake(
    index: index,
    count: count ?? this.count,
    position: position ?? this.position,
    typed: typed ?? this.typed,
    revealed: revealed ?? this.revealed,
    skipped: skipped ?? this.skipped,
  );

  @override
  bool operator ==(Object other) =>
      other is WordMistake &&
      other.index == index &&
      other.count == count &&
      other.position == position &&
      other.typed == typed &&
      other.revealed == revealed &&
      other.skipped == skipped;

  @override
  int get hashCode =>
      Object.hash(index, count, position, typed, revealed, skipped);

  @override
  String toString() =>
      'WordMistake(index: $index, count: $count, position: $position, typed: $typed, revealed: $revealed, skipped: $skipped)';
}

/// 動いている練習の時計を止める。最初の文字の前、最後の文字の後は止めるものがない。
TypingSession pauseSession(TypingSession session, double now) {
  if (session.startedAt == null ||
      session.finishedAt != null ||
      session.pausedAt != null) {
    return session;
  }
  return session.copyWith(pausedAt: now);
}

/// 止めていた間だけ startedAt を進める。経過時間・速さ・記録する時間から止めた間が抜ける。
TypingSession resumeSession(TypingSession session, double now) {
  final pausedAt = session.pausedAt;
  final startedAt = session.startedAt;
  if (pausedAt == null || startedAt == null) return session;
  return session.copyWith(
    startedAt: startedAt + max(0.0, now - pausedAt),
    pausedAt: null,
  );
}

/// ここまでの練習のミリ秒。終わっていれば終わりまで、止めていれば止めた時刻まで。
double elapsedTime(TypingSession session, double now) {
  final startedAt = session.startedAt;
  if (startedAt == null) return 0;
  return max(0.0, (session.finishedAt ?? session.pausedAt ?? now) - startedAt);
}

class TypingOptions {
  /// かんたん入力: アクセント付き・キリル文字をラテン文字で、ß を ss で、¿ を ? で打てる。
  final bool ignoreAccents;

  /// 大文字と小文字を同じ文字として扱う（a と A、É と é）。
  final bool ignoreCase;

  const TypingOptions({this.ignoreAccents = false, this.ignoreCase = false});

  @override
  bool operator ==(Object other) =>
      other is TypingOptions &&
      other.ignoreAccents == ignoreAccents &&
      other.ignoreCase == ignoreCase;

  @override
  int get hashCode => Object.hash(ignoreAccents, ignoreCase);
}

/// ラテン文字のブロック（`\p{Script=Latin}` 相当。Swift の latinRanges と同じ）。
const List<(int, int)> _latinRanges = [
  (0x41, 0x5A),
  (0x61, 0x7A),
  (0xAA, 0xAA),
  (0xBA, 0xBA),
  (0xC0, 0xD6),
  (0xD8, 0xF6),
  (0xF8, 0x24F),
  (0x250, 0x2AF),
  (0x1D00, 0x1D7F),
  (0x1E00, 0x1EFF),
  (0x2C60, 0x2C7F),
  (0xA720, 0xA7FF),
  (0xAB30, 0xAB6F),
  (0xFF21, 0xFF3A),
  (0xFF41, 0xFF5A),
];

bool _inRanges(List<(int, int)> ranges, int v) {
  for (final (a, b) in ranges) {
    if (v >= a && v <= b) return true;
  }
  return false;
}

/// 記号やアクセントを外したラテン文字。ラテン文字以外は null。ラテン文字だけを畳む。
/// か のようなかなも基底と濁点に分かれるが、が を か とは数えない。
///
/// Dart の標準ライブラリには正規化がないので、Swift の `decomposedStringWithCanonicalMapping`
/// の代わりに、Node の NFD から作った表（latin_bases.dart）を使う。
String? latinBase(String char) {
  final base = <int>[];
  for (final v in char.runes) {
    if (_inRanges(combiningMarkRanges, v)) continue;
    base.add(latinBaseTable[v] ?? v);
  }
  if (base.length != 1 || !_inRanges(_latinRanges, base.first)) return null;
  return String.fromCharCode(base.first);
}

const Map<String, String> cyrillicLatin = {
  'а': 'a',
  'б': 'b',
  'в': 'v',
  'г': 'g',
  'д': 'd',
  'е': 'e',
  'ё': 'yo',
  'ж': 'zh',
  'з': 'z',
  'и': 'i',
  'й': 'y',
  'к': 'k',
  'л': 'l',
  'м': 'm',
  'н': 'n',
  'о': 'o',
  'п': 'p',
  'р': 'r',
  'с': 's',
  'т': 't',
  'у': 'u',
  'ф': 'f',
  'х': 'kh',
  'ц': 'ts',
  'ч': 'ch',
  'ш': 'sh',
  'щ': 'shch',
  'ъ': '"',
  'ы': 'y',
  'ь': "'",
  'э': 'e',
  'ю': 'yu',
  'я': 'ya',
};

List<String> cyrillicAlternatives(String target) {
  final lower = target.toLowerCase();
  final latin = cyrillicLatin[lower];
  if (latin == null) return const [];
  // 大文字はタイトルケース（Sh）と全部大文字（SH）を受け付ける。
  if (target == lower) return [latin];
  final first = codePoints(latin).first;
  return [
    first.toUpperCase() + latin.substring(first.length),
    latin.toUpperCase(),
  ];
}

/// 打った 1 文字が、打つ文字に合うか。コードポイントで比べる。
bool matchesCharacter(
  String typed,
  String target, {
  TypingOptions options = const TypingOptions(),
}) {
  if (options.ignoreCase) {
    typed = typed.toLowerCase();
    target = target.toLowerCase();
  }
  if (typed == target) return true;
  if (!options.ignoreAccents) return false;
  if (target == '¿' && typed == '?') return true;
  if (cyrillicAlternatives(target).contains(typed)) return true;
  final base = latinBase(target);
  return base != null && base == typed;
}

const _codePointsEq = ListEquality<String>();

/// 簡易入力でほかのキーで打てる文字と、押すキー。1 文字 1 回、出てきた順：[(é, e), (ш, sh)]。
/// 大文字はタイトルケースで見せる（Ш → Sh）。
List<({String character, String key})> simpleInputKeys(String text) {
  final keys = <({String character, String key})>[];
  for (final char in codePoints(text)) {
    if (keys.any((k) => k.character == char)) continue;
    final key = char == 'ß'
        ? 'ss'
        : char == '¿'
        ? '?'
        : cyrillicAlternatives(char).firstOrNull ?? latinBase(char);
    if (key != null && key != char) keys.add((character: char, key: key));
  }
  return keys;
}

/// 思い出して打つで答えを見せる：打っていない文字を、1 単語に 1 度だけ、試行と間違いに数える。判定は変わらず、
/// 単語全体を打たなければならない。
TypingSession revealAnswer(
  TypingSession session,
  List<Word> words,
  double now,
) {
  if (session.finishedAt != null ||
      session.index >= words.length ||
      session.revealed) {
    return session;
  }
  final remaining = max(
    0,
    words[session.index].input.runes.length - session.input.runes.length,
  );
  var resumed = resumeSession(session, now);
  if (resumed.startedAt == null) resumed = resumed.copyWith(startedAt: now);
  resumed = resumed.copyWith(
    attempts: resumed.attempts + remaining,
    mistakes: resumed.mistakes + remaining,
    revealed: true,
  );
  return resumed.copyWith(wordMistakes: noteMistake(resumed, revealed: true));
}

/// 今の単語の項目に足す。最初の間違いで項目を作る。最初の誤打はそのまま残す。
List<WordMistake> noteMistake(
  TypingSession session, {
  ({int? position, String typed})? wrong,
  bool revealed = false,
  bool skipped = false,
}) {
  final list = [...session.wordMistakes];
  final found = list.indexWhere((m) => m.index == session.index);
  var entry = found >= 0
      ? list[found]
      : WordMistake(index: session.index, count: 0);
  if (wrong != null) {
    entry = entry._with(count: entry.count + 1);
    if (entry.typed == null) {
      entry = entry._with(typed: wrong.typed, position: wrong.position);
    }
  }
  if (revealed) entry = entry._with(revealed: true);
  if (skipped) entry = entry._with(skipped: true);
  if (found >= 0) {
    list[found] = entry;
  } else {
    list.add(entry);
  }
  return list;
}

/// 入力欄の新しい値を反映する（src/lib/typing.ts の typeInput）。前の呼び出しから足されたものだけが新しいキー。
/// 次の文字に合うキーは先へ進み、ほかのキーは間違いで位置はそのまま。なので `input` には正しい文字しか
/// 入らない。文字を消しても何も起きない：取り消す間違いの入力がない。アクセントなしで合ったキーは、それが
/// 表す文字を足すので、`input` は単語のまま読める。かなはローマ字（romaji.dart）か、入力方式で確定した
/// かなで打つ。
TypingSession typeInput(
  TypingSession current,
  List<Word> words,
  String value,
  double now, {
  TypingOptions options = const TypingOptions(),
}) {
  if (current.finishedAt != null || current.index >= words.length) {
    return current;
  }
  final previous = codePoints(current.input);
  final next = codePoints(value);
  var common = 0;
  while (common < previous.length &&
      common < next.length &&
      previous[common] == next[common]) {
    common++;
  }
  final inserted = next.sublist(common);
  if (inserted.isEmpty) return current;
  // ふだんのイベントでフォーカスしていなくても、打てば時計が動く。
  var session = resumeSession(current, now);
  if (session.startedAt == null) session = session.copyWith(startedAt: now);
  // `input` が単語全体になったら、次の単語へ進むか終える。
  TypingSession advance(TypingSession value, String target) {
    if (value.input != target) return value;
    if (value.index == words.length - 1) return value.copyWith(finishedAt: now);
    return value.copyWith(
      index: value.index + 1,
      input: '',
      revealed: false,
      pendingKana: '',
      romajiTyped: '',
    );
  }

  TypingSession mistake(TypingSession value, int position, String typed) =>
      value.copyWith(
        wordMistakes: noteMistake(
          value,
          wrong: (position: position, typed: typed),
        ),
        attempts: value.attempts + 1,
        mistakes: value.mistakes + 1,
        missed: true,
      );

  for (final char in inserted) {
    if (session.finishedAt != null) break;
    final target = words[session.index].input;
    final chars = codePoints(target);
    final position = codePoints(session.input).length;
    final expected = position < chars.length ? chars[position] : null;
    // かなはローマ字で打つ（入力方式で確定したかなは、下でほかの文字と同じく比べる）。
    if (expected != null && char != expected) {
      final kana = feedKana(
        chars,
        position,
        pending: session.pendingKana,
        key: char,
      );
      if (kana != null) {
        session = session.copyWith(
          input: session.input + kana.committed,
          pendingKana: kana.pending,
        );
        if (!kana.ok) {
          session = mistake(session, codePoints(session.input).length, char);
          continue;
        }
        session = session.copyWith(
          romajiTyped: session.romajiTyped + char.toLowerCase(),
          attempts: session.attempts + 1,
          missed: false,
        );
        session = advance(session, target);
        continue;
      }
    }
    var cyrillicKey = false;
    if (expected != null &&
        options.ignoreAccents &&
        !matchesCharacter(char, expected, options: options)) {
      final candidate =
          session.pendingCyrillic +
          (options.ignoreCase ? char.toLowerCase() : char);
      final alternatives = cyrillicAlternatives(
        options.ignoreCase ? expected.toLowerCase() : expected,
      );
      cyrillicKey = alternatives.contains(candidate);
      if (!cyrillicKey && alternatives.any((a) => a.startsWith(candidate))) {
        session = session.copyWith(
          pendingCyrillic: candidate,
          attempts: session.attempts + 1,
          missed: false,
        );
        continue;
      }
    }
    final sharpSKey =
        options.ignoreAccents &&
        (expected == 'ß' || expected == 'ẞ') &&
        matchesCharacter(char, expected == 'ß' ? 's' : 'S', options: options);
    if (sharpSKey && !session.pendingSharpS) {
      session = session.copyWith(
        pendingSharpS: true,
        attempts: session.attempts + 1,
        missed: false,
      );
      continue;
    }
    if (expected == null ||
        !(cyrillicKey ||
            sharpSKey ||
            matchesCharacter(char, expected, options: options))) {
      session = mistake(session, position, char);
      continue;
    }
    session = session.copyWith(
      input: session.input + expected,
      attempts: session.attempts + 1,
      missed: false,
      pendingSharpS: false,
      pendingCyrillic: '',
      pendingKana: '',
    );
    session = advance(session, target);
  }
  return session;
}

class SessionResult {
  final double time;
  final int mistakes;
  final double accuracy;
  const SessionResult({
    required this.time,
    required this.mistakes,
    required this.accuracy,
  });

  @override
  bool operator ==(Object other) =>
      other is SessionResult &&
      other.time == time &&
      other.mistakes == mistakes &&
      other.accuracy == accuracy;

  @override
  int get hashCode => Object.hash(time, mistakes, accuracy);

  @override
  String toString() =>
      'SessionResult(time: $time, mistakes: $mistakes, accuracy: $accuracy)';
}

SessionResult sessionResult(TypingSession session) {
  final accuracy = session.attempts > 0
      ? ((session.attempts - session.mistakes) / session.attempts * 10000)
                .roundToDouble() /
            100
      : 100.0;
  return SessionResult(
    time: max(
      0.0,
      ((session.finishedAt ?? 0) - (session.startedAt ?? 0)) / 1000,
    ),
    mistakes: session.mistakes,
    accuracy: accuracy,
  );
}

enum CharacterState { done, current, error, currentError, pending }

class InputComparison {
  final List<String> characters;
  final List<CharacterState> states;
  final List<String> extra;

  /// 最初に間違った位置。ここまでに打った分がすべて合っていれば null。
  final int? errorIndex;

  const InputComparison({
    required this.characters,
    required this.states,
    required this.extra,
    required this.errorIndex,
  });

  @override
  bool operator ==(Object other) =>
      other is InputComparison &&
      _codePointsEq.equals(other.characters, characters) &&
      const ListEquality<CharacterState>().equals(other.states, states) &&
      _codePointsEq.equals(other.extra, extra) &&
      other.errorIndex == errorIndex;

  @override
  int get hashCode => Object.hash(
    _codePointsEq.hash(characters),
    const ListEquality<CharacterState>().hash(states),
    _codePointsEq.hash(extra),
    errorIndex,
  );
}

/// 確定した入力だけを、打つ文字と比べる。最初の不一致から先はすべて間違いで、後ろでたまたま合う文字は
/// 正しいとは見せない。`missed` は次の文字を打ち間違えた印にする。
InputComparison compareInput({
  required String target,
  required String typed,
  bool missed = false,
}) {
  final characters = codePoints(target);
  final actual = codePoints(typed);
  int? errorIndex;
  for (var i = 0; i < actual.length; i++) {
    if (i < characters.length && actual[i] != characters[i]) {
      errorIndex = i;
      break;
    }
  }
  if (errorIndex == null && actual.length > characters.length) {
    errorIndex = characters.length;
  }
  if (errorIndex == null && missed) errorIndex = actual.length;
  final states = [
    for (var index = 0; index < characters.length; index++)
      if (index < actual.length)
        (errorIndex == null || index < errorIndex
            ? CharacterState.done
            : CharacterState.error)
      else if (index == actual.length)
        (errorIndex == null
            ? CharacterState.current
            : CharacterState.currentError)
      else
        CharacterState.pending,
  ];
  return InputComparison(
    characters: characters,
    states: states,
    extra: actual.length > characters.length
        ? actual.sublist(characters.length)
        : const [],
    errorIndex: errorIndex,
  );
}

/// 隠した答えの文字（思い出して打つ）：打った文字は見せ、まだの文字は ＿ にする（空白はそのまま）。
List<String> concealCharacters(
  List<String> characters,
  List<CharacterState> states,
) => [
  for (final (index, char) in characters.indexed)
    () {
      final state = index < states.length
          ? states[index]
          : CharacterState.pending;
      if (state == CharacterState.done || state == CharacterState.error) {
        return char;
      }
      final runes = char.runes.toList();
      if (runes.length == 1 && _isWhiteSpace(runes.first)) return char;
      return '＿';
    }(),
];

bool _isWhiteSpace(int c) =>
    (c >= 0x09 && c <= 0x0D) ||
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

/// 1 分あたりの正しく打った文字数（入力方式では確定した文字数）。1 秒たつまでは null。
int? typingSpeed(TypingSession session, double now) {
  if (session.startedAt == null) return null;
  final elapsed = elapsedTime(session, now);
  return elapsed < 1000
      ? null
      : ((session.attempts - session.mistakes) / (elapsed / 60000)).round();
}
