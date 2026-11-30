import 'dart:typed_data';

import 'resources/collation_tables.g.dart';
import 'writing.dart' show composedText;

/// 名前の照合。Web 版の `new Intl.Collator(locale, {numeric})` の比較に合わせる。
///
/// 表（`collation_tables.g.dart`）は scripts/gen-collation.mjs が Node の ICU で 1 文字ずつ並べて作った。
/// 比べ方は ICU と同じく 3 段：
/// 1. 1 段目（文字の違い）を頭から比べる。[numeric] なら続いた 10 進の数字を 1 つの数として値で比べる。
/// 2. 1 段目が同じなら 2 段目（アクセント・濁点など）を、それも同じなら 3 段目（大文字小文字・全角半角・
///    ひらがなとカタカナなど）を頭から比べる。
/// 3 段とも同じなら 0（呼ぶ側の [compareNames] が元の文字列で決める）。
///
/// ICU と違うところ：1 段目の重みを 1 文字 1 つ（展開は文字の列）として持つので、ICU の縮約（タイ文字など）と、
/// 分けられない展開（ja の ㈹ など、表を作るときに数える）は近似。ja の「ー」「ゝ」などは前のかなで置き換える。
/// 表にない BMP の文字（制御文字など）は無視し、表の範囲外の補助面の文字は表のすべての後ろにコードポイントの順で置く。
int collateNames(
  String a,
  String b, {
  required String locale,
  bool numeric = false,
}) {
  final table = _Collation.of(locale);
  final x = table.elements(a, numeric: numeric);
  final y = table.elements(b, numeric: numeric);
  final primary = _comparePrimary(x, y, table.zeroRank);
  if (primary != 0) {
    return primary;
  }
  final secondary = _compareLevel(x, y, (w) => w.secondary);
  if (secondary != 0) {
    return secondary;
  }
  return _compareLevel(x, y, (w) => w.tertiary);
}

/// 1 文字（または数）の重み。[number] は前の 0 を除いた数字（数のときだけ）。
class _Element {
  const _Element(this.primary, this.weights, [this.number]);

  final int primary;

  /// 2・3 段目の重み。文字なら 1 つ、数なら数字ごと。
  final List<_Weight> weights;
  final String? number;
}

class _Weight {
  const _Weight(this.secondary, this.tertiary);

  final int secondary;
  final int tertiary;
}

int _comparePrimary(List<_Element> x, List<_Element> y, int zeroRank) {
  for (var i = 0; i < x.length && i < y.length; i++) {
    final p = x[i], q = y[i];
    final m = p.number, n = q.number;
    if (m != null && n != null) {
      if (m.length != n.length) {
        return m.length.compareTo(n.length);
      }
      final c = m.compareTo(n);
      if (c != 0) {
        return c;
      }
      continue;
    }
    if (p.primary != q.primary) {
      return p.primary.compareTo(q.primary);
    }
    // 数と、数字と同じ 1 段目の文字（¹ など）：数を先に。
    if (m != null || n != null) {
      return m != null ? -1 : 1;
    }
  }
  return x.length.compareTo(y.length);
}

int _compareLevel(
  List<_Element> x,
  List<_Element> y,
  int Function(_Weight w) level,
) {
  final a = [
    for (final e in x)
      for (final w in e.weights) level(w),
  ];
  final b = [
    for (final e in y)
      for (final w in e.weights) level(w),
  ];
  for (var i = 0; i < a.length && i < b.length; i++) {
    if (a[i] != b[i]) {
      return a[i].compareTo(b[i]);
    }
  }
  return a.length.compareTo(b.length);
}

/// ロケールごとの表を、初めて使うときに文字列から開く。
class _Collation {
  _Collation._(String order, String expansions, Map<int, String> contexts) {
    var rank = -1, secondary = 0, tertiary = 0, previous = 0;
    void put(int cp) {
      final packed = (rank + 1) << 10 | secondary << 4 | tertiary;
      if (cp < 0x10000) {
        _bmp[cp] = packed;
      } else {
        _supplementary[cp] = packed;
      }
      previous = cp;
    }

    final runes = order.runes.toList();
    for (var i = 0; i < runes.length; i++) {
      final r = runes[i];
      if (r == collationRange) {
        final end = runes[++i];
        for (var cp = previous + 1; cp <= end; cp++) {
          rank++;
          secondary = tertiary = 0;
          put(cp);
        }
      } else if (r == collationSecondary) {
        secondary++;
        tertiary = 0;
        put(runes[++i]);
      } else if (r == collationTertiary) {
        tertiary++;
        put(runes[++i]);
      } else if (r == collationEqual) {
        put(runes[++i]);
      } else {
        rank++;
        secondary = tertiary = 0;
        put(r);
      }
    }
    maxRank = rank;
    zeroRank = (_bmp[0x30] >> 10) - 1;
    for (final entry in expansions.split(
      String.fromCharCode(collationSeparator),
    )) {
      final cps = entry.runes.toList();
      if (cps.length > 2) {
        _expansions[cps[0]] = (cps[1], cps.sublist(2));
      }
    }
    for (final MapEntry(key: mark, value: triples) in contexts.entries) {
      final cps = triples.runes.toList();
      _contexts[mark] = {
        for (var i = 0; i + 2 < cps.length; i += 3)
          cps[i]: (cps[i + 1], cps[i + 2]),
      };
    }
  }

