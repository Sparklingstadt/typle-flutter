// Web 版の名前の並び（Intl.Collator(locale, { numeric: true })）を Dart で引くための照合の表を作る。
// 使い方: node scripts/gen-collation.mjs
//   packages/typle_core/lib/src/resources/collation_tables.g.dart（表）と
//   packages/typle_core/test/fixtures/collation_order.json（collation_names.json を Node で並べた期待値）を書く。
// 表は Node の ICU だけで決まる（同じ Node・ICU の版なら同じ出力）。版はファイルの先頭に書く。
//
// 表の作り方：対象の文字（BMP の文字・数字・記号・句読点・空白・結合文字と、数学の英数字・絵文字の範囲）を
// Intl.Collator(locale, { sensitivity: 'variant' }) で 1 文字ずつ並べ、
// - 'base' で等しいものを同じ 1 段目（primary）の順位にし、
// - 同じ順位の中で 'accent' で違えば 2 段目、'variant' で違えば 3 段目の順位を上げる。
// 2 つ以上の 1 段目の重みを持つ文字（ß = ss、æ = ae、½ など）は「展開」として、並べた文字の列に置き換える。
// ja の「ー」「ゝ」などは前のかなで重みが変わるので、前の文字ごとの置き換えを出す。
import { readFileSync, writeFileSync } from 'node:fs';

const repo = new URL('..', import.meta.url);
const tablesPath = new URL('packages/typle_core/lib/src/resources/collation_tables.g.dart', repo);
const namesPath = new URL('packages/typle_core/test/fixtures/collation_names.json', repo);
const orderPath = new URL('packages/typle_core/test/fixtures/collation_order.json', repo);

const locales = ['ja', 'en'];
const inSet = /^[\p{L}\p{N}\p{P}\p{S}\p{Zs}\p{M}]$/u;
const inRange = (cp) => cp < 0x10000 || (cp >= 0x1d400 && cp <= 0x1d7ff) || (cp >= 0x1f000 && cp <= 0x1faff);
const digit = /^\p{Nd}$/u;

const RANGE = 0xe000; // 直前の文字の次のコードポイントから、次に書く文字までが、それぞれ新しい 1 段目の順位
const SECONDARY = 0xe001; // 次の文字は直前と同じ 1 段目で、2 段目が 1 つ上
const TERTIARY = 0xe002; // 次の文字は直前と同じ 1・2 段目で、3 段目が 1 つ上
const EQUAL = 0xe003; // 次の文字は直前と同じ重み
const SEPARATOR = 0xe004; // 展開の表の項目の区切り
// 置き換える前と後の 2・3 段目の違い（展開と、前の文字で変わる文字の後ろに書く）。
const HIGHER_SECONDARY = 0xe005;
const LOWER_SECONDARY = 0xe006;
const HIGHER_TERTIARY = 0xe007;
const LOWER_TERTIARY = 0xe008;

const hangulJamo = (cp) => {
  const s = cp - 0xac00;
  const l = 0x1100 + Math.floor(s / 588), v = 0x1161 + Math.floor((s % 588) / 28), t = 0x11a7 + (s % 28);
  return t === 0x11a7 ? [l, v] : [l, v, t];
};

const contextual = ['ー', 'ｰ', 'ゝ', 'ゞ', 'ヽ', 'ヾ'];
const kana = [];
for (const [a, b] of [[0x3041, 0x3096], [0x30a1, 0x30fa], [0xff66, 0xff9d]]) {
  for (let cp = a; cp <= b; cp++) kana.push(String.fromCodePoint(cp));
}

