import 'hangul.dart';
import 'latin_bases.dart' show combiningMarkRanges;
import 'models.dart';
import 'nfc_pairs.dart';
import 'support.dart';

// src/lib/recallPrompt.ts: 思い出して打つは、答えを見せずに単語の注釈を見せる。使えるものが残らなければ ''
// を返し、画面は別のヒントに切り替える。文字はコードポイント（JavaScript と同じ）。

const _blank = '＿＿';
const _separator = ' / ';
const _minCandidateLength = 2;

bool _isMark(int v) {
  for (final (a, b) in combiningMarkRanges) {
    if (v >= a && v <= b) return true;
  }
  return false;
}

/// `\s`（空白と FEFF）。
bool _isSpace(int c) =>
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
    c == 0x3000 ||
    c == 0xFEFF;

/// 合成した文字から、（基底、結合文字）への逆引き。[nfcPairs] を逆にしたもの。
final Map<int, (int, int)> _decomposition = () {
  final map = <int, (int, int)>{};
  nfcPairs.forEach((base, marks) {
    marks.forEach((mark, composed) {
      map.putIfAbsent(composed, () => (base, mark));
    });
  });
  return map;
}();

/// Dart には正規化がないので、NFD の代わりに [nfcPairs]・[nfcSingletons] から分解して、結合記号を除く。
void _strip(int v, List<int> out) {
  final index = v - hangulSBase;
  if (index >= 0 && index < hangulSCount) {
    // ハングルの音節は L・V（・T）の字母に分ける（NFD と同じ）。
    out.add(hangulLBase + index ~/ (hangulVCount * hangulTCount));
    out.add(
      hangulVBase + (index % (hangulVCount * hangulTCount)) ~/ hangulTCount,
    );
    final t = index % hangulTCount;
    if (t != 0) out.add(hangulTBase + t);
    return;
  }
  final single = nfcSingletons[v];
  if (single != null) {
    for (final s in single) {
      _strip(s, out);
    }
    return;
  }
  final parts = _decomposition[v];
  if (parts != null) {
    _strip(parts.$1, out);
    return; // 結合記号は除く
  }
  if (!_isMark(v)) out.add(v);
}

/// 1 コードポイントを、記号を除いて小文字にしたもの。
List<int> _fold(int v) {
  final stripped = <int>[];
  _strip(v, stripped);
  return [
    for (final s in stripped) ...String.fromCharCode(s).toLowerCase().runes,
  ];
}

List<int> _normalize(String value) => [
  for (final v in value.runes) ..._fold(v),
];

List<int> _trimmed(List<int> value) {
  var start = 0;
  var end = value.length;
  while (start < end && _isSpace(value[start])) {
    start++;
  }
  while (end > start && _isSpace(value[end - 1])) {
    end--;
  }
  return value.sublist(start, end);
}

/// [haystack] の [from] 以降で最初に [needle] がある位置。なければ null。
int? _indexOf(List<int> needle, List<int> haystack, [int from = 0]) {
  if (needle.isEmpty ||
      haystack.length < needle.length ||
      from > haystack.length - needle.length) {
    return null;
  }
  for (var start = from; start <= haystack.length - needle.length; start++) {
    var same = true;
    for (var i = 0; i < needle.length; i++) {
      if (haystack[start + i] != needle[i]) {
        same = false;
        break;
      }
    }
    if (same) return start;
  }
  return null;
}

bool _same(List<int> a, List<int> b) =>
    a.length == b.length && _indexOf(a, b) == 0;

int _utf16Length(List<int> value) =>
    value.fold(0, (n, v) => n + (v > 0xFFFF ? 2 : 1));

List<List<int>> _candidates(Word word) {
  final parts = <List<int>>[];
  var current = <int>[];
  for (final v in _trimmed(word.input.runes.toList())) {
    if (_isSpace(v)) {
      if (current.isNotEmpty) parts.add(current);
      current = [];
    } else {
      current.add(v);
    }
  }
  if (current.isNotEmpty) parts.add(current);
  final first = parts.isEmpty
      ? const <int>[]
      : [for (final v in parts.first) ..._fold(v)];
  final found = <List<int>>[];
  for (final raw in [_normalize(word.input), _normalize(word.display), first]) {
    final candidate = _trimmed(raw);
    if (candidate.length >= _minCandidateLength &&
        !found.any((f) => _same(f, candidate))) {
      found.add(candidate);
    }
  }
  // JavaScript の length（UTF-16）が長い順。同じ長さは元の順。
  return stableSorted(
    found,
    (a, b) => _utf16Length(b).compareTo(_utf16Length(a)),
  );
}

String _replaceCandidate(String source, List<int> candidate) {
  final scalars = source.runes.toList();
  // 正規化した文字列と、その各コードポイントが元のどの位置から来たか。
  final text = <int>[];
  final origin = <int>[];
  for (final (position, v) in scalars.indexed) {
    final folded = _fold(v);
    text.addAll(folded);
    origin.addAll(List.filled(folded.length, position));
  }
  final ranges = <(int, int)>[];
  var from = 0;
  for (;;) {
    final at = _indexOf(candidate, text, from);
    if (at == null) break;
    ranges.add((origin[at], origin[at + candidate.length - 1] + 1));
    from = at + candidate.length;
  }
  final result = [...scalars];
  for (final (start, end) in ranges.reversed) {
    result.replaceRange(start, end, _blank.runes);
  }
  return String.fromCharCodes(result);
}

/// 単語の display を、思い出して打つときのヒントにしたもの。入力と空白を除いて違うときだけ（java - version と
/// java -version では答えが出てしまう）。コードのときは出さない。
String recallDisplayHint(Word word) {
  if (word.inputType == 'code') return '';
  List<int> bare(String value) => [
    for (final v in value.runes)
      if (!_isSpace(v)) v,
  ];
  return _same(bare(word.display), bare(word.input)) ? '' : word.display;
}

/// 答えを抜いた単語の注釈。「 / 」で分けた注釈は、答えを含む部分を除く。そうでなければ、答えが出てくる所を
/// ＿＿ にする。
String recallPrompt(Word word) {
  final candidates = _candidates(word);
  if (candidates.isEmpty) {
    return _isBlankPrompt(word.annotation) ? '' : word.annotation;
  }
  String result;
  if (word.annotation.contains(_separator)) {
    result = word.annotation
        .split(_separator)
        .where((part) {
          final normalized = _normalize(part);
          return !candidates.any((c) => _indexOf(c, normalized) != null);
        })
        .join(_separator);
  } else {
    result = word.annotation;
    for (final candidate in candidates) {
      result = _replaceCandidate(result, candidate);
    }
  }
  return _isBlankPrompt(result) ? '' : result;
}

/// 句読点・記号・空白・＿ だけ（`/^[\p{P}\p{S}\s＿]*$/u`）。
final _blankPrompt = RegExp(r'^[\p{P}\p{S}\s＿]*$', unicode: true);

bool _isBlankPrompt(String value) => _blankPrompt.hasMatch(value);
