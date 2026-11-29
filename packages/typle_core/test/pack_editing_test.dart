import 'dart:convert';

import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

import 'support/packs.dart';

/// typle-ipad の PackEditingTests.swift（typle-r の tests/packEditing.test.cjs と、packOverview・packPractice・
/// practiceView）。
void main() {
  Library sample() => Library(
    packs: [
      pack('p', 'Linux', category: 'プログラミング', tags: ['Linux']),
      pack('q', 'Go'),
    ],
    lists: [
      list(
        'a',
        '基本',
        'p',
        words: words(['ls', 'cat']),
        records: const [
          StoredRecord(time: 5, date: '2026-10-05T00:00:00.000Z'),
        ],
        createdAt: '2026-09-01T00:00:00.000Z',
      ),
      list('g', '基本', 'q', words: words(['go'])),
      list('b', '応用', 'p', words: words(['grep'])),
    ],
  );

  List<String> ids(Library library) => [for (final l in library.lists) l.id];

  WordList input(
    String id,
    String name, {
    List<Word>? words,
    List<String>? levels,
    WritingMark? writing,
  }) => WordList(
    id: id,
    name: name,
    words: words ?? [const Word(display: 'x', input: 'x')],
    createdAt: stamp,
    levels: levels,
    writing: writing,
  );

  /// [library] の [index] 番目のリストを [change] で変えたもの（Swift の `lib.lists[i].x = …`）。
  Library changeList(
    Library library,
    int index,
    WordList Function(WordList) change,
  ) => Library(
    packs: library.packs,
    lists: [
      for (final (i, l) in library.lists.indexed) i == index ? change(l) : l,
    ],
  );

  test('testPackOverviewsGiveEachPackItsListsWithTotals', () {
    final overviews = packOverviews(sample());
    final p = overviews[0], q = overviews[1];
    expect([for (final o in p.lists) o.list.id], ['a', 'b']);
    expect(
      [p.position, p.wordCount, p.practiceCount, p.practicedListCount],
      [0, 3, 1, 1],
    );
    expect(
      p.lastPracticed,
      parseDate('2026-10-05T00:00:00.000Z')!.millisecondsSinceEpoch.toDouble(),
    );
    expect(p.lists[0].list.category, 'プログラミング');
    expect([q.position, q.practiceCount, q.practicedListCount], [1, 0, 0]);
    expect(q.lastPracticed, isNull);
  });

  test('testAPackIsFoundByItsNameLabelsListNamesAndWords', () {
    final p = packOverviews(sample())[0];
    for (final query in ['linux', 'プログラ', '応用', 'GREP', ' cat ', '']) {
      expect(matchesPackQuery(p, query), isTrue, reason: query);
    }
    expect(matchesPackQuery(p, 'go'), isFalse);
    expect(matchingListIds(p, '応用'), ['b']);
    expect(matchingListIds(p, 'cat'), ['a']);
    expect(matchingListIds(p, 'linux'), isEmpty);
    expect(matchingListIds(p, ''), isEmpty);
  });

  test('testCreatePackFromListsMovesTheListsIntoANewPack', () {
    final next = createPackFromLists(
      sample(),
      const PackInput(
        name: ' New ',
        description: ' ',
        category: ' c ',
        tags: ['t', 'T'],
      ),
      listIds: ['g', 'b', 'g'],
      packId: 'pn',
      now: parseDate('2026-10-02T00:00:00Z'),
    );
    expect(() => validateLibrary(next), returnsNormally);
    expect([for (final p in next.packs) p.id], ['p', 'pn']);
    expect(
      next.packs.last,
      const WordPack(
        id: 'pn',
        name: 'New',
        createdAt: '2026-10-02T00:00:00.000Z',
        category: 'c',
        tags: ['t'],
      ),
    );
    expect(
      [
        for (final l in next.lists) [l.id, l.packId ?? ''],
      ],
      [
        ['a', 'p'],
        ['g', 'pn'],
        ['b', 'pn'],
      ],
    );
    expect(next.lists[1].words, words(['go']));
    // リストを動かしても新しいリストはできないので、いっぱいのライブラリでもパックを作れる。
    final full = Library(
      packs: [for (var i = 0; i < maxLists; i++) pack('p$i', 'P$i')],
      lists: [for (var i = 0; i < maxLists; i++) list('l$i', 'l$i', 'p$i')],
    );
    expect(
      createPackFromLists(
        full,
        const PackInput(name: 'N'),
        listIds: ['l0', 'l1'],
        packId: 'pn',
      ).packs.length,
      maxLists - 1,
    );
  });

  test('testCreatePackFromListsRefusesWhatItCannotDo', () {
    expect(
      thrownKey(
        () => createPackFromLists(
          sample(),
          const PackInput(name: ' linux '),
          listIds: ['g'],
          packId: 'pn',
        ),
      ),
      'packNameDuplicate',
    );
    expect(
      thrownKey(
        () => createPackFromLists(
          sample(),
          const PackInput(name: ' '),
          listIds: ['g'],
          packId: 'pn',
        ),
      ),
      'packNameRequired',
    );
    expect(
      thrownKey(
        () => createPackFromLists(
          sample(),
          const PackInput(name: 'N'),
          listIds: [],
          packId: 'pn',
        ),
      ),
      'packListsRequired',
    );
    expect(
      thrownKey(
        () => createPackFromLists(
          sample(),
          const PackInput(name: 'N'),
          listIds: ['zz'],
          packId: 'pn',
        ),
      ),
      'listDeleted',
    );
    expect(
      thrownKey(
        () => createPackFromLists(
          sample(),
          const PackInput(name: 'N'),
          listIds: ['a', 'g'],
          packId: 'pn',
        ),
      ),
      'listNameDuplicate',
    );
    var levelled = changeList(sample(), 2, (l) => l.copyWith(levels: ['初級']));
    levelled = changeList(
      levelled,
      1,
      (l) => l.copyWith(name: 'Go', levels: ['初級']),
    );
    expect(
      thrownKey(
        () => createPackFromLists(
          levelled,
          const PackInput(name: 'N'),
          listIds: ['b', 'g'],
          packId: 'pn',
        ),
      ),
      'levelsConflict',
    );
    final base = sample();
    final followed = Library(
      packs: [
        base.packs[0],
        base.packs[1].copyWith(
          origin: const PackOrigin(catalogId: 'q', version: 1),
        ),
      ],
      lists: base.lists,
    );
    expect(
      thrownKey(
        () => createPackFromLists(
          followed,
          const PackInput(name: 'N'),
          listIds: ['g'],
          packId: 'pn',
        ),
      ),
      'packFollowed',
    );
  });

  test('testUpdatePack', () {
    final next = updatePack(
      sample(),
      packId: 'p',
      const PackInput(
        name: 'Linux2',
        description: 'd',
        category: '',
        tags: ['x'],
      ),
    );
    expect(
      next.packs[0],
      const WordPack(
        id: 'p',
        name: 'Linux2',
        createdAt: stamp,
        description: 'd',
        tags: ['x'],
      ),
    );
    expect(
      updatePack(
        next,
        packId: 'p',
        const PackInput(name: 'Linux2', description: ''),
      ).packs[0].description,
      isNull,
    );
    expect(
      updatePack(
        sample(),
        packId: 'p',
        const PackInput(name: 'LINUX'),
      ).packs[0].name,
      'LINUX',
    );
    expect(
      thrownKey(
        () => updatePack(sample(), packId: 'p', const PackInput(name: ' go ')),
      ),
      'packNameDuplicate',
    );
    expect(
      thrownKey(
        () => updatePack(sample(), packId: 'p', const PackInput(name: '')),
      ),
      'packNameRequired',
    );
    expect(
      thrownKey(
        () => updatePack(
          sample(),
          packId: 'p',
          PackInput(name: 'N', description: 'd' * 501),
        ),
      ),
      'invalidWorkspace',
    );
    expect(
      thrownKey(
        () => updatePack(sample(), packId: 'zz', const PackInput(name: 'N')),
      ),
      'packDeleted',
    );
  });

  test('testReorderPackLists', () {
    expect(ids(reorderPackLists(sample(), packId: 'p', ['b', 'a'])), [
      'b',
      'g',
      'a',
    ]);
    expect(
      thrownKey(() => reorderPackLists(sample(), packId: 'zz', [])),
      'packDeleted',
    );
    expect(ids(reorderPackLists(sample(), packId: 'p', ['x', 'b', 'g', 'a'])), [
      'b',
      'g',
      'a',
    ]);
    expect(ids(reorderPackLists(sample(), packId: 'p', ['b', 'b', 'a'])), [
      'b',
      'g',
      'a',
    ]);
    final base = sample();
    final more = Library(
      packs: base.packs,
      lists: [...base.lists, list('c', '発展', 'p')],
    );
    expect(ids(reorderPackLists(more, packId: 'p', ['b'])), [
      'b',
      'g',
      'a',
      'c',
    ]);
    expect(ids(reorderPackLists(more, packId: 'p', ['c', 'x'])), [
      'c',
      'g',
      'a',
      'b',
    ]);
    expect(ids(reorderPackLists(more, packId: 'p', [])), ['a', 'g', 'b', 'c']);
  });

  test('testDeletePack', () {
    final next = deletePack(sample(), packId: 'p');
    expect([for (final p in next.packs) p.id], ['q']);
    expect(ids(next), ['g']);
    expect(thrownKey(() => deletePack(sample(), packId: 'zz')), 'packDeleted');
  });

  test('testSaveListInPackEditsInPlace', () {
    final next = saveListInPack(
      sample(),
      input('a', 'ls 基本', words: words(['new'])),
      packId: 'p',
      editing: true,
    );
    expect(() => validateLibrary(next), returnsNormally);
    expect(ids(next), ['a', 'g', 'b']);
    final expected = sample().lists[0].copyWith(
      name: 'ls 基本',
      words: words(['new']),
    );
    expect(next.lists[0], expected);
    expect(next.packs[0], sample().packs[0]);
    expect(
      thrownKey(
        () => saveListInPack(
          sample(),
          input('x', 'X'),
          packId: 'p',
          editing: true,
        ),
      ),
      'listDeleted',
    );
    expect(
      thrownKey(
        () => saveListInPack(
          sample(),
          input('a', 'X'),
          packId: 'zz',
          editing: true,
        ),
      ),
      'packDeleted',
    );
    expect(
      thrownKey(
        () => saveListInPack(
          sample(),
          input('x', '応用'),
          packId: 'p',
          editing: false,
        ),
      ),
      'listNameDuplicate',
    );
    expect(
      thrownKey(
        () => saveListInPack(
          sample(),
          input('x', 'X', words: const []),
          packId: 'p',
          editing: false,
        ),
      ),
      'wordsRequired',
    );
  });

  test('ほかのパックへ動かしても、記録・苦手な単語・作成日はそのまま', () {
    final base = sample();
    final source = base.lists[0].copyWith(
      weakReview: const WeakReview(
        date: '2026-10-06T00:00:00.000Z',
        missed: [MissedWord(word: 'ls', count: 2)],
      ),
    );
    final lib = Library(
      packs: base.packs,
      lists: [source, ...base.lists.skip(1)],
    );
    final moved = saveListInPack(
      lib,
      input('a', '基本の移動', words: words(['ls', 'cat', 'pwd'])),
      packId: 'q',
      editing: true,
    );
    final saved = moved.lists.singleWhere((l) => l.id == 'a');
    expect(saved.packId, 'q');
    expect(saved.records, source.records);
    expect(saved.weakReview, source.weakReview);
    expect(saved.createdAt, source.createdAt);
    expect(() => validateLibrary(moved), returnsNormally);
  });

  test('testSaveListInPackMovesAListAndDropsAnEmptyPack', () {
    final moved = saveListInPack(
      sample(),
      input('b', '応用'),
      packId: 'q',
      editing: true,
    );
    expect(ids(moved), ['a', 'g', 'b']);
    expect(moved.lists[2].packId, 'q');
    expect(
      thrownKey(
        () => saveListInPack(
          sample(),
          input('a', '基本'),
          packId: 'q',
          editing: true,
        ),
      ),
      'listNameDuplicate',
    );
    final home = saveListInPack(
      sample(),
      input('g', '基本2'),
      packId: 'p',
      editing: true,
    );
    expect([for (final p in home.packs) p.id], ['p']);
    expect(ids(home), ['a', 'b', 'g']);
    final lib = Library(
      packs: sample().packs,
      lists: [
        list('a', 'A', 'p'),
        list('g', 'G', 'q'),
        list('b', 'B', 'p'),
        list('h', 'H', 'q'),
      ],
    );
    expect(
      ids(saveListInPack(lib, input('g', 'G'), packId: 'p', editing: true)),
      ['a', 'b', 'g', 'h'],
    );
    expect(
      ids(saveListInPack(lib, input('a', 'A'), packId: 'q', editing: true)),
      ['g', 'b', 'h', 'a'],
    );
  });

  test('testSaveListInPackWithNoPackMakesOneAndTidiesLevels', () {
    final next = saveListInPack(
      sample(),
      input('n', ' Rust ', levels: ['', ' 初級 ']),
      packId: null,
      editing: false,
    );
    expect(() => validateLibrary(next), returnsNormally);
    expect(next.packs.last.id, 'pack-n');
    expect(next.packs.last.name, 'Rust');
    expect(next.lists.last.levels, ['初級']);
    expect(
      saveListInPack(
        sample(),
        input('n', 'Rust', levels: [' ']),
        packId: null,
        editing: false,
      ).lists.last.levels,
      isNull,
    );
    expect(
      thrownKey(
        () => saveListInPack(
          sample(),
          input('n', 'Rust', levels: ['x' * 51]),
          packId: null,
          editing: false,
        ),
      ),
      'invalidWorkspace',
    );
    expect(
      thrownKey(
        () => saveListInPack(
          sample(),
          input('n', 'Rust', levels: ['1', '2']),
          packId: null,
          editing: false,
        ),
      ),
      'tooManyLevels',
    );
  });

  test('testDuplicateListCopiesIntoTheSamePack', () {
    final lists = [...sample().lists, list('x', '基本（コピー）', 'q')];
    String suffix(int n) => '（コピー${n == 1 ? '' : '$n'}）';
    final result = duplicateList(lists, id: 'a', copyId: 'c', suffix: suffix);
    expect(result.copy.packId, 'p');
    expect(result.copy.name, '基本（コピー）');
    expect(result.lists.last, result.copy);
    expect(
      duplicateList(
        result.lists,
        id: 'a',
        copyId: 'd',
        suffix: suffix,
      ).copy.name,
      '基本（コピー2）',
    );
    expect(
      duplicateList(
        [
          list(
            'a',
            'A',
            'p',
            writing: const WritingMark(language: WritingLanguage.fr),
          ),
        ],
        id: 'a',
        copyId: 'b',
        suffix: (n) => '（$n）',
      ).copy.writing,
      const WritingMark(language: WritingLanguage.fr),
    );
  });

  test('testSaveListChecksTheNameOnlyAmongListsOfTheSamePack', () {
    final lists = sample().lists;
    expect(saveList(lists, list('n', 'Go2', 'p'), editing: false).length, 4);
    expect(saveList(lists, list('n', '応用', 'q'), editing: false).length, 4);
    expect(
      thrownKey(() => saveList(lists, list('n', '応用', 'p'), editing: false)),
      'listNameDuplicate',
    );
    expect(
      thrownKey(() => saveList(lists, list('n', '基本', 'q'), editing: false)),
      'listNameDuplicate',
    );
    expect(
      thrownKey(() => saveList(lists, list('n', '基本', null), editing: false)),
      'listNameDuplicate',
    );
  });

  test('testSaveListInPackRefusesLevelsThatLeaveAListOutOfReach', () {
    final lib = Library(
      packs: sample().packs,
      lists: [
        list('a', 'A', 'p', levels: ['基本']),
        list('b', '応用', 'p'),
        list('g', 'G', 'q', levels: ['初級']),
      ],
    );
    String? refused(WordList item, String? packId, {bool editing = false}) =>
        thrownKey(
          () => saveListInPack(lib, item, packId: packId, editing: editing),
        );
    expect(refused(input('n', 'N', levels: [' 基本 ']), 'p'), 'levelsConflict');
    expect(refused(input('n', '基本'), 'p'), 'levelsConflict');
    expect(refused(input('n', 'N', levels: ['応用']), 'p'), 'levelsConflict');
    expect(
      refused(input('g', 'G', levels: ['基本']), 'p', editing: true),
      'levelsConflict',
    );
    expect(
      saveListInPack(
        lib,
        input('a', 'A', levels: ['基本']),
        packId: 'p',
        editing: true,
      ).lists[0].levels,
      ['基本'],
    );
    expect(
      saveListInPack(
        lib,
        input('n', 'N', levels: ['中級']),
        packId: 'p',
        editing: false,
      ).lists.last.levels,
      ['中級'],
    );
    expect(
      saveListInPack(
        lib,
        input('n', 'N', levels: ['初級 ']),
        packId: 'p',
        editing: false,
      ).lists.length,
      4,
    );
    expect(
      saveListInPack(
        lib,
        input('n', 'N', levels: ['応用']),
        packId: 'q',
        editing: false,
      ).lists.length,
      4,
    );
    expect(
      saveListInPack(
        lib,
        input('n', '応用', levels: ['基本']),
        packId: null,
        editing: false,
      ).lists.length,
      4,
    );
  });

  test('testTidyLevels', () {
    expect(thrownKey(() => tidyLevels(['基本', '初級'])), 'tooManyLevels');
    expect(thrownKey(() => tidyLevels(['基本', '基本'])), 'tooManyLevels');
    expect(
      thrownKey(() => tidyLevels(['1', '2', '3', '4', '5', '6'])),
      'tooManyLevels',
    );
    expect(tidyLevels([' ', ' 基本 ', '']), ['基本']);
    expect(tidyLevels(['', ' ']), isNull);
    expect(thrownKey(() => tidyLevels(['x' * 51])), 'invalidWorkspace');
    expect(
      thrownKey(
        () => saveListInPack(
          sample(),
          input('a', '基本', levels: ['中級1', 'A']),
          packId: 'p',
          editing: true,
        ),
      ),
      'tooManyLevels',
    );
  });

  test('testTheOfficialPacksHaveNoListsOutOfReach', () {
    for (final entry in officialPacks()) {
      final paths = [
        for (final l in entry.lists)
          (l.levels ?? const <String>[]).isEmpty ? [l.name] : l.levels!,
      ];
      for (final (i, a) in paths.indexed) {
        for (final (j, b) in paths.indexed) {
          if (i != j && a.length <= b.length) {
            expect(
              pathsOverlap(a, b),
              isFalse,
              reason: '${entry.pack.name}: $a / $b',
            );
          }
        }
      }
    }
  });

  // フォローしている公式パック：変えるのはカタログなので、編集は拒む（削除と記録はできる）。
  const officialJson =
      '{"catalogId":"cat","version":1,"pack":{"id":"cat","name":"公式","createdAt":"2026-10-01T00:00:00.000Z"},"lists":[{"id":"o1","name":"公式1","words":[{"display":"ls","input":"ls","annotation":""}],"createdAt":"2026-10-01T00:00:00.000Z"},{"id":"o2","name":"公式2","words":[{"display":"ls","input":"ls","annotation":""}],"createdAt":"2026-10-01T00:00:00.000Z"}]}';
  final official = OfficialPack.fromJson(
    (jsonDecode(officialJson) as Map).cast<String, Object?>(),
  );

  Library followedLibrary() => followPack(
    sample(),
    official: [official],
    catalogId: 'cat',
    ids: const NewPackIds(pack: 'f', lists: ['fl1', 'fl2']),
  );

  test('testEditsToAFollowedPackAreRefused', () {
    final lib = followedLibrary();
    expect(
      thrownKey(() => updatePack(lib, packId: 'f', const PackInput(name: 'x'))),
      'packFollowed',
    );
    expect(
      thrownKey(() => reorderPackLists(lib, packId: 'f', ['fl2', 'fl1'])),
      'packFollowed',
    );
    expect(
      thrownKey(
        () =>
            saveListInPack(lib, input('n', 'new'), packId: 'f', editing: false),
      ),
      'packFollowed',
    );
    expect(
      thrownKey(
        () => saveListInPack(
          lib,
          input('fl1', 'edit'),
          packId: 'f',
          editing: true,
        ),
      ),
      'packFollowed',
    );
    expect(
      thrownKey(
        () => duplicateList(
          lib.lists,
          id: 'fl1',
          copyId: 'c',
          suffix: (n) => '（$n）',
        ),
      ),
      'packFollowed',
    );
    // フォローしているパックへ、またはそこからリストを動かすのも拒む。
    expect(
      thrownKey(
        () => saveListInPack(lib, input('a', 'a'), packId: 'f', editing: true),
      ),
      'packFollowed',
    );
    expect(
      thrownKey(
        () => saveListInPack(
          lib,
          input('fl1', 'fl1'),
          packId: 'p',
          editing: true,
        ),
      ),
      'packFollowed',
    );
    expect(
      thrownKey(
        () => saveListInPack(
          lib,
          input('fl1', 'fl1'),
          packId: null,
          editing: true,
        ),
      ),
      'packFollowed',
    );
  });

  test('testOwnPacksStillEditBesideFollowedOnesAndDeletePackUnfollows', () {
    final lib = followedLibrary();
    expect(
      updatePack(
        lib,
        packId: 'p',
        const PackInput(name: 'Linux2'),
      ).packs.firstWhere((p) => p.id == 'p').name,
      'Linux2',
    );
    expect(deletePack(lib, packId: 'f').packs.any((p) => p.id == 'f'), isFalse);
    expect(
      deletePack(lib, packId: 'f').lists.any((l) => l.packId == 'f'),
      isFalse,
    );
    // フォローしているパックのコピーは、origin のない自分のパック。
    final copied = copyPack(
      lib,
      packId: 'f',
      ids: const NewPackIds(pack: 'c', lists: ['c1', 'c2']),
      suffix: (n) => '（$n）',
    );
    expect(copied.packs.firstWhere((p) => p.id == 'c').origin, isNull);
    final lists = copied.lists.where((l) => l.packId == 'c').toList();
    expect(lists.length, 2);
    expect(lists.every((l) => l.origin == null), isTrue);
    expect(
      updatePack(
        copied,
        packId: 'c',
        const PackInput(name: 'mine'),
      ).packs.firstWhere((p) => p.id == 'c').name,
      'mine',
    );
  });

  test('testSaveListInPackSetsAndRemovesWriting', () {
    final marked = saveListInPack(
      sample(),
      input(
        'w',
        'Words',
        writing: const WritingMark(language: WritingLanguage.en),
      ),
      packId: 'q',
      editing: false,
    );
    WritingMark? writingOf(Library lib) =>
        lib.lists.firstWhere((l) => l.id == 'w').writing;
    expect(writingOf(marked), const WritingMark(language: WritingLanguage.en));
    expect(
      writingOf(
        saveListInPack(marked, input('w', 'Words'), packId: 'q', editing: true),
      ),
      isNull,
    );
    expect(
      writingOf(
        saveListInPack(
          marked,
          input(
            'w',
            'Words',
            writing: const WritingMark(language: WritingLanguage.ja),
          ),
          packId: 'q',
          editing: true,
        ),
      ),
      const WritingMark(language: WritingLanguage.ja),
    );
  });

  PackOverview overview(
    String name,
    int position, [
    double? lastPracticed,
    int wordCount = 1,
  ]) => PackOverview(
    pack: pack(name, name),
    lists: const [],
    position: position,
    wordCount: wordCount,
    practiceCount: 0,
    practicedListCount: 0,
    lastPracticed: lastPracticed,
  );

  Library twoLists() => Library(
    packs: [pack('p', 'Linux', category: 'プログラミング', tags: [])],
    lists: [
      list('a', 'Files', 'p', words: words(['ls'])),
      list('b', 'Moves', 'p', words: words(['cd'])),
    ],
  );

  test('testSortPacks', () {
    expect(
      [
        for (final o in sortPacks([
          overview('b', 1),
          overview('a', 2),
          overview('a', 3),
        ], order: ListOrder.name))
          '${o.pack.name}${o.position}',
      ],
      ['a3', 'a2', 'b1'],
    );
    expect(
      [
        for (final o in sortPacks([
          overview('new', 2),
          overview('old', 1, 100),
        ], order: ListOrder.practiced))
          o.pack.name,
      ],
      ['old', 'new'],
    );
    expect(
      [
        for (final o in sortPacks([
          overview('a', 1, null, 2),
          overview('b', 2, null, 5),
          overview('c', 3, null, 2),
        ], order: ListOrder.words))
          o.pack.name,
      ],
      ['b', 'c', 'a'],
    );
    expect(
      [
        for (final o in sortPacks([
          overview('a', 1),
          overview('b', 3),
          overview('c', 2),
        ], order: ListOrder.added))
          o.pack.name,
      ],
      ['b', 'c', 'a'],
    );
  });

  test('testVisibleListRows', () {
    final item = packOverviews(twoLists())[0];
    List<String> rows(String query) => [
      for (final o in visibleListRows(item, query)) o.list.id,
    ];
    expect(rows('cd'), ['b']);
    expect(rows('linux'), ['a', 'b']);
    expect(rows(''), ['a', 'b']);
  });

  test('testLoneListPackAndStoredLibrary', () {
    final lib = twoLists();
    final one = Library(packs: lib.packs, lists: lib.lists.sublist(0, 1));
    expect(loneListPack(lib, 'p'), isNull);
    expect(loneListPack(one, 'p')?.id, 'p');
    expect(loneListPack(one, null), isNull);
    final labelled = Library(
      packs: lib.packs,
      lists: [
        for (final item in lib.lists)
          item.copyWith(group: 'g', category: 'c', tags: ['t']),
      ],
    );
    expect(storedLibrary(labelled), lib);
  });

  test('testReconcileOrderAndPackFields', () {
    expect(
      reconcileOrder(
        ['b', 'gone', 'a'],
        [list('a', 'A', 'p'), list('b', 'B', 'p'), list('c', 'C', 'p')],
      ),
      ['b', 'a', 'c'],
    );
    expect(
      packFieldsOf(null),
      const PackInput(name: '', description: '', category: '', tags: []),
    );
    expect(
      packFieldsOf(
        pack('p', 'Linux', category: 'c', tags: ['x'], description: 'd'),
      ),
      const PackInput(
        name: 'Linux',
        description: 'd',
        category: 'c',
        tags: ['x'],
      ),
    );
    expect(
      packFieldsOf(pack('q', 'Go')),
      const PackInput(name: 'Go', description: '', category: '', tags: []),
    );
  });

  test('testPackListChoices', () {
    final lib = sample();
    List<({WordList list, String? inPack})> choices(String query) =>
        packListChoices(lib.lists, lib.packs, query: query);
    List<String> idsOf(String query) => [
      for (final c in choices(query)) c.list.id,
    ];
    expect(idsOf(''), ['a', 'g', 'b']);
    expect(idsOf('  応用 '), ['b']);
    expect(idsOf('LINUX'), ['a', 'b']);
    expect(idsOf('go'), ['g']);
    expect(choices('none'), isEmpty);
    expect([for (final c in choices('')) c.inPack], ['Linux', null, 'Linux']);
    expect([for (final c in choices('応用')) c.inPack], ['Linux']);
  });

  // tests/packPractice.test.cjs と tests/practiceView.test.cjs
  test('testPacksByRecentPracticeAndPackChoices', () {
    final overviews = [
      overview('n1', 0),
      overview('old', 1, 100),
      overview('n2', 2),
      overview('new', 3, 200),
    ];
    expect(
      [for (final o in packsByRecentPractice(overviews)) o.pack.id],
      ['new', 'old', 'n1', 'n2'],
    );
    final item = packOverviews(
      Library(
        packs: [pack('p', 'P')],
        lists: [
          list('x', 'x', 'p'),
          list('a', 'a', 'p', levels: ['1']),
          list('y', 'y', 'p'),
          list('b', 'b', 'p', levels: ['2']),
        ],
      ),
    )[0];
    expect([for (final l in packChoices(item)) l.id], ['a', 'b', 'x', 'y']);
  });

  // WordListOptions の levelName：レベルがあれば「・」でつなぎ、なければリストの名前。
  test('testLevelName', () {
    expect(levelName(list('a', 'Greetings', 'p')), 'Greetings');
    expect(levelName(list('b', 'Words', 'p', levels: ['初級'])), '初級');
    expect(levelName(list('c', 'Words', 'p', levels: ['A1', 'A2'])), 'A1・A2');
    expect(levelName(list('d', 'Words', 'p', levels: [])), 'Words');
  });

  test('testMatchingPacks', () {
    final overviews = packOverviews(sample());
    List<String> found(String? category, String query) => [
      for (final o in matchingPacks(
        overviews,
        category: category,
        query: query,
      ))
        o.pack.id,
    ];
    expect(found(null, ''), ['p', 'q']);
    expect(found('プログラミング', ''), ['p']);
    expect(found(null, 'grep'), ['p']);
    expect(found('英語', 'grep'), isEmpty);
    expect(found('プログラミング', 'go'), isEmpty);
  });

  // tests/listOverview.test.cjs
  test('testMatchesFilter', () {
    final item = WordList(
      id: 'a',
      name: 'a',
      words: words(['a']),
      createdAt: stamp,
      category: ' 語学 ',
      tags: ['Go', 'CLI'],
    );
    expect(matchesFilter(item, const ListFilter()), isTrue);
    expect(matchesFilter(item, const ListFilter(category: '語学')), isTrue);
    expect(matchesFilter(item, const ListFilter(category: '')), isFalse);
    expect(
      matchesFilter(
        WordList(id: 'b', name: 'b', words: words(['a']), createdAt: stamp),
        const ListFilter(category: ''),
      ),
      isTrue,
    );
    expect(matchesFilter(item, const ListFilter(tags: ['go', 'cli'])), isTrue);
    expect(
      matchesFilter(item, const ListFilter(tags: ['go', 'rust'])),
      isFalse,
    );
    expect(const ListFilter().isFiltered, isFalse);
    expect(const ListFilter(tags: ['x']).isFiltered, isTrue);
  });

  test('testOwnListsAndFollowedPacksAreCountedApart', () {
    final lib = followedLibrary();
    expect(ownListCount(lib), 3);
    expect(followedPackCount(lib.packs), 1);
    expect([for (final p in ownPacks(lib.packs)) p.id], ['p', 'q']);
    // 自作のリストでいっぱいのライブラリも、フォローはできる。
    final full = Library(
      packs: [pack('own', 'Own')],
      lists: [for (var i = 0; i < maxLists; i++) list('l$i', 'l$i', 'own')],
    );
    expect(
      followPack(
        full,
        official: [official],
        catalogId: 'cat',
        ids: const NewPackIds(pack: 'f', lists: ['f1', 'f2']),
      ).packs.last.id,
      'f',
    );
    expect(
      thrownKey(
        () => duplicateList(
          full.lists,
          id: 'l0',
          copyId: 'c',
          suffix: (n) => '（$n）',
        ),
      ),
      'listLimit',
    );
  });
}
