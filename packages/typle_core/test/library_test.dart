import 'dart:convert';

import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

import 'support/packs.dart';

/// typle-ipad の WordPackTests.swift（typle-r の tests/wordPacks.test.cjs と tests/fixtures/packs）。
/// PackLabelTests（packLabels）も含む。
void main() {
  test('testFixtures', () {
    final names = fixtureNames('packs');
    expect(names.length, greaterThan(10));
    for (final name in names) {
      final fixture = jsonDecode(fixtureText('packs', name)) as Map;
      final input = library({
        'lists': fixture['lists'],
        'packs': fixture['packs'],
      });
      final expected = library(fixture['expected']);
      final result = normalizeLibrary(lists: input.lists, packs: input.packs);
      expect(
        result,
        Library(packs: expected.packs ?? const [], lists: expected.lists),
        reason: name,
      );
      expect(() => validateLibrary(result), returnsNormally, reason: name);
      // もう一度当てても変わらない。
      expect(
        normalizeLibrary(lists: result.lists, packs: result.packs),
        result,
        reason: name,
      );
    }
  });

  test('testPacksKeepFieldsTypleDoesNotKnowAndRefuseWrongShapes', () {
    const text =
        '{"id":"p","name":"P","createdAt":"2026-10-01T00:00:00.000Z","future":1}';
    final decoded = WordPack.fromJson(
      (jsonDecode(text) as Map).cast<String, Object?>(),
    );
    expect(decoded.extra, {'future': 1});
    expect(jsonDecode(jsonEncode(decoded.toJson())), jsonDecode(text));
    for (final bad in [
      '{"id":1,"name":"P","createdAt":"x"}',
      '{"id":"p","name":"P","createdAt":"x","tags":"x"}',
      '{"id":"","name":"P","createdAt":"x"}',
      '{"id":"p","name":"P","createdAt":"x","category":null}',
      '{"id":"p","name":"P","createdAt":"x","origin":{"catalogId":"c"}}',
    ]) {
      expect(
        () =>
            WordPack.fromJson((jsonDecode(bad) as Map).cast<String, Object?>()),
        throwsFormatException,
        reason: bad,
      );
    }
  });

  test('testPackFieldsSavedAsNullAreReadAsLeftOut', () {
    WordPack read(String text) =>
        WordPack.fromJson((jsonDecode(text) as Map).cast<String, Object?>());
    const base = '"id":"p","name":"P","createdAt":"2026-09-06"';
    expect(
      read('{$base,"description":null,"tags":["t"]}'),
      read('{$base,"tags":["t"]}'),
    );
    expect(
      read('{$base,"description":"d","tags":null}'),
      read('{$base,"description":"d"}'),
    );
    expect(
      read('{$base,"origin":{"catalogId":"c","version":1,"followed":null}}')
          .origin,
      const PackOrigin(catalogId: 'c', version: 1, followed: false),
    );
    for (final followed in ['false', '"yes"', '1']) {
      expect(
        () => read(
          '{$base,"origin":{"catalogId":"c","version":1,"followed":$followed}}',
        ),
        throwsFormatException,
        reason: followed,
      );
    }
    expect(
      read('{$base,"origin":{"catalogId":"c","version":1,"followed":true}}')
          .isFollowed,
      isTrue,
    );
  });

  test('testValidateLibraryRefusesWhatASaveMustNotContain', () {
    final one = list('a', 'a', 'p');
    final p = pack('p', 'P');
    expect(
      () => validateLibrary(Library(packs: [p], lists: [one])),
      returnsNormally,
    );
    final labelled = [
      one.copyWith(group: 'g'),
      one.copyWith(category: 'c'),
      one.copyWith(tags: ['t']),
    ];
    final bare = one.copyWith(packId: null);
    final cases = <(String, Library)>[
      (
        'a list in a pack that does not exist',
        Library(
          packs: [p, pack('q', 'Q')],
          lists: [
            list('a', 'a', 'r'),
            list('b', 'b', 'q'),
            list('c', 'c', 'p'),
          ],
        ),
      ),
      (
        'a list without a packId',
        Library(
          packs: [p],
          lists: [
            one,
            bare.copyWith(id: 'b', name: 'b'),
          ],
        ),
      ),
      (
        'a pack without lists',
        Library(packs: [p, pack('q', 'Q')], lists: [one]),
      ),
      (
        'two packs with one name',
        Library(
          packs: [p, pack('q', ' p ')],
          lists: [one, list('b', 'b', 'q')],
        ),
      ),
      (
        'two packs with one id',
        Library(packs: [p, pack('p', 'Q')], lists: [one]),
      ),
      ('a blank pack name', Library(packs: [pack('p', ' ')], lists: [one])),
      (
        'a pack name over the limit',
        Library(packs: [pack('p', 'n' * 201)], lists: [one]),
      ),
      (
        'a description over the limit',
        Library(
          packs: [pack('p', 'P', description: 'd' * 501)],
          lists: [one],
        ),
      ),
      (
        'a category over the limit',
        Library(
          packs: [pack('p', 'P', category: 'c' * 51)],
          lists: [one],
        ),
      ),
      (
        'a tag over the limit',
        Library(
          packs: [
            pack('p', 'P', tags: ['t' * 51]),
          ],
          lists: [one],
        ),
      ),
      (
        'more tags than the limit',
        Library(
          packs: [
            pack('p', 'P', tags: [for (var i = 0; i < 21; i++) 't$i']),
          ],
          lists: [one],
        ),
      ),
      (
        'a list name repeated in a pack',
        Library(packs: [p], lists: [one, list('b', 'A', 'p')]),
      ),
      ('a list with a group', Library(packs: [p], lists: [labelled[0]])),
      ('a list with a category', Library(packs: [p], lists: [labelled[1]])),
      ('a list with tags', Library(packs: [p], lists: [labelled[2]])),
    ];
    for (final (reason, library) in cases) {
      expect(
        thrownKey(() => validateLibrary(library)),
        'invalidWorkspace',
        reason: reason,
      );
    }
    // パックそのものに上限はない：どのパックもリストを持つので、リストの上限がパックを抑える。
    expect(
      () => validateLibrary(
        Library(
          packs: [for (var i = 0; i < 151; i++) pack('p$i', 'P$i')],
          lists: [for (var i = 0; i < 151; i++) list('l$i', 'l$i', 'p$i')],
        ),
      ),
      returnsNormally,
    );
  });

  test('testValidateLibraryRefusesOverlappingLevelsAsLevelsConflict', () {
    final packs = [pack('p', 'P'), pack('q', 'Q')];
    final z = list('z', 'z', 'q');
    expect(
      thrownKey(
        () => validateLibrary(
          Library(
            packs: packs,
            lists: [
              list('a', 'a', 'p', levels: ['初級']),
              list('b', 'b', 'p', levels: ['初級']),
              z,
            ],
          ),
        ),
      ),
      'levelsConflict',
    );
    expect(
      thrownKey(
        () => validateLibrary(
          Library(
            packs: packs,
            lists: [
              list('a', '初級', 'p'),
              list('b', 'b', 'p', levels: ['初級']),
              z,
            ],
          ),
        ),
      ),
      'levelsConflict',
    );
    // 経路はそのまま比べ、パックの中でだけ比べる。
    expect(
      () => validateLibrary(
        Library(
          packs: packs,
          lists: [
            list('a', 'a', 'p', levels: ['初級']),
            list('b', 'b', 'p', levels: ['初級 ']),
            list('c', 'c', 'p', levels: ['中級']),
            list('e', 'e', 'q', levels: ['初級']),
          ],
        ),
      ),
      returnsNormally,
    );
  });

  test('testValidateLibraryRefusesMoreThanOneLevel', () {
    final packs = [pack('p', 'P')];
    expect(
      thrownKey(
        () => validateLibrary(
          Library(
            packs: packs,
            lists: [
              list('a', 'a', 'p', levels: ['基本', '初級']),
            ],
          ),
        ),
      ),
      'tooManyLevels',
    );
    expect(
      thrownKey(
        () => validateLibrary(
          Library(
            packs: packs,
            lists: [
              list('a', 'a', 'p', levels: ['基本', '基本']),
            ],
          ),
        ),
      ),
      'tooManyLevels',
    );
    expect(
      () => validateLibrary(
        Library(
          packs: packs,
          lists: [
            list('a', 'a', 'p', levels: ['基本・初級']),
          ],
        ),
      ),
      returnsNormally,
    );
  });

  test('testSeveralLevelsAreJoinedIntoOneWithinTheLimit', () {
    final packs = [pack('p', 'P')];
    List<List<String>?> levels(List<WordList> items) => [
      for (final l in normalizeLibrary(lists: items, packs: packs).lists)
        l.levels,
    ];
    final a = 'a' * 50, a48 = 'a' * 48;
    expect(
      levels([
        list('a', 'a', 'p', levels: ['基本', '初級']),
      ]),
      [
        ['基本・初級'],
      ],
    );
    expect(
      levels([
        list('a', 'a', 'p', levels: [' 基本 ', '', '基本']),
      ]),
      [
        ['基本・基本'],
      ],
    );
    expect(
      levels([
        list('a', 'a', 'p', levels: [' ', '']),
      ]),
      [null],
    );
    expect(
      levels([
        list('a', 'a', 'p', levels: [a, 'b']),
      ]),
      [
        [a],
      ],
    );
    expect(
      levels([
        list('a', 'a', 'p', levels: [a48, ' b c ']),
      ]),
      [
        ['$a48・b'],
      ],
    );
    expect(
      levels([
        list('a', 'a', 'p', levels: [a48, '😀']),
      ]),
      [
        [a48],
      ],
    );
    expect(
      levels([
        list('a', 'a', 'p', levels: ['・基本・ ', ' ・ ', '初級・']),
      ]),
      [
        ['基本・初級'],
      ],
    );
    expect(
      levels([
        list('a', 'a', 'p', levels: ['・', ' ']),
      ]),
      [null],
    );
    expect(
      levels([
        list('a', 'a', 'p', levels: [' 基本 ']),
      ]),
      [
        [' 基本 '],
      ],
    );
    expect(
      levels([
        list('a', 'a', 'p', levels: ['基本・初級']),
        list('b', 'b', 'p', levels: ['基本', '初級']),
      ]),
      [
        ['基本・初級'],
        ['基本・初級（2）'],
      ],
    );
  });

  test('testALevelWithANumberStaysWithinItsLimit', () {
    final lists = [
      for (var i = 0; i < 12; i++) list('l$i', 'l$i', 'p', levels: ['a' * 50]),
    ];
    final result = normalizeLibrary(lists: lists, packs: [pack('p', 'P')]);
    expect(result.lists[11].levels?[0], '${'a' * 46}（12）');
    expect(result.lists.every((l) => (l.levels?[0].length ?? 0) <= 50), isTrue);
    expect(() => validateLibrary(result), returnsNormally);
  });

  test('testMoreListsThanTheLimitConvertToOneListPacks', () {
    final library = normalizeLibrary(
      lists: [for (var i = 0; i < 151; i++) list('l$i', 'l$i', null)],
    );
    expect(library.packs.length, 151);
    expect(() => validateLibrary(library), returnsNormally);
  });

  test('testImportedLevel', () {
    expect(importedLevel(['基本', ' 初級 ']), '基本・初級');
    expect(importedLevel([' ・基本 ', '']), '・基本');
    expect(importedLevel(['', ' ']), isNull);
    expect(importedLevel(null), isNull);
  });

  final shared = Library(
    packs: [
      pack('p', 'Linux', category: 'プログラミング', tags: ['Linux']),
      pack('q', 'Solo'),
    ],
    lists: [
      list('a', 'a', 'p', levels: ['基本']),
      list('b', 'b', 'p'),
      list('s', 'Solo', 'q'),
    ],
  );

  test('testViewListsGivesPackLabelsAndAGroupOnlyInAPackOfTwoOrMore', () {
    final view = viewLists(shared);
    expect(
      [view[0].group, view[0].category, view[0].packId],
      ['Linux', 'プログラミング', 'p'],
    );
    expect(view[0].tags, ['Linux']);
    expect(view[2].group, isNull);
    expect(view[2].category, isNull);
    expect(view[2].tags, isNull);
    expect(shared.lists[0].group, isNull);
  });

  test('testViewListsGivesAListWithLevelsItsGroupWhenAlone', () {
    final solo = Library(
      packs: [pack('p', 'Linux'), pack('q', 'Plain')],
      lists: [
        list('a', 'a', 'p', levels: ['基本']),
        list('b', 'b', 'q'),
      ],
    );
    final view = viewLists(solo);
    expect(view[0].group, 'Linux');
    expect(view[1].group, isNull);
    expect(applyListChange(solo, view), solo);
  });

  test('testApplyListChangePutsEditsBackIntoThePacks', () {
    final view = viewLists(shared);
    var next = applyListChange(shared, [
      for (final item in view)
        item.id == 'b' ? item.copyWith(tags: ['Linux', 'zsh']) : item,
    ]);
    expect(next.packs[0].tags, ['Linux', 'zsh']);
    expect(
      next.lists.any(
        (l) => l.tags != null || l.group != null || l.category != null,
      ),
      isFalse,
    );
    // packId のない新しいリストは、自分のパックを持つ。
    next = applyListChange(shared, [
      ...view,
      WordList(
        id: 'n',
        name: 'New',
        words: words(['ls']),
        createdAt: stamp,
        category: 'X',
      ),
    ]);
    expect(
      next.packs.last,
      const WordPack(
        id: 'pack-n',
        name: 'New',
        createdAt: stamp,
        category: 'X',
      ),
    );
    // リストが 1 つのパックは、リストの名前の変更に従う。
    next = applyListChange(shared, [
      for (final item in view)
        item.id == 's' ? item.copyWith(name: 'Renamed') : item,
    ]);
    expect(next.packs[1].name, 'Renamed');
    next = applyListChange(shared, [
      for (final item in view)
        item.id == 'a' ? item.copyWith(name: 'a2') : item,
    ]);
    expect(next.packs[0].name, 'Linux');
    // 最後のリストを消すとパックも消える。
    next = applyListChange(shared, [
      for (final item in view)
        if (item.id != 's') item,
    ]);
    expect(next.packs.map((p) => p.id), ['p']);
    expect(() => validateLibrary(next), returnsNormally);
  });

  test('testApplyListChangeLeavesAnUnchangedViewAndClearsDroppedLabels', () {
    expect(applyListChange(shared, viewLists(shared)), shared);
    var next = applyListChange(shared, [
      for (final item in viewLists(shared))
        if (item.id != 'b')
          item.id == 'a'
              ? item.copyWith(category: ' ', tags: <String>[])
              : item,
    ]);
    expect(next.packs[0].category, isNull);
    expect(next.packs[0].tags, isNull);
    next = applyListChange(shared, [
      for (final item in viewLists(shared))
        item.id == 'b' ? item.copyWith(category: null, tags: null) : item,
    ]);
    expect(next.packs[0].category, isNull);
    expect(next.packs[0].tags, isNull);
    expect(() => validateLibrary(next), returnsNormally);
  });

  // Review Focus 3：パックの知らない項目は、読み込みと保存を通っても落ちない。
  test('パックの知らない項目は保存を通って残る', () {
    const saved =
        '{"version":1,"accountId":"g","revision":1,"devices":[],"packs":[{"id":"p","name":"X","createdAt":"2026-01-01","shared":true,"future":{"a":[1,null]}}],"lists":[{"id":"x","name":"X","packId":"p","createdAt":"2026-01-01","words":[{"display":"a","input":"a","annotation":""}],"records":[]}]}';
    final decoded = decodeWorkspaceFile(saved, accountId: 'g');
    expect(decoded.packs[0].extra, {
      'shared': true,
      'future': {
        'a': [1, null],
      },
    });
    final written = jsonDecode(encodeWorkspaceFile(decoded)) as Map;
    expect(
      (written['packs'] as List)[0],
      ((jsonDecode(saved) as Map)['packs'] as List)[0],
    );
    expect(
      decodeWorkspaceFile(encodeWorkspaceFile(decoded), accountId: 'g'),
      decoded,
    );
  });

  // PackLabelTests
  test('testLabelsCountEachNameOnceIgnoringCaseInNumericOrder', () {
    final packs = [
      pack('a', 'A', category: '語学', tags: ['Go', 'v10']),
      pack('b', 'B', category: ' 語学 ', tags: ['go', 'v9']),
      pack('c', 'C'),
      pack('d', 'D', category: ''),
    ];
    final labels = packLabels(packs);
    expect(labels.categories, [const LabelCount(name: '語学', count: 2)]);
    expect(labels.tags, [
      const LabelCount(name: 'Go', count: 2),
      const LabelCount(name: 'v9', count: 1),
      const LabelCount(name: 'v10', count: 1),
    ]);
    expect(labels.uncategorized, 2);
  });
}