function build(locale) {
  const variant = new Intl.Collator(locale, { sensitivity: 'variant' });
  const base = new Intl.Collator(locale, { sensitivity: 'base' });
  const accent = new Intl.Collator(locale, { sensitivity: 'accent' });
  const relation = (x, y) => {
    const a = accent.compare(x, y);
    if (a !== 0) return a > 0 ? HIGHER_SECONDARY : LOWER_SECONDARY;
    const v = variant.compare(x, y);
    if (v !== 0) return v > 0 ? HIGHER_TERTIARY : LOWER_TERTIARY;
    return EQUAL;
  };
  const chars = [];
  for (let cp = 0; cp <= 0x1ffff; cp++) {
    if (cp >= 0xd800 && cp <= 0xdfff) continue;
    if (!inRange(cp)) continue;
    const c = String.fromCodePoint(cp);
    if (!inSet.test(c) || base.compare(c, '') === 0) continue;
    chars.push(c);
  }
  chars.sort((x, y) => variant.compare(x, y) || x.codePointAt(0) - y.codePointAt(0));

  // 1 段目の組。
  const classes = [];
  for (const c of chars) {
    const last = classes[classes.length - 1];
    if (last && base.compare(last[0], c) === 0) last.push(c); else classes.push([c]);
  }
  const lastChar = classes[classes.length - 1][0];

  // 展開：直前の 1 文字の組の重みで始まる組（c < p + 最後の文字）。
  const expanding = new Set();
  let single = null;
  for (const group of classes) {
    const c = group[0];
    if (single !== null && base.compare(c, single + lastChar) < 0) expanding.add(c);
    else single = c;
  }
  const singles = classes.filter((g) => !expanding.has(g[0])).map((g) => g[0]);
  const lastAtMost = (prefix, target) => {
    let lo = 0, hi = singles.length - 1, found = -1;
    while (lo <= hi) {
      const mid = (lo + hi) >> 1;
      if (base.compare(prefix + singles[mid], target) <= 0) { found = mid; lo = mid + 1; } else hi = mid - 1;
    }
    return found < 0 ? null : singles[found];
  };
  const decompose = (prefix, target, depth) => {
    const s = lastAtMost(prefix, target);
    if (s === null) return null;
    if (base.compare(prefix + s, target) === 0) return [s];
    if (depth === 0) return null;
    const rest = decompose(prefix + s, target, depth - 1);
    return rest === null ? null : [s, ...rest];
  };
  // 分けられない展開（ja の ㈹ など、わずか）は、並んだ位置の 1 文字として扱う。
  const expansions = new Map();
  const unsplit = [];
  let hangul = 0;
  for (const group of classes) {
    if (!expanding.has(group[0])) continue;
    const found = decompose('', group[0], 5);
    if (found === null || found.length < 2) { expanding.delete(group[0]); unsplit.push(group[0]); continue; }
    for (const c of group) {
      const cp = c.codePointAt(0);
      // NFKD が同じ 1 段目の列なら、大文字小文字などを残すためにそちらを使う（Ⅱ → II、ⅱ → ii）。
      const nfkd = [...c.normalize('NFKD')];
      const parts = nfkd.length === found.length && base.compare(nfkd.join(''), c) === 0 &&
        nfkd.every((x) => !expanding.has(x)) ? nfkd : found;
      const split = [relation(c, parts.join('')), ...parts.map((p) => p.codePointAt(0))];
      // ハングルの音節は字母への算術の分解と同じなら表に書かない（Dart の側で分ける）。
      if (cp >= 0xac00 && cp <= 0xd7a3 && split.slice(1).join() === hangulJamo(cp).join()) { hangul++; continue; }
      expansions.set(cp, split);
    }
  }
  if (hangul !== 11172) throw new Error(`ハングルの音節が字母に分かれない: ${hangul}`);
  console.error(`${locale}: 文字 ${chars.length}、展開 ${expansions.size}、分けられない展開 ${unsplit.length}`);

  // 並べた文字の列を書く。
  const out = [];
  let maxSecondary = 0, maxTertiary = 0;
  for (const group of classes) {
    if (expanding.has(group[0])) continue;
    let s = 0, t = 0;
    for (const [i, c] of group.entries()) {
      const cp = c.codePointAt(0);
      if (i === 0) {
        out.push(cp);
      } else {
        const p = group[i - 1];
        if (accent.compare(p, c) !== 0) { s++; t = 0; out.push(SECONDARY, cp); }
        else if (variant.compare(p, c) !== 0) { t++; out.push(TERTIARY, cp); }
        else out.push(EQUAL, cp);
        maxSecondary = Math.max(maxSecondary, s);
        maxTertiary = Math.max(maxTertiary, t);
      }
    }
  }
  if (maxSecondary > 63 || maxTertiary > 15) throw new Error(`2・3 段目が収まらない: ${maxSecondary} ${maxTertiary}`);
  // 新しい組が続けて 1 つずつ上がるコードポイントなら、範囲にまとめる。
  const packed = [];
  for (let i = 0; i < out.length; ) {
    const cp = out[i];
    if (cp >= RANGE && cp <= EQUAL) { packed.push(cp, out[i + 1]); i += 2; continue; }
    let j = i;
    while (j + 1 < out.length && out[j + 1] === out[j] + 1) j++;
    if (j - i >= 2) { packed.push(cp, RANGE, out[j]); i = j + 1; } else { packed.push(cp); i++; }
  }

  // 前の文字で重みが変わる文字（ja の「ー」など）。
  const contexts = [];
  for (const m of contextual) {
    const pairs = [];
    for (const k of kana) {
      // 1 段目が同じかなのうち、2 段目も同じものがあればその中で、なければ全部の中で 3 段目まで最も小さいもの。
      const same = kana.filter((x) => base.compare(k + m, k + x) === 0).sort((x, y) => variant.compare(x, y));
      const v = same.find((x) => accent.compare(k + m, k + x) === 0) ?? same[0];
      // 置き換えても重みが同じもの（ー と ｰ など）は書かない。
      if (v !== undefined && base.compare(v, m) !== 0) {
        pairs.push([k.codePointAt(0), relation(k + m, k + v), v.codePointAt(0)]);
      }
    }
    if (pairs.length) contexts.push([m, pairs]);
  }
  return { packed, expansions, contexts };
}

