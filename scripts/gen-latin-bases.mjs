// Swift の latinBase（TypleCore/Typing.swift）に必要な Unicode の対応表を作る。
// 使い方: node scripts/gen-latin-bases.mjs > packages/typle_core/lib/src/latin_bases.dart
// Node の String.prototype.normalize('NFD') から、(1) 結合記号 (Mn/Mc/Me) の範囲、
// (2) 分解して記号を除くと 1 文字のラテン文字（latinRanges）になる文字の対応を出す。
const latinRanges = [
  [0x41, 0x5a], [0x61, 0x7a], [0xaa, 0xaa], [0xba, 0xba], [0xc0, 0xd6], [0xd8, 0xf6], [0xf8, 0x24f], [0x250, 0x2af],
  [0x1d00, 0x1d7f], [0x1e00, 0x1eff], [0x2c60, 0x2c7f], [0xa720, 0xa7ff], [0xab30, 0xab6f], [0xff21, 0xff3a], [0xff41, 0xff5a],
];
const isLatin = (cp) => latinRanges.some(([a, b]) => cp >= a && cp <= b);
const mark = /^\p{M}$/u;

const marks = [];
const table = [];
for (let cp = 0; cp <= 0x10ffff; cp++) {
  if (cp >= 0xd800 && cp <= 0xdfff) continue;
  const ch = String.fromCodePoint(cp);
  if (mark.test(ch)) {
    const last = marks[marks.length - 1];
    if (last && last[1] === cp - 1) last[1] = cp; else marks.push([cp, cp]);
    continue;
  }
  const base = [...ch.normalize('NFD')].filter((c) => !mark.test(c));
  if (base.length !== 1) continue;
  const b = base[0].codePointAt(0);
  if (isLatin(b) && (b !== cp)) table.push([cp, b]);
}
const hex = (n) => '0x' + n.toString(16).toUpperCase();
const out = [];
out.push('// scripts/gen-latin-bases.mjs が Node の NFD から作った。手で直さない。');
out.push(`// Unicode ${process.versions.unicode}`);
out.push('');
out.push('/// 結合記号（Mn・Mc・Me）のコードポイントの範囲（両端を含む）。');
out.push('const List<(int, int)> combiningMarkRanges = [');
for (const [a, b] of marks) out.push(`  (${hex(a)}, ${hex(b)}),`);
out.push('];');
out.push('');
out.push('/// 分解して結合記号を除くと 1 文字のラテン文字になる文字から、その文字への対応。');
out.push('const Map<int, int> latinBaseTable = {');
for (const [a, b] of table) out.push(`  ${hex(a)}: ${hex(b)},`);
out.push('};');
console.log(out.join('\n'));
