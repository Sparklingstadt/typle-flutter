// typle-r のチェックアウトから、typle_core の resources と手書きの fixture を作る。
//   node scripts/sync-from-typle-r.mjs <typle-r> [出力先]
// 出力先を省くと packages/typle_core に書く（手書きの fixture と、typle-r の tests/fixtures の写しもここだけ）。
// fixture の写しは typle-r の tests/fixtures/{records,packs,follow,pack-file,writing} と default-interests.json。
// 第3引数（typle-ipad）を渡すと、その TypleCore/Tests/TypleCoreTests/Fixtures/migration/before-packs.json も写す。
// catalog の作り方は typle-ipad の scripts/catalog.cjs と同じ：officialPacks（typle-r の src/lib/packs/catalog.ts）に沿い、
// commands/manifest.json の順の src/lib/packs のリストを、convertLibrary（src/lib/wordPacks.ts）と同じようにパックにして保存の形で書く。
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const maxName = 200
const maxTags = 20

const lower = value => value.toLowerCase()

function fit(name, suffix, limit) {
  let units = name
  const keep = limit - suffix.length
  if (units.length > keep) {
    units = units.slice(0, Math.max(keep, 0))
    const last = units.charCodeAt(units.length - 1)
    if (last >= 0xd800 && last <= 0xdbff) units = units.slice(0, -1)
  }
  return units.trimEnd() + suffix
}

function unique(taken, wanted) {
  let value = wanted
  for (let count = 2; taken.has(lower(value)); count++) value = fit(wanted, `（${count}）`, maxName)
  taken.add(lower(value))
  return value
}

function labelsOf(category, tags) {
  const seen = new Set()
  const kept = []
  for (const tag of tags) {
    const value = tag.trim()
    if (!value || seen.has(lower(value))) continue
    seen.add(lower(value))
    kept.push(value)
  }
  return { category: (category ?? '').trim(), tags: kept.slice(0, maxTags) }
}

const earlier = (a, b) => Date.parse(a) < Date.parse(b)

function readLists(typleR) {
  const packs = path.join(typleR, 'src/lib/packs')
  const read = file => JSON.parse(fs.readFileSync(path.join(packs, file), 'utf8'))
  const samples = read('samples.json').map((list, index) => ({ ...list, id: `sample-${index + 1}`, records: [] }))
  const commands = read('commands/manifest.json').map(name => read(`commands/${name}`))
  return [...samples, ...read('countries.json'), ...commands]
}

function catalog(typleR) {
  const lists = readLists(typleR)
  const entries = []
  const byKey = new Map()
  const names = new Set()
  for (const list of lists) {
    const group = (list.group ?? '').trim()
    const key = group ? `group:${group}` : `list:${list.id}`
    let entry = byKey.get(key)
    if (!entry) {
      const members = group ? lists.filter(item => (item.group ?? '').trim() === group) : [list]
      const oldest = members.reduce((found, member) => earlier(member.createdAt, found.createdAt) ? member : found)
      const { category, tags } = labelsOf(list.category, members.flatMap(member => member.tags ?? []))
      const pack = { id: `pack-${list.id}`, name: unique(names, group || list.name.trim()),
        ...(category ? { category } : {}), ...(tags.length ? { tags } : {}), createdAt: oldest.createdAt }
      entry = { catalogId: pack.id, version: 1, pack, lists: [] }
      byKey.set(key, entry)
      entries.push(entry)
    }
    if ((list.levels ?? []).length > 1) throw new Error(`${list.id}: an official list has one level at most`)
    entry.lists.push({
      id: list.id, name: list.name, ...(list.levels?.length ? { levels: [...list.levels] } : {}),
      words: list.words.map(({ display, input, annotation, input_type }) => ({ display, input, annotation, ...(input_type ? { input_type } : {}) })),
      ...(list.writing ? { writing: { ...list.writing } } : {}),
      createdAt: list.createdAt,
    })
  }
  // separateLevels would rename lists of a pack whose names or levels meet; the official ones never do.
  for (const { pack, lists: items } of entries) {
    const paths = items.map(item => lower((item.levels ?? [item.name])[0].trim()))
    if (new Set(paths).size !== paths.length) throw new Error(`${pack.id}: lists whose levels meet`)
  }
  return entries
}

const text = typleR => `${JSON.stringify(catalog(typleR))}\n`

// .g.dart は JSON を生の三重引用符の文字列にする。中に三重引用符があると閉じてしまうので止める。
const quote = "'''"
function dart(name, json) {
  if (json.includes(quote)) throw new Error(`${name}: JSON に ${quote} が含まれている`)
  return `// typle-r から scripts/sync-from-typle-r.mjs が作った。手で直さない。\nconst String ${name} = r${quote}${json}${quote};\n`
}

const [, , source, target, ipad] = process.argv
if (!source) throw new Error('usage: node scripts/sync-from-typle-r.mjs <typle-r> [out]')
const typleR = path.resolve(source)
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../packages/typle_core')
const out = target ? path.resolve(target) : null
const put = (file, content) => {
  const dest = out ? path.join(out, path.basename(file)) : path.join(root, file)
  fs.mkdirSync(path.dirname(dest), { recursive: true })
  fs.writeFileSync(dest, content)
}
const catalogText = text(typleR)
const romajiText = fs.readFileSync(path.join(typleR, 'src/lib/romajiTable.json'), 'utf8')
put('lib/src/resources/catalog.json', catalogText)
put('lib/src/resources/romaji.json', romajiText)
put('lib/src/resources/catalog_json.g.dart', dart('catalogJson', catalogText))
put('lib/src/resources/romaji_json.g.dart', dart('romajiJson', romajiText))
if (!out) {
  const fixtures = path.join(typleR, 'tests/fixtures')
  const copy = (from, to) => {
    const dest = path.join(root, to)
    fs.rmSync(dest, { recursive: true, force: true })
    fs.mkdirSync(dest, { recursive: true })
    for (const name of fs.readdirSync(from).sort()) if (name.endsWith('.json')) fs.copyFileSync(path.join(from, name), path.join(dest, name))
  }
  for (const dir of ['writing', 'records', 'packs', 'follow', 'pack-file']) copy(path.join(fixtures, dir), `test/fixtures/${dir}`)
  put('test/fixtures/default-interests.json', fs.readFileSync(path.join(fixtures, 'default-interests.json'), 'utf8'))
  const before = path.resolve(ipad ?? path.join(typleR, '../typle-ipad'), 'TypleCore/Tests/TypleCoreTests/Fixtures/migration/before-packs.json')
  // typle-ipad がない場所でも、ほかの写しは終えて成功にする（テストの側は skip する）。
  if (fs.existsSync(before)) put('test/fixtures/migration/before-packs.json', fs.readFileSync(before, 'utf8'))
  else console.warn(`warning: ${before} がないので、移行の fixture は写さない`)
}