const hex = (n) => '0x' + n.toString(16).toUpperCase();
const escape = (cp) => {
  const c = String.fromCodePoint(cp);
  if (cp === 0x27 || cp === 0x5c || cp === 0x24) return '\\' + c;
  if (cp < 0x20 || /^[\p{M}\p{Zs}\p{Cf}]$/u.test(c) || (cp >= 0xe000 && cp <= 0xf8ff) || cp === 0x2028 || cp === 0x2029) {
    return `\\u{${cp.toString(16).toUpperCase()}}`;
  }
  return c;
};
const literal = (cps, indent) => {
  const lines = [];
  for (let i = 0; i < cps.length; i += 64) lines.push(`${indent}'${cps.slice(i, i + 64).map(escape).join('')}'`);
  return lines.join('\n');
};

const lines = [];
lines.push('// scripts/gen-collation.mjs が Node の Intl.Collator から作った。手で直さない。');
lines.push('// dart format off');
lines.push(`// Node ${process.versions.node}、ICU ${process.versions.icu}、Unicode ${process.versions.unicode}`);
lines.push('');
lines.push('/// 照合の表の文字の列の印。gen-collation.mjs の RANGE・SECONDARY・TERTIARY・EQUAL と同じ。');
lines.push(`const int collationRange = ${hex(RANGE)};`);
lines.push(`const int collationSecondary = ${hex(SECONDARY)};`);
lines.push(`const int collationTertiary = ${hex(TERTIARY)};`);
lines.push(`const int collationEqual = ${hex(EQUAL)};`);
lines.push(`const int collationSeparator = ${hex(SEPARATOR)};`);
lines.push(`const int collationHigherSecondary = ${hex(HIGHER_SECONDARY)};`);
lines.push(`const int collationLowerSecondary = ${hex(LOWER_SECONDARY)};`);
lines.push(`const int collationHigherTertiary = ${hex(HIGHER_TERTIARY)};`);
lines.push(`const int collationLowerTertiary = ${hex(LOWER_TERTIARY)};`);
lines.push('');
const nd = [];
for (let cp = 0; cp <= 0x1ffff; cp++) {
  if (cp >= 0xd800 && cp <= 0xdfff) continue;
  if (!digit.test(String.fromCodePoint(cp))) continue;
  const last = nd[nd.length - 1];
  if (last && last[1] === cp - 1) last[1] = cp; else nd.push([cp, cp]);
}
for (const [a, b] of nd) if ((b - a + 1) % 10 !== 0) throw new Error(`10 桁でない数字の範囲: ${hex(a)}`);
lines.push('/// 10 進の数字（Nd）の範囲（両端を含む）。値は (コードポイント − 始まり) % 10。');
lines.push('const List<int> collationDigits = [');
lines.push('  ' + nd.map(([a, b]) => `${hex(a)}, ${hex(b)}`).join(', ') + ',');
lines.push('];');
for (const locale of locales) {
  const { packed, expansions, contexts } = build(locale);
  const name = locale[0].toUpperCase() + locale.slice(1);
  lines.push('');
  lines.push(`/// ${locale} の照合の順に並べた文字の列（印は上の collation* を見る）。`);
  lines.push(`const String collationOrder${name} =`);
  lines.push(literal(packed, '    ') + ';');
  lines.push('');
  lines.push(`/// ${locale} で 1 段目の重みを 2 つ以上持つ文字と、同じ重みの文字の列（項目は collationSeparator で区切り、`);
  lines.push('/// 各項目は「その文字・列との 2・3 段目の違いの印・列」）。ハングルの音節は書かない（字母に算術で分ける）。');
  lines.push(`const String collationExpansions${name} =`);
  const flat = [];
  for (const [cp, parts] of expansions) flat.push(...(flat.length ? [SEPARATOR] : []), cp, ...parts);
  lines.push(literal(flat, '    ') + ';');
  lines.push('');
  lines.push(`/// ${locale} で前の文字によって重みが変わる文字から、「前の文字・違いの印・代わりの文字」を 3 つずつ並べた列へ。`);
  lines.push(`const Map<int, String> collationContexts${name} = {`);
  for (const [m, pairs] of contexts) {
    lines.push(`  ${hex(m.codePointAt(0))}:`);
    lines.push(literal(pairs.flat(), '      ') + ',');
  }
  lines.push('};');
}
writeFileSync(tablesPath, lines.join('\n') + '\n');

// 期待値：Web と同じ Intl.Collator(locale, { numeric: true }) で並べ、0 なら UTF-16 の順で決める（compareNames と同じ）。
const names = JSON.parse(readFileSync(namesPath, 'utf8'));
const utf16 = (a, b) => (a < b ? -1 : a > b ? 1 : 0);
const order = {};
for (const locale of locales) {
  const collator = new Intl.Collator(locale, { numeric: true });
  order[locale] = [...names].sort((a, b) => collator.compare(a, b) || utf16(a, b));
}
writeFileSync(orderPath, JSON.stringify({
  generatedBy: 'scripts/gen-collation.mjs',
  icu: process.versions.icu,
  ...order,
}, null, 2) + '\n');
