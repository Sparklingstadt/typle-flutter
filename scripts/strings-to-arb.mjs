// Swift 版の Localizable.strings を Flutter の .arb に変換する。
// 使い方: node scripts/strings-to-arb.mjs ../typle-ipad
// 出力: app/lib/l10n/app_{ja,en}.arb と app/lib/l10n/error_text.g.dart（手で直さない）。
// 文言を直すときは scripts/l10n-overrides.json に書く（元のキーは Swift 版のまま）。
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, '..');
const source = resolve(process.argv[2] ?? '../typle-ipad');
const outDir = join(root, 'app/lib/l10n');
const locales = ['ja', 'en'];

function fail(message) {
  console.error(message);
  process.exit(1);
}

// "key" = "value"; の行を読む。コメントと空行は飛ばす。
function parseStrings(text, file) {
  const entries = new Map();
  const unescape = (s) =>
    s.replace(/\\(["\\nt])/g, (_, c) => ({ n: '\n', t: '\t' })[c] ?? c);
  const withoutBlockComments = text.replace(/\/\*[\s\S]*?\*\//g, '');
  for (const [i, raw] of withoutBlockComments.split('\n').entries()) {
    const line = raw.trim();
    if (line === '' || line.startsWith('//')) continue;
    const m = line.match(/^"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)"\s*;$/);
    if (!m) fail(`${file}:${i + 1}: 読めない行: ${line}`);
    const key = unescape(m[1]);
    if (entries.has(key)) fail(`${file}: キーが重複: ${key}`);
    entries.set(key, unescape(m[2]));
  }
  return entries;
}

const camel = (key) =>
  key
    .split('.')
    .map((part, i) => (i === 0 ? part : part[0].toUpperCase() + part.slice(1)))
    .join('');

// 値を ARB の書式に直す。戻り値: { text, tokens }（tokens は p0, p1 … の型の並び）
function convert(value, where) {
  // 上書きの値は ICU の plural／select をそのまま書ける（例: `{p0, plural, =1{1 word} other{{p0} words}}`）。
  // その場合は波括弧の釣り合いだけを確かめ、引数の名前を拾う。plural の引数は数値、ほかは文字列。
  const icu = /\{(\w+)\s*,\s*(plural|select)\s*,/g;
  if (icu.test(value)) return convertIcu(value, where);
  const tokens = []; // { name, numeric }
  let sequential = 0;
  let out = '';
  const re = /\{(\w+)\}|%(?:(\d+)\$)?(lld|ld|d|@)|%%|([{}])/g;
  let last = 0;
  for (const m of value.matchAll(re)) {
    out += value.slice(last, m.index);
    last = m.index + m[0].length;
    if (m[0] === '%%') out += '%';
    else if (m[4]) fail(`${where}: ICU で意味を持つ ${m[4]} がそのまま入っている: ${value}`);
    else if (m[1]) tokens.push({ name: m[1], numeric: false }), (out += `{${m[1]}}`);
    else {
      const index = m[2] ? Number(m[2]) - 1 : sequential++;
      tokens.push({ name: `p${index}`, numeric: m[3] !== '@' });
      out += `{p${index}}`;
    }
  }
  out += value.slice(last);
  if (/%/.test(value.replace(/%%|%(?:\d+\$)?(?:lld|ld|d|@)/g, ''))) {
    fail(`${where}: 変換できない % が残っている: ${value}`);
  }
  return { text: out, tokens };
}

function convertIcu(value, where) {
  let depth = 0;
  for (const ch of value) {
    if (ch === '{') depth++;
    if (ch === '}' && --depth < 0) break;
  }
  if (depth !== 0) fail(`${where}: ICU の波括弧が釣り合っていない: ${value}`);
  if (/%(?:\d+\$)?(?:lld|ld|d|@)/.test(value)) fail(`${where}: ICU の値に Swift の書式（%ld など）は書けない: ${value}`);
  for (const m of value.matchAll(/\{(\w+)\s*,\s*(?:plural|select)\s*,/g)) {
    if (!/^[A-Za-z_]\w*$/.test(m[1])) fail(`${where}: ICU の引数名が不正: ${m[1]}`);
  }
  const numeric = new Set();
  for (const m of value.matchAll(/\{(\w+)\s*,\s*plural\s*,/g)) numeric.add(m[1]);
  const names = new Set();
  // plural/select の枝（`=1{run}`・`other{runs}`）は引数ではない。
  for (const m of value.matchAll(/(?<!=\d|other|zero|one|two|few|many)\{(\w+)\s*[,}]/g)) names.add(m[1]);
  for (const n of numeric) names.add(n);
  return {
    text: value,
    // plural の引数でない名前は型を決めない（null）。型は ja 側の書式（%ld か %@）で決まる。
    tokens: [...names].map((name) => ({ name, numeric: numeric.has(name) ? true : null })),
  };
}

const overrides = JSON.parse(readFileSync(join(here, 'l10n-overrides.json'), 'utf8'));
const strings = {};
for (const locale of locales) {
  const file = join(source, `Shared/Resources/${locale}.lproj/Localizable.strings`);
  strings[locale] = parseStrings(readFileSync(file, 'utf8'), file);
  for (const [key, value] of Object.entries(overrides[locale] ?? {})) {
    if (!strings[locale].has(key)) fail(`l10n-overrides.json: ${locale} に ${key} がない`);
    strings[locale].set(key, value);
  }
}
// Swift 版にない文言（Flutter 版で足した画面のもの）。Swift 版のキーと同じ形で書き、重なるキーは認めない。
for (const locale of locales) {
  for (const [key, value] of Object.entries(overrides.additions?.[locale] ?? {})) {
    if (strings[locale].has(key)) fail(`l10n-overrides.json: additions の ${key} が ${locale} の Swift 版と重なる`);
    strings[locale].set(key, value);
  }
}

const keys = [...strings.ja.keys()];
for (const key of keys) if (!strings.en.has(key)) fail(`en に ${key} がない`);
for (const key of strings.en.keys()) if (!strings.ja.has(key)) fail(`ja に ${key} がない`);

const seen = new Map();
for (const key of keys) {
  const name = camel(key);
  if (!/^[a-z][A-Za-z0-9]*$/.test(name)) fail(`Dart の名前にできないキー: ${key}`);
  if (seen.has(name)) fail(`キーが衝突: ${key} と ${seen.get(name)}`);
  seen.set(name, key);
}

const outputs = Object.fromEntries(locales.map((l) => [l, { '@@locale': l }]));
const errorKeys = []; // { key, name, placeholders }
for (const key of keys) {
  const name = camel(key);
  const converted = Object.fromEntries(
    locales.map((l) => [l, convert(strings[l].get(key), `${l}:${key}`)]),
  );
  const names = (c) => [...new Set(c.tokens.map((t) => t.name))];
  const jaNames = names(converted.ja);
  const enNames = names(converted.en);
  if ([...jaNames].sort().join() !== [...enNames].sort().join()) {
    fail(`${key}: ja と en でプレースホルダーが違う (${jaNames} / ${enNames})`);
  }
  // 並びは ja の出現順ではなく名前順にして、gen-l10n の引数の順を安定させる。
  const placeholders = {};
  for (const n of [...jaNames].sort()) {
    const numeric = [...converted.ja.tokens, ...converted.en.tokens]
      .filter((t) => t.name === n && t.numeric !== null)
      .every((t) => t.numeric);
    placeholders[n] = { type: numeric ? 'int' : 'String' };
  }
  for (const l of locales) {
    outputs[l][name] = converted[l].text;
    if (l === 'ja' && jaNames.length > 0) outputs[l][`@${name}`] = { placeholders };
  }
  if (key.startsWith('errors.')) {
    if (jaNames.some((n) => /^p\d+$/.test(n))) fail(`${key}: errors は {name} だけを使う`);
    errorKeys.push({ key: key.slice('errors.'.length), name, placeholders: jaNames });
  }
}

mkdirSync(outDir, { recursive: true });
for (const l of locales) {
  writeFileSync(join(outDir, `app_${l}.arb`), JSON.stringify(outputs[l], null, 2) + '\n');
}

const hasUnknown = errorKeys.some((e) => e.key === 'unknown');
const cases = errorKeys
  .map(({ key, name, placeholders }) => {
    const args = placeholders.map((p) => `error.values['${p}'] ?? ''`).join(', ');
    return `    case '${key}':\n      return ${placeholders.length ? `l.${name}(${args})` : `l.${name}`};`;
  })
  .join('\n');
const dart = `// scripts/strings-to-arb.mjs が作る。手で直さない。
import 'package:typle_core/typle_core.dart';

import 'app_localizations.dart';

/// [error] の \`errors.*\` の文言を返す。\`{name}\` は [TypleError.values] で埋める。
/// 知らないキーは \`errors.unknown\` があればそれ、なければキーそのもの。
String errorText(AppLocalizations l, TypleError error) {
  switch (error.key) {
${cases}
    default:
      return ${hasUnknown ? 'l.errorsUnknown' : 'error.key'};
  }
}
`;
const dartFile = join(outDir, 'error_text.g.dart');
writeFileSync(dartFile, dart);
spawnSync('dart', ['format', dartFile], { stdio: 'inherit' });
console.log(`${keys.length} keys, ${errorKeys.length} errors`);
