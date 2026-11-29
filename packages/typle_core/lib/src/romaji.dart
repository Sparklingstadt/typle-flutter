import 'dart:convert';

import 'resources/romaji_json.g.dart';
import 'support.dart';

// src/lib/romaji.ts（typle-r v2.64.0）: かなのローマ字入力。Swift の Romaji.swift と同じ規則。
// 単語の input はかな（ひらがな・カタカナ）で、よくある綴りはどれも受け付ける。
// 各項目の最初の綴りが案内に出るもの。文字はコードポイント。

class _Entry {
  final String kana;
  final List<String> romaji;
  const _Entry(this.kana, this.romaji);
}

class _RomajiTable {
  final Map<String, List<String>> single;
  final Map<String, List<String>> double_;
  final Map<String, String> symbols;
  final _Entry syllabicN;
  final _Entry smallTsu;
  final List<String> examples;

  _RomajiTable(
    this.single,
    this.double_,
    this.symbols,
    this.syllabicN,
    this.smallTsu,
    this.examples,
  );
}

// 最初に使うときに一度だけ読む。
final _RomajiTable _table = _loadTable();

_RomajiTable _loadTable() {
  try {
    final json = jsonDecode(romajiJson) as Map<String, Object?>;
    Map<String, List<String>> spellings(Object? v) => {
      for (final e in (v as Map<String, Object?>).entries)
        e.key: (e.value as List).cast<String>().toList(),
    };
    _Entry entry(Object? v) {
      final m = v as Map<String, Object?>;
      return _Entry(
        m['kana'] as String,
        (m['romaji'] as List).cast<String>().toList(),
      );
    }

    return _RomajiTable(
      spellings(json['single']),
      spellings(json['double']),
      (json['symbols'] as Map<String, Object?>).cast<String, String>(),
      entry(json['syllabicN']),
      entry(json['smallTsu']),
      (json['examples'] as List).cast<String>().toList(),
    );
  } catch (e) {
    throw StateError('Unreadable bundled romaji.json: $e');
  }
}

/// 綴りが 2 通り以上あるかなと、小さいかな単独の例（ローマ字入力の説明用）。
List<String> get romajiExamples => _table.examples;

/// ん とその綴り。
({String kana, List<String> romaji}) get romajiSyllabicN =>
    (kana: _table.syllabicN.kana, romaji: _table.syllabicN.romaji);

/// っ とその単独の綴り（子音を重ねる打ち方は含まない）。
({String kana, List<String> romaji}) get romajiSmallTsu =>
    (kana: _table.smallTsu.kana, romaji: _table.smallTsu.romaji);

/// 1 つのかな、または続けて打つ 2 つのかなの綴り（最初が案内に出るもの）。
List<String> romajiSpellings(String kana) => [
  for (final c
      in kanaCandidates(codePoints(kana), 0) ?? const <KanaCandidate>[])
    if (c.kana == kana) c.romaji,
];

String _toHiragana(String char) {
  final runes = char.runes.toList();
  if (runes.length != 1) return char;
  final v = runes.first;
  return v >= 0x30A1 && v <= 0x30F6 ? String.fromCharCode(v - 0x60) : char;
}

class KanaCandidate {
  final String kana;
  final String romaji;
  const KanaCandidate({required this.kana, required this.romaji});

  @override
  bool operator ==(Object other) =>
      other is KanaCandidate && other.kana == kana && other.romaji == romaji;

  @override
  int get hashCode => Object.hash(kana, romaji);

  @override
  String toString() => 'KanaCandidate($kana, $romaji)';
}

const _nBlockers = {'a', 'i', 'u', 'e', 'o', 'y', 'n', "'"};
const _consonants = {
  'b',
  'c',
  'd',
  'f',
  'g',
  'h',
  'j',
  'k',
  'm',
  'p',
  'q',
  'r',
  's',
  't',
  'v',
  'w',
  'z',
};

/// [position] のかなを打つキー。1 つの項目は 1 つのかな、または続けて打つ 2 つのかな。
/// ローマ字の綴りがない文字（漢字・ラテン文字）は null で、そのまま打つ。
List<KanaCandidate>? kanaCandidates(List<String> chars, int position) {
  if (position < 0 || position >= chars.length) return null;
  final char = chars[position];
  final symbol = _table.symbols[char];
  if (symbol != null) return [KanaCandidate(kana: char, romaji: symbol)];
  final hiragana = _toHiragana(char);
  if (hiragana == _table.syllabicN.kana) {
    // n 1 つでよいのは n・y 以外の子音の前。母音・y・n の前では別のかなに読める。
    final next = _nextFirstKeys(chars, position + 1);
    final single =
        next.isNotEmpty && next.every((k) => !_nBlockers.contains(k));
    return [
      for (final r in [if (single) 'n', ..._table.syllabicN.romaji])
        KanaCandidate(kana: char, romaji: r),
    ];
  }
  if (hiragana == _table.smallTsu.kana) {
    // 次のかなの子音を重ねると っ になる。最初の綴りの最初の子音が案内。
    final doubled = <String>[];
    for (final key in _nextFirstKeys(chars, position + 1)) {
      if (_consonants.contains(key) && !doubled.contains(key)) doubled.add(key);
    }
    return [
      for (final r in [...doubled, ..._table.smallTsu.romaji])
        KanaCandidate(kana: char, romaji: r),
    ];
  }
  final candidates = <KanaCandidate>[];
  if (position + 1 < chars.length) {
    final following = chars[position + 1];
    for (final r
        in _table.double_[hiragana + _toHiragana(following)] ??
            const <String>[]) {
      candidates.add(KanaCandidate(kana: char + following, romaji: r));
    }
  }
  for (final r in _table.single[hiragana] ?? const <String>[]) {
    candidates.add(KanaCandidate(kana: char, romaji: r));
  }
  return candidates.isEmpty ? null : candidates;
}

