import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

import 'support/packs.dart';

/// typle-ipad の PackFileTests.swift（typle-r の tests/packFile.test.cjs と tests/fixtures/pack-file）。
void main() {
  final now = parseDate('2026-10-26T00:00:00Z')!;
  const nowText = '2026-10-26T00:00:00.000Z';

  // Swift の `library()`（support の `library(_:)` と名前が重なるので sampleLibrary にした）。
  Library sampleLibrary() => Library(
    packs: [
      pack(
        'p',
        'Linux',
        category: 'C',
        tags: ['t'],
        description: 'D',
        origin: const PackOrigin(catalogId: 'p', version: 1, followed: false),
      ),
      pack('q', 'Go'),
    ],
    lists: [
      list(
        'a',
        '基本',
        'p',
        words: words(['ls']),
        records: const [
          StoredRecord(time: 5, date: '2026-10-05T00:00:00.000Z'),
        ],
        levels: ['基本'],
      ),
      list('g', 'Go', 'q', words: words(['go'])),
      list('b', '応用', 'p', words: words(['grep']), levels: ['応用']),
    ],
  );

  Library full(int extra) => Library(
    packs: [for (var n = 0; n < maxLists - extra; n++) pack('p$n', 'P$n')],
    lists: [
      for (var n = 0; n < maxLists - extra; n++)
        list('l$n', 'l$n', 'p$n', words: words(['x'])),
    ],
  );

  PackFile file(
    List<PackFileList> lists, [
    PackFileInfo pack = const PackFileInfo(name: 'Imported'),
  ]) => PackFile(pack: pack, lists: lists);

  NewPackIds ids(int count, [String prefix = 'n']) => NewPackIds(
    pack: prefix,
    lists: [for (var n = 0; n < count; n++) '$prefix$n'],
  );

  String suffix(int n) => n == 1 ? '（コピー）' : '（コピー$n）';

  test('testFixtures', () {
    final names = fixtureNames('pack-file');
    expect(names.length, 3);
    for (final name in names) {
      final fixture = (json(fixtureText('pack-file', name)) as Map)
          .cast<String, Object?>();
      final saved = library(fixture['library']);
      final lib = Library(packs: saved.packs ?? const [], lists: saved.lists);
      final packId = fixture['packId'] as String;
      final text = fixture['file'] as String;
      // Web 版が書くのと同じバイト。
      expect(encodePackFile(lib, packId: packId), text, reason: name);
      // 読み戻して取り込むと、番号つきの名前で同じファイルになる。
      final decoded = decodePackFile(text);
      final newIds = NewPackIds(
        pack: 'imported',
        lists: [for (var n = 0; n < decoded.lists.length; n++) 'i$n'],
      );
      final next = importPackFile(lib, decoded, ids: newIds, now: now);
      expect(() => validateLibrary(next), returnsNormally, reason: name);
      final added = next.packs.last;
      expect(added.id, 'imported');
      expect(added.name, '${decoded.pack.name}（2）');
      expect(added.createdAt, nowText);
      expect(added.origin, isNull);
      final lists = next.lists.where((l) => l.packId == 'imported').toList();
      expect([for (final l in lists) l.id], newIds.lists);
      expect(
        lists.every((l) => l.records.isEmpty && l.createdAt == nowText),
        isTrue,
      );
      final expected = (json(text) as Map).cast<String, Object?>();
      final expectedPack = (expected['pack'] as Map).cast<String, Object?>();
      expectedPack['name'] = added.name;
      expected['pack'] = expectedPack;
      expect(
        json(encodePackFile(next, packId: 'imported')),
        expected,
        reason: name,
      );
      expect(next.packs.sublist(0, next.packs.length - 1), lib.packs);
      expect(
        next.lists.sublist(0, next.lists.length - lists.length),
        lib.lists,
      );
    }
  });

  test('testEncodeLeavesOutEmptyOptionalFields', () {
    var lib = sampleLibrary();
    lib = Library(
      packs: [
        lib.packs[0],
        lib.packs[1].copyWith(description: '', category: '', tags: <String>[]),
      ],
      lists: [
        lib.lists[0],
        lib.lists[1].copyWith(levels: <String>[]),
        lib.lists[2],
      ],
    );
    expect(encodePackFile(lib, packId: 'q'), '''
{
  "format": "typle-pack",
  "version": 1,
  "pack": {
    "name": "Go"
  },
  "lists": [
    {
      "name": "Go",
      "words": [
        {
          "display": "go",
          "input": "go",
          "annotation": ""
        }
      ]
    }
  ]
}
''');
    expect(
      thrownKey(() => encodePackFile(lib, packId: 'missing')),
      'packDeleted',
    );
  });

  test('testEncodeEscapesAsJSONStringifyDoes', () {
    var lib = sampleLibrary();
    lib = Library(
      packs: lib.packs,
      lists: [
        lib.lists[0],
        lib.lists[1].copyWith(
          words: const [
            Word(
              display: '"\\/\u{08}\u{0C}\n\r\t\u{01}\u{1F}é\u{2028}',
              input: 'go',
            ),
          ],
        ),
        lib.lists[2],
      ],
    );
    final text = encodePackFile(lib, packId: 'q');
    expect(
      text.contains(
        r'"display": "\"\\/\b\f\n\r\t\u0001\u001fé'
        '\u{2028}"',
      ),
      isTrue,
      reason: text,
    );
  });

  test('孤立サロゲートは JSON.stringify と同じく \\uXXXX で書き、対のものはそのまま書く', () {
    var lib = sampleLibrary();
    lib = Library(
      packs: lib.packs,
      lists: [
        lib.lists[0],
        lib.lists[1].copyWith(
          words: [
            Word(
              display:
                  'a${String.fromCharCode(0xD800)}b'
                  '${String.fromCharCode(0xDFFF)}😀'
                  '${String.fromCharCode(0xDBFF)}',
              input: 'go',
            ),
          ],
        ),
        lib.lists[2],
      ],
    );
    final text = encodePackFile(lib, packId: 'q');
    expect(text, contains(r'"display": "a\ud800b\udfff😀\udbff"'));
  });

  test('testDecodeKeepsTheKnownFieldsOnlyAndTreatsNullAsLeftOut', () {
    const text =
        '{"format":"typle-pack","version":1,"id":"y","pack":{"name":"P","description":null,"category":"c","tags":["t"],"id":"x"},"lists":[{"name":"L","levels":null,"extra":1,"words":[{"display":"A","input":"a","annotation":"n","more":2}]}]}';
    expect(
      decodePackFile(text),
      file([
        const PackFileList(
          name: 'L',
          words: [Word(display: 'A', input: 'a', annotation: 'n')],
        ),
      ], const PackFileInfo(name: 'P', category: 'c', tags: ['t'])),
    );
    // 1.0 は数の 1。
    expect(
      () => decodePackFile(text.replaceAll('"version":1', '"version":1.0')),
      returnsNormally,
    );
  });

  test('testDecodeRefusesWhatIsNotAPackFile', () {
    const list =
        '{"name":"L","words":[{"display":"a","input":"a","annotation":""}]}';
    String good({
      String format = '"typle-pack"',
      String version = '1',
      String pack = '{"name":"Imported"}',
      String? lists,
    }) =>
        '{"format":$format,"version":$version,"pack":$pack,"lists":${lists ?? '[$list]'}}';
    final bad = [
      'not json',
      'null',
      '[]',
      '"text"',
      good(format: '"typle-list"'),
      '{"version":1,"pack":{"name":"P"},"lists":[$list]}',
      good(version: '2'),
      good(version: '"1"'),
      good(version: 'true'),
      good(pack: 'null'),
      good(pack: '{"name":1}'),
      good(pack: '{"name":"P","tags":"t"}'),
      good(pack: '{"name":"P","tags":[1]}'),
      good(pack: '{"name":"P","description":1}'),
      good(lists: '{}'),
      good(lists: '[]'),
      good(lists: '[null]'),
      good(lists: '[{"name":"L"}]'),
      good(
        lists: '[{"name":"L","levels":"x","words":[{"display":"a","input":"a","annotation":""}]}]',
      ),
      good(
        lists: '[{"name":"L","words":[{"display":1,"input":"a","annotation":""}]}]',
      ),
      good(lists: '[{"name":"L","words":[{"display":"a","input":"a"}]}]'),
    ];
    for (final text in bad) {
      expect(
        thrownKey(() => decodePackFile(text)),
        'packFileUnreadable',
        reason: text,
      );
    }
    for (final type in ['""', '"script"', 'null', '0', 'false', '{}', '[]']) {
      expect(
        thrownKey(
          () => decodePackFile(
            good(
              lists:
                  '[{"name":"L","words":[{"display":"a","input":"a","annotation":"","input_type":$type}]}]',
            ),
          ),
        ),
        'packFileUnreadable',
        reason: type,
      );
    }
    for (final writing in [
      '{"language":"xx"}',
      '{"language":"ja","extra":1}',
      '"ja"',
    ]) {
      expect(
        thrownKey(
          () => decodePackFile(
            good(
              lists:
                  '[{"name":"A","writing":$writing,"words":[{"display":"a","input":"a","annotation":""}]}]',
            ),
          ),
        ),
        'packFileUnreadable',
        reason: writing,
      );
    }
  });

  test('testImportAddsThePackAtTheEndTidiedAsASaveWould', () {
    final next = importPackFile(
      sampleLibrary(),
      file(
        [
          const PackFileList(
            name: ' One ',
            levels: [' 初級 ', ' '],
            words: [Word(display: ' A ', input: 'a')],
          ),
          PackFileList(name: 'Two', levels: const ['中級'], words: words(['B'])),
        ],
        const PackFileInfo(
          name: ' New ',
          description: ' ',
          category: ' c ',
          tags: ['t', 'T', ' '],
        ),
      ),
      ids: const NewPackIds(pack: 'n', lists: ['n1', 'n2']),
      now: now,
    );
    expect(
      next.packs.last,
      const WordPack(
        id: 'n',
        name: 'New',
        createdAt: nowText,
        category: 'c',
        tags: ['t'],
      ),
    );
    expect(next.lists.sublist(next.lists.length - 2), [
      const WordList(
        id: 'n1',
        name: 'One',
        words: [Word(display: ' A ', input: 'a')],
        createdAt: nowText,
        levels: ['初級'],
        packId: 'n',
      ),
      WordList(
        id: 'n2',
        name: 'Two',
        words: words(['B']),
        createdAt: nowText,
        levels: const ['中級'],
        packId: 'n',
      ),
    ]);
    expect(
      importPackFile(
        sampleLibrary(),
        file([
          PackFileList(name: 'L', words: words(['a'])),
        ], const PackFileInfo(name: ' linux ')),
        ids: ids(1),
        now: now,
      ).packs.last.name,
      'linux（2）',
    );
  });

  test('testImportJoinsSeveralLevelsAndTellsApartOverlappingLevels', () {
    final next = importPackFile(
      sampleLibrary(),
      file([
        PackFileList(
          name: 'A',
          levels: const ['基本', ' 基本 '],
          words: words(['a']),
        ),
        PackFileList(
          name: 'B',
          levels: const ['基本', '', '初級'],
          words: words(['b']),
        ),
        PackFileList(name: 'C', words: words(['c'])),
        PackFileList(name: 'D', levels: const ['C'], words: words(['d'])),
        PackFileList(name: 'E', levels: const [' 基本・初級 '], words: words(['e'])),
      ]),
      ids: ids(5),
      now: now,
    );
    expect(
      [for (final l in next.lists.sublist(next.lists.length - 5)) l.levels],
      [
        ['基本・基本'],
        ['基本・初級'],
        null,
        ['C（2）'],
        ['基本・初級（2）'],
      ],
    );
    expect(() => validateLibrary(next), returnsNormally);
  });

  test('testImportRefusesAFileAgainstTheRulesOfASave', () {
    final lib = sampleLibrary();
    Library run(
      List<PackFileList> lists, [
      PackFileInfo pack = const PackFileInfo(name: 'Imported'),
    ]) => importPackFile(
      lib,
      file(lists, pack),
      ids: ids(lists.length),
      now: now,
    );
    expect(
      thrownKey(
        () => run([
          PackFileList(name: 'L', words: words(['a'])),
          PackFileList(name: ' l ', words: words(['b'])),
        ]),
      ),
      'listNameDuplicate',
    );
    expect(
      thrownKey(
        () => run([
          PackFileList(name: ' ', words: words(['a'])),
        ]),
      ),
      'listNameRequired',
    );
    expect(
      thrownKey(() => run([const PackFileList(name: 'L', words: [])])),
      'wordsRequired',
    );
    expect(
      thrownKey(
        () => run([
          const PackFileList(
            name: 'L',
            words: [Word(display: 'a', input: ' ')],
          ),
        ]),
      ),
      'wordFieldsRequired',
    );
    expect(
      thrownKey(
        () => run([
          PackFileList(name: 'L', words: words(['a'])),
        ], const PackFileInfo(name: ' ')),
      ),
      'packNameRequired',
    );
    expect(thrownKey(() => run([])), 'packFileUnreadable');
    final two = [
      PackFileList(name: 'A', words: words(['a'])),
      PackFileList(name: 'B', words: words(['b'])),
    ];
    expect(
      thrownKey(
        () => importPackFile(full(1), file(two), ids: ids(2), now: now),
      ),
      'listLimit',
    );
    expect(
      importPackFile(full(2), file(two), ids: ids(2), now: now).lists.length,
      maxLists,
    );
  });

  test('testImportRefusesWhatIsOverALimitAsInvalidPackFile', () {
    String x(int n) => 'x' * n;
    PackFileList one(String name, List<Word> words, List<String>? levels) =>
        PackFileList(name: name, levels: levels, words: words);
    const w = [Word(display: 'a', input: 'a')];
    final cases = <(String, PackFile)>[
      ('pack name', file([one('L', w, null)], PackFileInfo(name: x(201)))),
      (
        'description',
        file([one('L', w, null)], PackFileInfo(name: 'P', description: x(501))),
      ),
      (
        'category',
        file([one('L', w, null)], PackFileInfo(name: 'P', category: x(51))),
      ),
      (
        'tags',
        file([
          one('L', w, null),
        ], PackFileInfo(name: 'P', tags: [for (var n = 0; n < 21; n++) 't$n'])),
      ),
      (
        'tag',
        file([one('L', w, null)], PackFileInfo(name: 'P', tags: [x(51)])),
      ),
      ('list name', file([one(x(201), w, null)])),
      ('words', file([one('L', List.filled(1001, w[0]), null)])),
      (
        'input',
        file([
          one('L', [Word(display: 'a', input: x(1001))], null),
        ]),
      ),
      (
        'display',
        file([
          one('L', [Word(display: x(1001), input: 'a')], null),
        ]),
      ),
      (
        'annotation',
        file([
          one('L', [Word(display: 'a', input: 'a', annotation: x(2001))], null),
        ]),
      ),
      (
        'levels',
        file([
          one('L', w, ['1', '2', '3', '4', '5', '6']),
        ]),
      ),
      (
        'level',
        file([
          one('L', w, [x(51)]),
        ]),
      ),
    ];
    for (final (name, bad) in cases) {
      expect(
        thrownKey(
          () => importPackFile(
            sampleLibrary(),
            bad,
            ids: ids(bad.lists.length),
            now: now,
          ),
        ),
        'invalidPackFile',
        reason: name,
      );
    }
    final ok = file(
      [
        one(
          x(200),
          [
            ...List.filled(999, w[0]),
            Word(display: x(1000), input: x(1000), annotation: x(2000)),
          ],
          [x(50), '2', '3', '4', '5'],
        ),
      ],
      PackFileInfo(
        name: x(200),
        description: x(500),
        category: x(50),
        tags: [for (var n = 0; n < 20; n++) 't$n'],
      ),
    );
    expect(
      () => validateLibrary(
        importPackFile(sampleLibrary(), ok, ids: ids(1), now: now),
      ),
      returnsNormally,
    );
  });

  test('testCopyPackPutsACopyRightAfterTheSource', () {
    final next = copyPack(
      sampleLibrary(),
      packId: 'p',
      ids: const NewPackIds(pack: 'c', lists: ['c1', 'c2']),
      suffix: suffix,
      now: now,
    );
    expect(() => validateLibrary(next), returnsNormally);
    expect([for (final p in next.packs) p.id], ['p', 'c', 'q']);
    expect(
      next.packs[1],
      const WordPack(
        id: 'c',
        name: 'Linux（コピー）',
        createdAt: nowText,
        description: 'D',
        category: 'C',
        tags: ['t'],
      ),
    );
    expect(next.lists.sublist(next.lists.length - 2), [
      WordList(
        id: 'c1',
        name: '基本',
        words: words(['ls']),
        createdAt: nowText,
        levels: const ['基本'],
        packId: 'c',
      ),
      WordList(
        id: 'c2',
        name: '応用',
        words: words(['grep']),
        createdAt: nowText,
        levels: const ['応用'],
        packId: 'c',
      ),
    ]);
    expect(next.lists.sublist(0, 3), sampleLibrary().lists);
    final again = copyPack(
      next,
      packId: 'p',
      ids: const NewPackIds(pack: 'd', lists: ['d1', 'd2']),
      suffix: suffix,
      now: now,
    );
    expect(
      [for (final p in again.packs) '${p.id} ${p.name}'],
      ['p Linux', 'd Linux（コピー2）', 'c Linux（コピー）', 'q Go'],
    );
    expect(
      thrownKey(
        () => copyPack(
          sampleLibrary(),
          packId: 'missing',
          ids: const NewPackIds(pack: 'c', lists: []),
          suffix: suffix,
          now: now,
        ),
      ),
      'packDeleted',
    );
    var lib = full(1);
    final lists = [...lib.lists.skip(1), lib.lists[0].copyWith(packId: 'p1')];
    lib = Library(packs: lib.packs.skip(1).toList(), lists: lists);
    expect(
      thrownKey(
        () => copyPack(
          lib,
          packId: 'p1',
          ids: const NewPackIds(pack: 'c', lists: ['c1', 'c2']),
          suffix: suffix,
          now: now,
        ),
      ),
      'listLimit',
    );
  });

  test('testALongNameKeepsTheMarksWithin200Characters', () {
    final long = 'x' * 200;
    final lib = Library(
      packs: [pack('p', long)],
      lists: [
        list('a', 'A', 'p', words: words(['a'])),
      ],
    );
    expect(
      copyPack(
        lib,
        packId: 'p',
        ids: const NewPackIds(pack: 'c', lists: ['c1']),
        suffix: suffix,
        now: now,
      ).packs[1].name,
      '${'x' * 195}（コピー）',
    );
    expect(
      importPackFile(
        lib,
        file([
          PackFileList(name: 'A', words: words(['a'])),
        ], PackFileInfo(name: long)),
        ids: ids(1),
        now: now,
      ).packs[1].name,
      '${'x' * 197}（2）',
    );
  });

  test('testInputTypesAndWritingAreCarried', () {
    var lib = sampleLibrary();
    final typed = [
      for (final type in ['command', 'code', 'word'])
        Word(display: 'A', input: 'a', inputType: type),
      ...words(['B']),
    ];
    lib = Library(
      packs: lib.packs,
      lists: [
        lib.lists[0].copyWith(
          words: typed,
          writing: const WritingMark(language: WritingLanguage.ko),
        ),
        ...lib.lists.skip(1),
      ],
    );
    final decoded = decodePackFile(encodePackFile(lib, packId: 'p'));
    expect(decoded.lists[0].words, lib.lists[0].words);
    expect(
      [for (final l in decoded.lists) l.writing],
      [const WritingMark(language: WritingLanguage.ko), null],
    );
    final imported = importPackFile(
      lib,
      decoded,
      ids: const NewPackIds(pack: 'new', lists: ['new-a', 'new-b']),
      now: now,
    );
    WordList? byId(Library l, String id) =>
        l.lists.where((x) => x.id == id).firstOrNull;
    expect(byId(imported, 'new-a')?.words, lib.lists[0].words);
    expect(
      byId(imported, 'new-a')?.writing,
      const WritingMark(language: WritingLanguage.ko),
    );
    expect(byId(imported, 'new-b')?.writing, isNull);
    final copied = copyPack(
      lib,
      packId: 'p',
      ids: const NewPackIds(pack: 'copy', lists: ['copy-a', 'copy-b']),
      suffix: (n) => 'copy$n',
      now: now,
    );
    expect(byId(copied, 'copy-a')?.words, lib.lists[0].words);
    expect(
      byId(copied, 'copy-a')?.writing,
      const WritingMark(language: WritingLanguage.ko),
    );
    expect(
      decodePackFile(encodePackFile(lib, packId: 'q'))
          .lists[0]
          .words[0]
          .inputType,
      isNull,
    );
  });

  // Swift にはない：NewPackIds.random はリストの数だけ id を作る（Swift の `NewPackIds.random(_:)`）。
  test('NewPackIds.random はリストごとに違う id を作る', () {
    final made = NewPackIds.random(3);
    expect(made.lists.length, 3);
    expect({made.pack, ...made.lists}.length, 4);
  });
}
