import 'dart:math';

import 'name_order.dart';

/// JavaScript の `Array.from(string)`。文字列をコードポイントごとに分ける。
List<String> codePoints(String s) => [
  for (final r in s.runes) String.fromCharCode(r),
];

/// Swift の `trimmed`（`whitespacesAndNewlines`）と同じ空白を両端から落とす。
String jsTrim(String s) {
  var start = 0;
  var end = s.length;
  while (start < end && _isSpace(s.codeUnitAt(start))) {
    start++;
  }
  while (end > start && _isSpace(s.codeUnitAt(end - 1))) {
    end--;
  }
  return s.substring(start, end);
}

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
    c == 0x3000;

/// 安定な並べ替え。Dart の `List.sort` は安定ではないので、元の位置で同点を割る。
List<T> stableSorted<T>(Iterable<T> items, int Function(T a, T b) compare) {
  final indexed = [
    for (final (i, item) in items.indexed) (index: i, item: item),
  ];
  indexed.sort((a, b) {
    final c = compare(a.item, b.item);
    return c != 0 ? c : a.index.compareTo(b.index);
  });
  return [for (final e in indexed) e.item];
}

final _chunks = RegExp(r'\d+|\D+');

/// 名前の比較。Web 版の `Intl.Collator(locale)`（[numeric] なら `{numeric: true}`）に近づけたもの。
/// 全角半角・カタカナとひらがな・記号付きの文字・大文字小文字を畳んで（[nameSortKey]）比べ、
/// 同じなら元の文字列で比べる（同点にしない）。[numeric] なら連続する数字を数として比べる（`list 2` < `list 10`）。
int compareNames(String a, String b, {bool numeric = false}) {
  final la = nameSortKey(a);
  final lb = nameSortKey(b);
  final c = numeric ? _compareNumeric(la, lb) : la.compareTo(lb);
  return c != 0 ? c : a.compareTo(b);
}

int _compareNumeric(String a, String b) {
  final ta = _chunks.allMatches(a).map((m) => m[0]!).toList();
  final tb = _chunks.allMatches(b).map((m) => m[0]!).toList();
  for (var i = 0; i < ta.length && i < tb.length; i++) {
    final x = ta[i];
    final y = tb[i];
    final bothDigits = _isDigit(x.codeUnitAt(0)) && _isDigit(y.codeUnitAt(0));
    int c;
    if (bothDigits) {
      final nx = x.replaceFirst(RegExp(r'^0+'), '');
      final ny = y.replaceFirst(RegExp(r'^0+'), '');
      c = nx.length != ny.length
          ? nx.length.compareTo(ny.length)
          : nx.compareTo(ny);
    } else {
      c = x.compareTo(y);
    }
    if (c != 0) return c;
  }
  return ta.length.compareTo(tb.length);
}

bool _isDigit(int c) => c >= 0x30 && c <= 0x39;

/// `crypto.randomUUID` と同じ形（小文字の UUID v4）の新しい id。
String randomId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0F) | 0x40;
  bytes[8] = (bytes[8] & 0x3F) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
      '${hex.substring(16, 20)}-${hex.substring(20)}';
}

/// Swift の「`a` が `b` より前」の関数を、安定な並べ替えが読む比較にする。
int Function(T, T) byLess<T>(bool Function(T a, T b) less) =>
    (a, b) => less(a, b) ? -1 : (less(b, a) ? 1 : 0);

/// 整数として読める数（`int`、または有限で小数部のない `double`）を `int` にする。読めなければ null。
int? integralOrNull(num value) {
  if (value is int) {
    return value;
  }
  if (value.isFinite && value == value.truncateToDouble()) {
    return value.toInt();
  }
  return null;
}
