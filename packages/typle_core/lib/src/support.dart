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

/// 名前の比較。Web 版の `new Intl.Collator(locale, {numeric})` の比較（[collateNames]）で、0 なら元の文字列
/// （UTF-16 の順）で決める（同点にしない）。[numeric] なら続いた数字を数として比べる（`list 2` < `list 10`）。
/// [locale] は表示言語（Web と同じく既定は ja）。
int compareNames(
  String a,
  String b, {
  bool numeric = false,
  String locale = 'ja',
}) {
  final c = collateNames(a, b, locale: locale, numeric: numeric);
  return c != 0 ? c : a.compareTo(b);
}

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