/// [position] のかなを打つ各方法の最初のキー（最初の綴りのものが先）。
List<String> _nextFirstKeys(List<String> chars, int position) => [
  for (final c in kanaCandidates(chars, position) ?? const <KanaCandidate>[])
    if (c.romaji.isNotEmpty) codePoints(c.romaji).first,
];

class KanaStep {
  final String committed;
  final String pending;
  final bool ok;
  const KanaStep({
    required this.committed,
    required this.pending,
    required this.ok,
  });

  @override
  bool operator ==(Object other) =>
      other is KanaStep &&
      other.committed == committed &&
      other.pending == pending &&
      other.ok == ok;

  @override
  int get hashCode => Object.hash(committed, pending, ok);

  @override
  String toString() => 'KanaStep($committed, $pending, $ok)';
}

/// [position] のかなに、[pending] のキーを受け付けた後で 1 つキーを渡す。綴りが完成したらそのかなを確定し、
/// まだ続けられるなら保留にする。完成していても続けられる綴り（ん の n）は、次のキーが続かないとき確定し、
/// そのキーは次のかなへ進む。間違いのキーは `ok` が false。ローマ字で打たない文字なら null。
KanaStep? feedKana(
  List<String> chars,
  int position, {
  required String pending,
  required String key,
}) {
  final candidates = kanaCandidates(chars, position);
  if (candidates == null) return null;
  final typed = pending + key.toLowerCase();
  final continuing = candidates
      .where((c) => c.romaji.startsWith(typed))
      .toList();
  if (continuing.isNotEmpty) {
    if (continuing.every((c) => c.romaji == typed)) {
      final complete = continuing.firstWhere((c) => c.romaji == typed);
      return KanaStep(committed: complete.kana, pending: '', ok: true);
    }
    return KanaStep(committed: '', pending: typed, ok: true);
  }
  if (pending.isNotEmpty) {
    final complete = candidates.where((c) => c.romaji == pending).firstOrNull;
    if (complete != null) {
      final count = complete.kana.runes.length;
      final next = feedKana(chars, position + count, pending: '', key: key);
      if (next == null) {
        return KanaStep(committed: complete.kana, pending: '', ok: false);
      }
      return KanaStep(
        committed: complete.kana + next.committed,
        pending: next.pending,
        ok: next.ok,
      );
    }
  }
  return KanaStep(committed: '', pending: pending, ok: false);
}

bool _isKana(int v) =>
    // \p{Script=Hiragana}・\p{Script=Katakana}。かなのブロック、小書き・半角、カタカナ拡張。
    (v >= 0x3041 && v <= 0x309F) ||
    (v >= 0x30A0 && v <= 0x30FF) ||
    (v >= 0x31F0 && v <= 0x31FF) ||
    (v >= 0x32D0 && v <= 0x32FE) ||
    (v >= 0x3300 && v <= 0x3357) ||
    (v >= 0xFF66 && v <= 0xFF9D) ||
    (v >= 0x1B000 && v <= 0x1B16F);

/// 単語の input が、ローマ字で打つかなかどうか。かなを含み、どの文字もローマ字の綴りがあるか、そのまま打てる
/// （ラテン文字・数字・ASCII の記号）。
bool isRomajiTarget(String target) {
  final scalars = target.runes.toList();
  final hasKana = scalars.any(
    (v) => _isKana(v) && _table.symbols[String.fromCharCode(v)] == null,
  );
  if (!hasKana) return false;
  final chars = codePoints(target);
  for (var index = 0; index < chars.length; index++) {
    final v = scalars[index];
    if (!((v >= 0x20 && v <= 0x7E) || kanaCandidates(chars, index) != null)) {
      return false;
    }
  }
  return true;
}

class RomajiGuide {
  /// ここまでに打ったキー。
  final String typed;

  /// 残りの綴りの 1 つ。今のかなの保留のキーに続く形。
  final String rest;
  const RomajiGuide({required this.typed, required this.rest});

  @override
  bool operator ==(Object other) =>
      other is RomajiGuide && other.typed == typed && other.rest == rest;

  @override
  int get hashCode => Object.hash(typed, rest);

  @override
  String toString() => 'RomajiGuide($typed, $rest)';
}

/// 単語のローマ字の案内。ローマ字で打つ単語でなければ null。
RomajiGuide? romajiGuide(
  String target, {
  required int position,
  required String typed,
  required String pending,
}) {
  if (!isRomajiTarget(target)) return null;
  final chars = codePoints(target);
  var index = position;
  final rest = StringBuffer();
  if (pending.isNotEmpty) {
    final current = kanaCandidates(
      chars,
      index,
    )?.where((c) => c.romaji.startsWith(pending)).firstOrNull;
    if (current != null) {
      rest.write(current.romaji.substring(pending.length));
      index += current.kana.runes.length;
    }
  }
  while (index < chars.length) {
    final first = kanaCandidates(chars, index)?.firstOrNull;
    if (first != null) {
      rest.write(first.romaji);
      index += first.kana.runes.length;
    } else {
      rest.write(chars[index]);
      index += 1;
    }
  }
  return RomajiGuide(typed: typed, rest: rest.toString());
}