  static final _ja = _Collation._(
    collationOrderJa,
    collationExpansionsJa,
    collationContextsJa,
  );
  static final _en = _Collation._(
    collationOrderEn,
    collationExpansionsEn,
    collationContextsEn,
  );

  /// 日本語は ja の表、ほかは en の表（CLDR の root と同じ順）。
  static _Collation of(String locale) =>
      locale.toLowerCase().startsWith('ja') ? _ja : _en;

  final _bmp = Uint32List(0x10000);
  final _supplementary = <int, int>{};

  /// 展開する文字から（2・3 段目の違いの印、文字の列）。
  final _expansions = <int, (int, List<int>)>{};

  /// 前の文字で変わる文字から、前の文字ごとの（違いの印、代わりの文字）。
  final _contexts = <int, Map<int, (int, int)>>{};
  late final int maxRank;
  late final int zeroRank;

  /// 表を作った範囲の補助面（数学の英数字・絵文字）。
  static bool _tabled(int cp) =>
      cp < 0x10000 ||
      (cp >= 0x1D400 && cp <= 0x1D7FF) ||
      (cp >= 0x1F000 && cp <= 0x1FAFF);

  /// 1 文字の重み。無視する文字は null。
  (int, _Weight)? _weight(int cp) {
    final packed = cp < 0x10000 ? _bmp[cp] : (_supplementary[cp] ?? 0);
    if (packed != 0) {
      return ((packed >> 10) - 1, _Weight((packed >> 4) & 0x3F, packed & 0xF));
    }
    // 私用の文字と表の外の補助面の文字は、ICU の暗黙の重みのように最後へ、コードポイントの順で。
    if ((cp >= 0xE000 && cp <= 0xF8FF) || !_tabled(cp)) {
      return (maxRank + 1 + cp, const _Weight(0, 0));
    }
    return null;
  }

  List<_Element> elements(String text, {required bool numeric}) {
    final runes = composedText(text).runes.toList();
    final out = <_Element>[];
    int? before;
    for (var i = 0; i < runes.length; i++) {
      var cp = runes[i];
      if (numeric && _digit(cp) != null) {
        final digits = StringBuffer();
        final weights = <_Weight>[];
        var j = i;
        for (; j < runes.length; j++) {
          final d = _digit(runes[j]);
          if (d == null) {
            break;
          }
          // 前の 0 は値にも 2・3 段目にも入れない（ICU は list 01 と list 1 を同じにする）。
          if (digits.isEmpty && d == 0) {
            continue;
          }
          digits.writeCharCode(0x30 + d);
          final w = _weight(runes[j]);
          if (w != null) {
            weights.add(w.$2);
          }
        }
        out.add(_Element(zeroRank, weights, digits.toString()));
        before = runes[j - 1];
        i = j - 1;
        continue;
      }
      final original = cp;
      var relation = collationEqual;
      final context = before == null ? null : _contexts[cp]?[before];
      if (context != null) {
        (relation, cp) = context;
      }
      final List<int> parts;
      if (cp >= 0xAC00 && cp <= 0xD7A3) {
        parts = _jamo(cp);
      } else if (_expansions[cp] case (final r, final split)) {
        // 置き換えの違いが先に付いていれば、それを残す。
        if (relation == collationEqual) {
          relation = r;
        }
        parts = split;
      } else {
        parts = [cp];
      }
      for (final (k, part) in parts.indexed) {
        final w = _weight(part);
        if (w != null) {
          final weight = k == 0 ? _shift(w.$2, relation) : w.$2;
          out.add(_Element(w.$1, [weight]));
        }
      }
      before = original;
    }
    return out;
  }

  /// ハングルの音節を字母に分ける（ICU も同じ重み）。
  static List<int> _jamo(int cp) {
    final s = cp - 0xAC00;
    final t = s % 28;
    return [
      0x1100 + s ~/ 588,
      0x1161 + (s % 588) ~/ 28,
      if (t != 0) 0x11A7 + t,
    ];
  }

  /// 置き換えた文字の 2・3 段目を、元の文字との違いの向きにずらす（表の重みは 2 段目 0–63、3 段目 0–15 なので、
  /// 64・16 ずらすと、ずらしたもの同士の順は残したまま、ほかのどれより上か下になる）。
  static _Weight _shift(_Weight w, int relation) => switch (relation) {
    collationHigherSecondary => _Weight(w.secondary + 64, w.tertiary),
    collationLowerSecondary => _Weight(w.secondary - 64, w.tertiary),
    collationHigherTertiary => _Weight(w.secondary, w.tertiary + 16),
    collationLowerTertiary => _Weight(w.secondary, w.tertiary - 16),
    _ => w,
  };
}

/// 10 進の数字（Nd）の値。数字でなければ null。
int? _digit(int cp) {
  if (cp >= 0x30 && cp <= 0x39) {
    return cp - 0x30;
  }
  if (cp < 0x660) {
    return null;
  }
  for (var i = 0; i < collationDigits.length; i += 2) {
    final start = collationDigits[i];
    if (cp < start) {
      return null;
    }
    if (cp <= collationDigits[i + 1]) {
      return (cp - start) % 10;
    }
  }
  return null;
}
