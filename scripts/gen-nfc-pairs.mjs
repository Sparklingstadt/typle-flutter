// Swift の precomposedStringWithCanonicalMapping（NFC）に必要な Unicode の表を作る。Dart には正規化がまったくない。
// 使い方: node scripts/gen-nfc-pairs.mjs > packages/typle_core/lib/src/nfc_pairs.dart
// Node の String.prototype.normalize('NFC') から、(1) 基底文字 + 結合文字（U+0300–036F・かなの濁点 U+3099/309A）が
// 1 文字に合成される組、(2) それ自体が NFC で別の文字になる文字（互換漢字・Ω・Å・K・ギリシャ語の oxia など）の対応を出す。
// ハングルの字母は writing.dart で計算する。
const hex = (n) => '0x' + n.toString(16).toUpperCase();
const marks = [];
for (let c = 0x300; c < 0x370; c++) marks.push(c);
marks.push(0x3099, 0x309a);

const pairs = new Map();
const singles = [];
for (let cp = 0x20; cp <= 0x2fa1f; cp++) {
  if (cp >= 0xd800 && cp <= 0xdfff) continue;
  const ch = String.fromCodePoint(cp);
  const nfc = ch.normalize('NFC');
  if (nfc !== ch) {
    singles.push([cp, [...nfc].map((c) => c.codePointAt(0))]);
    continue;
  }
  if (cp >= 0xac00 && cp <= 0xd7a3) continue;
  if (cp >= 0x300 && cp < 0x370) continue;
  if (cp >= 0x3200) continue;
  for (const m of marks) {
    const n = (ch + String.fromCodePoint(m)).normalize('NFC');
    if ([...n].length === 1 && n !== ch) {
      if (!pairs.has(cp)) pairs.set(cp, []);
      pairs.get(cp).push([m, n.codePointAt(0)]);
    }
  }
}
const out = [];
out.push('// scripts/gen-nfc-pairs.mjs が Node の NFC から作った。手で直さない。');
out.push('// dart format off');
out.push(`// Unicode ${process.versions.unicode}`);
out.push('');
out.push('/// 基底文字 + 結合文字 → 合成した 1 文字。合成した文字も基底になるので、重ねた結合文字の連鎖も引ける。');
out.push('const Map<int, Map<int, int>> nfcPairs = {');
for (const [c, l] of pairs) out.push(`  ${hex(c)}: {${l.map(([m, n]) => `${hex(m)}: ${hex(n)}`).join(', ')}},`);
out.push('};');
out.push('');
out.push('/// 1 文字だけで NFC が別の文字（列）になるもの（互換漢字・Ω・Å・K・ギリシャ語の oxia など）。');
out.push('const Map<int, List<int>> nfcSingletons = {');
for (const [c, l] of singles) out.push(`  ${hex(c)}: [${l.map(hex).join(', ')}],`);
out.push('};');
console.log(out.join('\n'));
