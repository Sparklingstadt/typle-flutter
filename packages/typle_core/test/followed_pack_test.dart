import 'dart:convert';

import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

import 'support/packs.dart';

/// typle-ipad の FollowedPackTests.swift（typle-r の tests/followedPacks.test.cjs と tests/fixtures/follow、
/// packCatalog.test.cjs）。関心の分（interests.test.cjs）は interests_test.dart に写した。
void main() {
  final now = parseDate('2026-10-26T00:00:00Z')!;
  const nowText = '2026-10-26T00:00:00.000Z';

  test('testFixtures', () {
    final names = fixtureNames('follow');
    expect(names.length, 8);
    for (final name in names) {
      final fixture = (jsonDecode(fixtureText('follow', name)) as Map)
          .cast<String, Object?>();
      final official = [
        for (final e in fixture['official'] as List)
          OfficialPack.fromJson((e as Map).cast<String, Object?>()),
      ];
      final input = library(fixture['library']);
      final expected = library(fixture['expected']);
      final once = followOfficial(
        normalizeLibrary(lists: input.lists, packs: input.packs),
        official: official,
      );
      expect(
        once,
        Library(packs: expected.packs ?? const [], lists: expected.lists),
        reason: name,
      );
      // もう一度当てても変わらない。
      expect(followOfficial(once, official: official), once, reason: name);
      expect(() => validateLibrary(once), returnsNormally, reason: name);
    }
  });

  final official = [
    OfficialPack.fromJson(
      ((jsonDecode('''
[{"catalogId":"go","version":1,"pack":{"id":"go","name":"Go","description":"Go tools","origin":{"catalogId":"go","version":1},"createdAt":"2026-01-01T00:00:00.000Z"},
  "lists":[{"id":"b","name":"Beta","packId":"go","words":[{"display":"b","input":"b","annotation":""}],"records":[],"createdAt":"2026-01-01T00:00:00.000Z"},
           {"id":"a","name":"Alpha","levels":["基本"],"packId":"go","words":[{"display":"a","input":"a","annotation":""}],"records":[],"createdAt":"2026-01-01T00:00:00.000Z"}]}]
''') as List).first
              as Map)
          .cast<String, Object?>(),
    ),
  ];
  const ids = NewPackIds(pack: 'new-pack', lists: ['new-b', 'new-a']);

  test('testFollowPackAddsTheOfficialPackAtTheEnd', () {
    final result = followPack(
      Library.empty,
      official: official,
      catalogId: 'go',
      ids: ids,
      now: now,
    );
    expect(result.packs.length, 1);
    expect(
      result.packs[0].origin,
      const PackOrigin(catalogId: 'go', version: 1, followed: true),
    );
    expect(
      [
        result.packs[0].id,
        result.packs[0].name,
        result.packs[0].description,
        result.packs[0].createdAt,
      ],
      ['new-pack', 'Go', 'Go tools', nowText],
    );
    expect(
      [
        for (final l in result.lists)
          [l.id, l.origin?.listId ?? '', l.packId ?? '', l.name],
      ],
      [
        ['new-b', 'b', 'new-pack', 'Beta'],
        ['new-a', 'a', 'new-pack', 'Alpha'],
      ],
    );
    expect(result.lists[1].levels, ['基本']);
    expect(
      result.lists.every((l) => l.records.isEmpty && l.createdAt == nowText),
      isTrue,
    );
    expect(isFollowed(result.packs[0]), isTrue);
    expect(() => validateLibrary(result), returnsNormally);
    expect(followOfficial(result, official: official), result);
    // id を渡さなければ、リストは `<pack id>:<official list id>`。
    final named = followPack(
      Library.empty,
      official: official,
      catalogId: 'go',
      now: now,
      newId: () => 'f',
    );
    expect([for (final l in named.lists) l.id], ['f:b', 'f:a']);
  });

  test('testAFollowedListTakesTheHandwritingMarkOfItsOfficialList', () {
    final first = official[0].lists[0];
    final marked = [
      OfficialPack(
        catalogId: 'go',
        version: 1,
        pack: official[0].pack,
        lists: [
          OfficialPackList(
            id: first.id,
            name: first.name,
            words: first.words,
            createdAt: first.createdAt,
            writing: const WritingMark(language: WritingLanguage.zhHans),
          ),
          official[0].lists[1],
        ],
      ),
    ];
    final result = followPack(
      Library.empty,
      official: marked,
      catalogId: 'go',
      ids: ids,
      now: now,
    );
    expect(
      [for (final l in result.lists) l.writing],
      [const WritingMark(language: WritingLanguage.zhHans), null],
    );
    expect(followOfficial(result, official: marked), result);
    final stale = Library(
      packs: result.packs,
      lists: [
        for (final l in result.lists)
          l.copyWith(writing: const WritingMark(language: WritingLanguage.en)),
      ],
    );
    expect(followOfficial(stale, official: marked), result);
  });

  test('testFollowPackNumbersATakenNameAndRefusesAnUnknownPack', () {
    final result = followPack(
      Library(packs: [pack('mine', 'go')], lists: [list('l', 'L', 'mine')]),
      official: official,
      catalogId: 'go',
      ids: ids,
      now: now,
    );
    expect([for (final p in result.packs) p.name], ['go', 'Go（2）']);
    expect(result.lists[0].id, 'l');
    expect(() => validateLibrary(result), returnsNormally);
    expect(
      thrownKey(
        () => followPack(
          Library.empty,
          official: official,
          catalogId: 'rust',
          ids: ids,
          now: now,
        ),
      ),
      'packDeleted',
    );
  });

  test('testFollowedPacksAreSavedWithoutTheirWords', () {
    final entry = officialPacks()[0];
    final lib = followPack(
      Library(
        packs: [pack('p', 'P')],
        lists: [
          list('mine', 'Mine', 'p', words: words(['a'])),
        ],
      ),
      catalogId: entry.catalogId,
      ids: NewPackIds(
        pack: 'f',
        lists: [for (var i = 0; i < entry.lists.length; i++) 'f-$i'],
      ),
    );
    final slim = withoutFollowedWords(lib);
    for (final item in slim.lists) {
      expect(item.words.isEmpty, item.packId == 'f', reason: item.id);
    }
    expect(followOfficial(slim), followOfficial(lib));
  });

  // Review Focus 2：保存のファイルと読み直し。
  test(
    'followed lists are written with words: [] and read back from the catalog',
    () {
      final entries = officialPacks();
      final lib = followPack(
        Library(
          packs: [pack('own', 'Own')],
          lists: [
            list('own-l', 'Own list', 'own', words: words(['a', 'b'])),
          ],
        ),
        catalogId: entries[0].catalogId,
        ids: followIds(entries[0], packId: 'f'),
        now: now,
      );
      final file = WorkspaceFile(
        accountId: 'flutter:local',
        revision: 1,
        document: WorkspaceDocument(library: lib),
      );
      final saved = (jsonDecode(encodeWorkspaceFile(file)) as Map)
          .cast<String, Object?>();
      final savedLists = [
        for (final l in saved['lists'] as List)
          (l as Map).cast<String, Object?>(),
      ];
      for (final l in savedLists) {
        if (l['packId'] == 'f') {
          expect(l['words'], isEmpty, reason: '${l['id']}');
        } else {
          expect((l['words'] as List).length, 2);
        }
      }
      expect(savedLists.where((l) => l['packId'] == 'f'), isNotEmpty);
      final back = decodeWorkspaceFile(
        encodeWorkspaceFile(file),
        accountId: 'flutter:local',
      );
      expect(back.document.library, lib);
      expect(
        back.document.library.lists
            .where((l) => l.packId == 'f')
            .every((l) => l.words.isNotEmpty),
        isTrue,
      );
    },
  );

  test(
    'a followed pack missing from the catalog is removed, own packs stay',
    () {
      final lib = Library(
        packs: [
          pack('own', 'Own'),
          pack(
            'gone',
            'Gone',
            origin: const PackOrigin(
              catalogId: 'no-such-pack',
              version: 1,
              followed: true,
            ),
          ),
        ],
        lists: [
          list('own-l', 'Own list', 'own', words: words(['a'])),
          WordList(
            id: 'gone:x',
            name: 'X',
            words: words(['x']),
            createdAt: stamp,
            packId: 'gone',
            origin: const ListOrigin(listId: 'x'),
          ),
        ],
      );
      final file = WorkspaceFile(
        accountId: 'flutter:local',
        revision: 1,
        document: WorkspaceDocument(library: lib),
      );
      final back = decodeWorkspaceFile(
        encodeWorkspaceFile(file),
        accountId: 'flutter:local',
      ).document.library;
      expect([for (final p in back.packs) p.id], ['own']);
      expect([for (final l in back.lists) l.id], ['own-l']);
      expect(back.lists[0].words.length, 1);
    },
  );

  test('testOwnPacksAreThoseNotFollowed', () {
    final followed = pack(
      'f',
      'F',
      origin: const PackOrigin(catalogId: 'c', version: 1, followed: true),
    );
    final copy = pack(
      'c',
      'C',
      origin: const PackOrigin(catalogId: 'c', version: 1, followed: false),
    );
    expect(
      [
        for (final p in ownPacks([pack('a', 'A'), followed, copy])) p.id,
      ],
      ['a', 'c'],
    );
  });

  // tests/packCatalog.test.cjs
  test('testFollowOfficialPacksOfTheCatalog', () {
    final entries = officialPacks();
    expect(entries.length, 80);
    final first = entries[0], second = entries[1], third = entries[2];
    NewPackIds idsFor(OfficialPack entry, String prefix) => NewPackIds(
      pack: prefix,
      lists: [for (var i = 0; i < entry.lists.length; i++) '$prefix-$i'],
    );
    expect(catalogEntries(Library.empty).every((e) => !e.followed), isTrue);
    var lib = followPack(
      Library.empty,
      catalogId: second.catalogId,
      ids: idsFor(second, 'f2'),
      now: now,
    );
    final followed = {
      for (final e in catalogEntries(lib)) e.entry.catalogId: e.followed,
    };
    expect(
      [
        followed[first.catalogId],
        followed[second.catalogId],
        followed[third.catalogId],
      ],
      [false, true, false],
    );
    expect(
      [for (final e in catalogEntries(lib)) e.entry.catalogId],
      [for (final e in entries) e.catalogId],
    );
    lib = deletePack(lib, packId: 'f2');
    expect(catalogEntries(lib).every((e) => !e.followed), isTrue);

    // パックは終わりに、フォローして、公式のリストで、記録なし。
    final next = followPack(
      Library.empty,
      catalogId: first.catalogId,
      ids: idsFor(first, 'back'),
      now: now,
    );
    expect(() => validateLibrary(next), returnsNormally);
    expect(
      next.packs.last,
      WordPack(
        id: 'back',
        name: first.pack.name,
        createdAt: nowText,
        description: first.pack.description,
        category: first.pack.category,
        tags: first.pack.tags,
        origin: PackOrigin(
          catalogId: first.catalogId,
          version: 1,
          followed: true,
        ),
      ),
    );
    expect([for (final l in next.lists) l.id], idsFor(first, 'back').lists);
    for (final (n, item) in next.lists.indexed) {
      final source = first.lists[n];
      expect(item.name, source.name);
      expect(item.levels, source.levels);
      expect(item.words, source.words);
      expect(item.origin, ListOrigin(listId: source.id));
    }
    // もう一度フォローすると番号がつく。自作のリストが満杯でも入る。フォローの上限には入らない。
    expect(
      followPack(
        next,
        catalogId: first.catalogId,
        ids: idsFor(first, 'again'),
        now: now,
      ).packs.last.name,
      '${first.pack.name}（2）',
    );
    final filler = Library(
      packs: [...next.packs, pack('f', 'Filler')],
      lists: [
        ...next.lists,
        for (var i = 0; i < maxLists; i++)
          list('f$i', 'F$i', 'f', words: words(['a'])),
      ],
    );
    expect(
      followPack(
        filler,
        catalogId: first.catalogId,
        ids: idsFor(first, 'room'),
        now: now,
      ).packs.last.id,
      'room',
    );
    final many = Library(
      packs: [
        ...next.packs,
        for (var i = 0; i < maxFollowedPacks - 1; i++)
          pack('p$i', 'P$i', origin: PackOrigin(catalogId: 'c$i', version: 1)),
      ],
      lists: next.lists,
    );
    expect(
      thrownKey(
        () => followPack(
          many,
          catalogId: first.catalogId,
          ids: idsFor(first, 'over'),
          now: now,
        ),
      ),
      'followLimit',
    );
  });

  test('testApplyCatalogChoices', () {
    final entries = officialPacks();
    final first = entries[0], second = entries[1], third = entries[2];
    NewPackIds idsFor(OfficialPack entry, String prefix) => NewPackIds(
      pack: prefix,
      lists: [for (var i = 0; i < entry.lists.length; i++) '$prefix-$i'],
    );
    var lib = followPack(
      Library.empty,
      catalogId: first.catalogId,
      ids: idsFor(first, 'a'),
      now: now,
    );
    lib = followPack(
      lib,
      catalogId: third.catalogId,
      ids: idsFor(third, 'c'),
      now: now,
    );
    lib = Library(
      packs: [...lib.packs, pack('own', 'Own')],
      lists: [
        ...lib.lists,
        list('own-l', 'Own list', 'own', words: words(['a'])),
      ],
    );
    final choices = [
      CatalogChoice(catalogId: first.catalogId, follow: true),
      CatalogChoice(catalogId: second.catalogId, follow: true),
      CatalogChoice(catalogId: third.catalogId, follow: false),
    ];
    final next = applyCatalogChoices(
      lib,
      choices,
      ids: (e) => idsFor(e, 'n-${e.catalogId}'),
      now: now,
    );
    expect(() => validateLibrary(next), returnsNormally);
    final followed = {
      for (final e in catalogEntries(next)) e.entry.catalogId: e.followed,
    };
    expect(
      [
        followed[first.catalogId],
        followed[second.catalogId],
        followed[third.catalogId],
      ],
      [true, true, false],
    );
    expect(
      [for (final p in next.packs) p.id],
      ['a', 'own', 'n-${second.catalogId}'],
    );
    expect(next.lists.every((l) => l.packId != 'c'), isTrue);
    expect(
      applyCatalogChoices(
        next,
        [choices[1], choices[2]],
        ids: (e) => idsFor(e, 'x-${e.catalogId}'),
        now: now,
      ),
      next,
    );
    expect(applyCatalogChoices(Library.empty, [], now: now), Library.empty);
  });

  test('followOfficialPacks goes through applyCatalogChoices', () {
    var n = 0;
    final entries = officialPacks();
    final lib = followOfficialPacks(
      Library.empty,
      [entries[0], entries[1], entries[0]],
      now: now,
      newId: () => 'id${n++}',
    );
    expect([for (final p in lib.packs) p.id], ['id0', 'id1']);
    expect(lib.lists.first.id, 'id0:${entries[0].lists[0].id}');
  });

  // Swift にはない：followPack は Swift と同じく addPackFile を通るので、保存の大きさの検査（checkSizes）も当たる。
  test('followPack は addPackFile の大きさの検査を通る', () {
    final big = OfficialPack(
      catalogId: 'big',
      version: 1,
      pack: OfficialPackInfo(
        id: 'big',
        name: 'Big',
        description: 'x' * 501,
        createdAt: '2026-01-01T00:00:00.000Z',
      ),
      lists: const [
        OfficialPackList(
          id: 'l',
          name: 'L',
          words: [Word(display: 'a', input: 'a')],
          createdAt: '2026-01-01T00:00:00.000Z',
        ),
      ],
    );
    expect(
      thrownKey(
        () => followPack(
          Library.empty,
          official: [big],
          catalogId: 'big',
          ids: const NewPackIds(pack: 'f', lists: ['f:l']),
          now: now,
        ),
      ),
      'invalidPackFile',
    );
  });
}
