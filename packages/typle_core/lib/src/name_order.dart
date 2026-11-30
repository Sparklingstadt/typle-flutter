import 'nfc_pairs.dart';

/// 名前を並べるときの比較のキー。Web 版の `Intl.Collator(locale, {numeric: true})` に近づける。
///
/// Dart には ICU の照合がないので、ICU が 1 段目（文字の違い）では同じに見る違いを畳む：
/// - 全角の英数字・記号と全角の空白を半角に、半角カタカナを全角にする（NFKC の一部）。
/// - カタカナをひらがなにし、小さいかな（ぁ・っ・ゃ など）を大きいかなにする。
/// - 記号付きの文字（Ä・é・が・ぱ など）から結合文字を外す（NFD で結合文字を落とすのと同じ）。
/// - 小文字にする。
///
/// 合わないところ：漢字の順（ICU は Unicode の順で、ここも同じだが、ロケールごとの並べ替えはしない）、
/// 記号と数字と文字の間の順（ICU は記号 < 数字 < ラテン文字 < かな < 漢字。ここは UTF-16 の順で、
/// ASCII の記号の一部が数字や文字の後ろになる）、長音記号「ー」の扱い。
String nameSortKey(String name) {
  final out = StringBuffer();
  for (final rune in name.runes) {
    var c = _halfWidth(rune);
    if (c == null) {
      continue;
    }
    c = _stripMarks(c);
    c = _hiragana(c);
    out.writeCharCode(c);
  }
  return out.toString().toLowerCase();
}

/// 全角の英数字・記号を半角に、半角カタカナを全角にする。半角の濁点・半濁点は落とす（null）。
int? _halfWidth(int c) {
  if (c >= 0xFF01 && c <= 0xFF5E) {
    return c - 0xFEE0;
  }
  if (c == 0x3000) {
    return 0x20;
  }
  if (c == 0xFF9E || c == 0xFF9F) {
    return null;
  }
  if (c >= 0xFF61 && c <= 0xFF9D) {
    return _halfKatakana[c - 0xFF61];
  }
  // 結合文字の濁点・半濁点（か + ゛ のように分けて書いたもの）も落とす。
  if (c == 0x3099 || c == 0x309A) {
    return null;
  }
  return c;
}

/// U+FF61（｡）から U+FF9D（ﾝ）まで。
const List<int> _halfKatakana = [
  0x3002, 0x300C, 0x300D, 0x3001, 0x30FB, 0x30F2, // ｡ ｢ ｣ ､ ･ ｦ
  0x30A1, 0x30A3, 0x30A5, 0x30A7, 0x30A9, // ｧ ｨ ｩ ｪ ｫ
  0x30E3, 0x30E5, 0x30E7, 0x30C3, 0x30FC, // ｬ ｭ ｮ ｯ ｰ
  0x30A2, 0x30A4, 0x30A6, 0x30A8, 0x30AA, // ｱ ｲ ｳ ｴ ｵ
  0x30AB, 0x30AD, 0x30AF, 0x30B1, 0x30B3, // ｶ ｷ ｸ ｹ ｺ
  0x30B5, 0x30B7, 0x30B9, 0x30BB, 0x30BD, // ｻ ｼ ｽ ｾ ｿ
  0x30BF, 0x30C1, 0x30C4, 0x30C6, 0x30C8, // ﾀ ﾁ ﾂ ﾃ ﾄ
  0x30CA, 0x30CB, 0x30CC, 0x30CD, 0x30CE, // ﾅ ﾆ ﾇ ﾈ ﾉ
  0x30CF, 0x30D2, 0x30D5, 0x30D8, 0x30DB, // ﾊ ﾋ ﾌ ﾍ ﾎ
  0x30DE, 0x30DF, 0x30E0, 0x30E1, 0x30E2, // ﾏ ﾐ ﾑ ﾒ ﾓ
  0x30E4, 0x30E6, 0x30E8, // ﾔ ﾕ ﾖ
  0x30E9, 0x30EA, 0x30EB, 0x30EC, 0x30ED, // ﾗ ﾘ ﾙ ﾚ ﾛ
  0x30EF, 0x30F3, // ﾜ ﾝ
];

/// 合成した文字 → 結合文字を外した基底（nfcPairs を逆に引く）。
final Map<int, int> _bases = () {
  final out = <int, int>{};
  for (final MapEntry(key: base, value: marks) in nfcPairs.entries) {
    for (final composed in marks.values) {
      out.putIfAbsent(composed, () => base);
    }
  }
  return out;
}();

/// 重なった結合文字もすべて外す（ǘ → ü → u）。
int _stripMarks(int c) {
  var current = c;
  for (var base = _bases[current]; base != null; base = _bases[current]) {
    current = base;
  }
  return current;
}

/// カタカナをひらがなに、小さいかなを大きいかなにする。
int _hiragana(int c) {
  var h = c;
  if (h >= 0x30A1 && h <= 0x30F6) {
    h -= 0x60;
  } else if (h == 0x30FD || h == 0x30FE) {
    h -= 0x60;
  }
  return _smallKana[h] ?? h;
}

const Map<int, int> _smallKana = {
  0x3041: 0x3042, 0x3043: 0x3044, 0x3045: 0x3046, 0x3047: 0x3048, //
  0x3049: 0x304A, 0x3063: 0x3064, 0x3083: 0x3084, 0x3085: 0x3086, //
  0x3087: 0x3088, 0x308E: 0x308F, 0x3095: 0x304B, 0x3096: 0x3051, //
};
