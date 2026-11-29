import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

import 'support/packs.dart';

/// typle-ipad の WorkspaceMigrationTests.swift と LibraryChangeTests：Web 版のブラウザ保存の形の workspace ファイルと、
/// パック以前に保存したファイルの移し。
void main() {
  final now = parseDate('2026-11-29T00:00:00Z')!;

  WorkspaceFile migrated() {
    var count = 0;
    return decodeWorkspaceFile(
      fixtureText('migration', 'before-packs.json'),
      accountId: 'ipad:local',
      now: now,
      newId: () => 'f${++count}',
    );
  }

  OfficialPack entryOf(String catalogId) =>
      officialPacks().firstWhere((p) => p.catalogId == catalogId);

  group('WorkspaceMigrationTests', () {
    test('testOfficialListsBecomeFollowedPacksAndTheOthersPacksOfTheirOwn', () {
      final file = migrated();
      expect(file.revision, 12);
      expect(file.devices, [
        const PracticeDevice(id: 'd1', name: 'Magic Keyboard', layout: 'JIS'),
      ]);
      expect(file.interests, defaultInterests);
      // 公式パックごとに、編集していない最初のリストの場所に 1 つ。この端末のリストごとに 1 つ（単語を変えた
      // 公式リストの写しも）。
      expect(file.packs.map((p) => p.id), [
        'pack-english-intermediate-words',
        'pack-mine',
        'f1',
        'pack-same-name',
        'f2',
      ]);
      // Swift の String の == は正準等価：カタログの名前は濁点を分けて書いている。
      expect(file.packs.map((p) => composedText(p.name)), [
        '英語（中級単語）',
        '自分の単語',
        'macOSターミナル（zsh）コマンド',
        '英語：基礎・中級',
        '英語：基礎・中級（2）',
      ]);
      expect(file.packs.map((p) => p.isFollowed), [
        false,
        false,
        true,
        false,
        true,
      ]);
      expect(
        file.packs[4].origin,
        const PackOrigin(catalogId: 'pack-english-basic-words', version: 1),
      );
      expect(file.packs[4].createdAt, '2026-11-29T00:00:00.000Z');
      // フォローしているパックのラベルはカタログのもの。自分のリストのラベルはパックへ移る。
      expect(file.packs[4].category, '語学');
      expect(file.packs[0].category, '語学');
      expect(file.packs[0].tags, ['英語']);
      expect(file.packs[1].category, '語学');
      expect(file.packs[1].tags, ['英語', 'TOEIC']);
      expect(file.packs[3].category, isNull);
      // パックをフォローすると、公式の順で全部のリストが来る。端末にあったリストは記録を残す。
      final english = entryOf('pack-english-basic-words');
      expect(file.lists.map((l) => l.id), [
        'english-intermediate-words',
        'mine',
        'f1:8f3cf116-1f9f-4579-a071-e600094b104d',
        'same-name',
        for (final l in english.lists) 'f2:${l.id}',
      ]);
      expect(file.lists.map((l) => l.packId), [
        'pack-english-intermediate-words',
        'pack-mine',
        'f1',
        'pack-same-name',
        for (var i = 0; i < 4; i++) 'f2',
      ]);
      expect(file.lists.map((l) => [for (final r in l.records) r.id ?? '']), [
        ['r1', 'r2'],
        ['r3'],
        ['r4'],
        <String>[],
        ['r5'],
        <String>[],
        <String>[],
        <String>[],
      ]);
      expect(file.lists[5].createdAt, english.lists[1].createdAt);
      // 単語・名前・レベルはカタログのもの。
      expect(file.lists[4].words, english.lists[0].words);
      expect(
        file.lists.skip(4).map((l) => l.origin?.listId),
        english.lists.map((l) => l.id),
      );
      expect(file.lists[2].words.length, 90);
      // 編集した写しは単語・レベル・記録・苦手な単語の練習を残し、カタログに結ばれない。
      expect(file.lists[0].words, const [
        Word(display: 'edited', input: 'edited', annotation: ''),
      ]);
      expect(file.lists[0].levels, ['中級単語']);
      expect(file.lists[0].origin, isNull);
      expect(
        file.lists[0].weakReview,
        const WeakReview(
          date: '2026-11-04T10:00:00.000Z',
          missed: [MissedWord(word: 'experience', count: 1)],
        ),
      );
      expect(file.lists[0].records[0].missed, const [
        MissedWord(word: 'experience', count: 2),
      ]);
      expect(file.lists[0].records[1].mode, 'recall');
      expect(file.lists[0].createdAt, '2026-10-23T04:08:05.342Z');
      // 端末のリストはそのまま。ラベルは今はパックが持つ。
      expect(file.lists[1].words, const [
        Word(display: 'apple', input: 'apple', annotation: 'りんご'),
      ]);
      expect(
        file.lists[1].writing,
        const WritingMark(language: WritingLanguage.en),
      );
      expect(file.lists[1].origin, isNull);
      expect(
        file.lists.every(
          (l) => l.category == null && l.tags == null && l.group == null,
        ),
        isTrue,
      );
      expect(() => validateLibrary(file.document.library), returnsNormally);
    });

    test('testAnEditedCopyOfAnOfficialListStaysOwnWhileItsUneditedSiblingsAreFollowed', () {
      final english = entryOf('pack-english-basic-words');
      final basic = english.lists[0], intermediate = english.lists[1];
      final record = StoredRecord(
        id: 'r',
        time: 3,
        date: '2026-11-07T00:00:00.000Z',
        wordCount: basic.words.length,
      );
      var renamed = WordList(
        id: basic.id,
        name: 'My basics',
        words: basic.words,
        records: [record],
        createdAt: stamp,
      );
      final reworded = WordList(
        id: intermediate.id,
        name: intermediate.name,
        words: [
          intermediate.words[0].copyWith(
            annotation: '${intermediate.words[0].annotation}!',
          ),
          ...intermediate.words.skip(1),
        ],
        records: [record],
        createdAt: stamp,
      );
      var count = 0;
      String newId() => 'p${++count}';
      // 編集した写しだけ：何もフォローしない。
      final edited = migrateLists([renamed, reworded], now: now, newId: newId);
      expect(edited.packs.map((p) => p.isFollowed), [false, false]);
      expect(edited.lists.map((l) => l.id), [basic.id, intermediate.id]);
      expect(edited.lists.map((l) => l.words), [basic.words, reworded.words]);
      expect(edited.lists.map((l) => l.records.length), [1, 1]);
      // 編集していない兄弟はフォローし、編集した写しは記録とともにその横に残る。
      renamed = renamed.copyWith(name: basic.name);
      final mixed = migrateLists([reworded, renamed], now: now, newId: newId);
      expect(mixed.packs.map((p) => p.isFollowed), [false, true]);
      expect(mixed.lists.first.id, intermediate.id);
      expect(mixed.lists.first.words, reworded.words);
      expect(mixed.lists.first.records.map((r) => r.id), ['r']);
      expect(
        mixed.lists.skip(1).map((l) => l.origin?.listId),
        english.lists.map((l) => l.id),
      );
      expect(
        mixed.lists
            .firstWhere((l) => l.origin?.listId == basic.id)
            .records
            .map((r) => r.id),
        ['r'],
      );
      expect(() => validateLibrary(mixed), returnsNormally);
      // input_type だけでも編集。
      final typed = WordList(
        id: basic.id,
        name: basic.name,
        words: [
          basic.words[0].copyWith(
            inputType: basic.words[0].inputType == 'command'
                ? 'word'
                : 'command',
          ),
          ...basic.words.skip(1),
        ],
        createdAt: stamp,
      );
      expect(
        migrateLists(
          [typed],
          now: now,
          newId: newId,
        ).packs.map((p) => p.isFollowed),
        [false],
      );
    });

    test('testTheConvertedFileIsSavedInTheNewShapeAndReadsBackTheSame', () {
      final file = migrated();
      final data = encodeWorkspaceFile(file);
      final json = jsonDecode(data) as Map<String, Object?>;
      expect(json.keys.toSet(), {
        'version',
        'accountId',
        'revision',
        'lists',
        'packs',
        'devices',
        'interests',
      });
      expect(json['version'], 1);
      final lists = (json['lists'] as List).cast<Map<String, Object?>>();
      // フォローしているパックのリストは単語なしで保存する。
      expect(lists.map((l) => (l['words'] as List).length), [
        1,
        1,
        0,
        1,
        0,
        0,
        0,
        0,
      ]);
      expect(
        lists.any(
          (l) =>
              l['category'] != null || l['tags'] != null || l['group'] != null,
        ),
        isFalse,
      );
      final packs = (json['packs'] as List).cast<Map<String, Object?>>();
      expect((packs[2]['origin'] as Map)['followed'], true);
      expect(decodeWorkspaceFile(data, accountId: 'ipad:local'), file);
    });

    test('testAFileWithPacksIsNotConvertedAgain', () {
      final file = migrated();
      final edited = WorkspaceFile(
        accountId: file.accountId,
        revision: file.revision,
        document: file.document.copyWith(
          library: saveViewList(
            file.document.library,
            WordList(
              id: 'new',
              name: 'New',
              words: words(['x']),
              createdAt: stamp,
            ),
            editing: false,
          ),
        ),
      );
      final again = decodeWorkspaceFile(
        encodeWorkspaceFile(edited),
        accountId: 'ipad:local',
        newId: () => fail('no new pack'),
      );
      expect(again.packs.map((p) => p.id), [
        ...file.packs.map((p) => p.id),
        'pack-new',
      ]);
    });

    test('testAFileWithoutListsOrInterestsReadsAsEmptyWithEveryInterest', () {
      final file = decodeWorkspaceFile(
        '{"version":1,"accountId":"g","revision":3,"lists":[],"devices":[]}',
        accountId: 'g',
      );
      expect(file.document.library, Library.empty);
      expect(file.interests, defaultInterests);
      final saved = decodeWorkspaceFile(
        '{"version":1,"accountId":"g","revision":3,"lists":[],"packs":[],"devices":[],"interests":["language"]}',
        accountId: 'g',
      );
      expect(saved.interests, ['language']);
      expect(
        thrownKey(
          () => decodeWorkspaceFile(
            '{"version":1,"accountId":"g","revision":3,"lists":[],"packs":[],"devices":[],"interests":["a","a"]}',
            accountId: 'g',
          ),
        ),
        'savedDataCorrupted',
      );
    });

    test('testMigrateListsOfTheSameOfficialPackMakeOnePack', () {
      final official = <String, OfficialPackList>{};
      for (final item in officialPacks().expand((p) => p.lists)) {
        official.putIfAbsent(item.id, () => item);
      }
      final lists = [
        for (final id in ['chinese-hsk5-words-2', 'chinese-hsk5-words-1'])
          WordList(
            id: id,
            name: official[id]!.name,
            words: official[id]!.words,
            createdAt: stamp,
          ),
      ];
      var count = 0;
      final library = migrateLists(lists, now: now, newId: () => 'p${++count}');
      expect(library.packs.map((p) => p.id), ['p1']);
      // リストは公式の順で、もとの id を持つ。
      expect(library.lists.map((l) => l.id), [
        'p1:chinese-hsk5-words-1',
        'p1:chinese-hsk5-words-2',
      ]);
    });

    test('testAFollowedListIsNotEditedDeletedOrCopiedButItsRecordsChange', () {
      final library = migrated().document.library;
      final followed = viewLists(library)[4];
      final edited = followed.copyWith(name: 'Mine now');
      expect(
        thrownKey(() => saveViewList(library, edited, editing: true)),
        'packFollowed',
      );
      expect(
        thrownKey(() => deleteListInLibrary(library, id: followed.id)),
        'packFollowed',
      );
      expect(
        thrownKey(
          () => duplicateListInLibrary(
            library,
            id: followed.id,
            copyId: 'c',
            suffix: (_) => '（コピー）',
          ),
        ),
        'packFollowed',
      );
      const record = StoredRecord(
        id: 'new',
        time: 3,
        date: '2026-11-07T00:00:00.000Z',
        wordCount: 40,
      );
      expect(
        addRecordInLibrary(
          library,
          listId: followed.id,
          record: record,
        ).lists[4].records.map((r) => r.id),
        ['r5', 'new'],
      );
    });
  });

  group('LibraryChangeTests', () {
    final base = Library(
      packs: [
        pack('p', 'Linux', category: 'プログラミング', tags: ['Linux']),
        pack('q', 'Solo'),
      ],
      lists: [list('a', 'a', 'p'), list('b', 'b', 'p'), list('s', 'Solo', 'q')],
    );

    test('testANewListGetsAPackOfItsOwnWithItsLabels', () {
      final next = saveViewList(
        base,
        WordList(
          id: 'n',
          name: ' a ',
          words: words(['x']),
          createdAt: stamp,
          category: '語学',
          tags: ['英語'],
        ),
        editing: false,
      );
      expect(
        next.packs.last,
        const WordPack(
          id: 'pack-n',
          name: 'a',
          createdAt: stamp,
          category: '語学',
          tags: ['英語'],
        ),
      );
      expect(next.lists.last.packId, 'pack-n');
      expect(next.lists.last.category, isNull);
      expect(viewLists(next).last.tags, ['英語']);
    });

    test('testAnEditedListStaysInItsPackAndALonePackFollowsItsName', () {
      final solo = viewLists(base)[2].copyWith(name: 'Renamed');
      var next = saveViewList(base, solo, editing: true);
      expect(next.packs[1].name, 'Renamed');
      var edited = viewLists(base)[0].copyWith(name: 'b');
      expect(
        thrownKey(() => saveViewList(base, edited, editing: true)),
        'listNameDuplicate',
      );
      edited = edited.copyWith(name: 'a2', words: words(['cat']));
      next = saveViewList(base, edited, editing: true);
      expect(next.packs[0], base.packs[0]);
      expect(next.lists[0].words, words(['cat']));
      expect(next.lists.map((l) => l.packId), ['p', 'p', 'q']);
      expect(
        thrownKey(
          () => saveViewList(base, list('gone', 'x', null), editing: true),
        ),
        'listDeleted',
      );
    });

    test('testDeletingTheLastListOfAPackDeletesThePack', () {
      final next = deleteListInLibrary(base, id: 's');
      expect(next.packs.map((p) => p.id), ['p']);
      expect(deleteListInLibrary(base, id: 'a').lists.map((l) => l.id), [
        'b',
        's',
      ]);
    });

    test('testACopyJoinsItsPack', () {
      final result = duplicateListInLibrary(
        base,
        id: 'a',
        copyId: 'c',
        suffix: (_) => '（コピー）',
      );
      expect(result.copy.name, 'a（コピー）');
      expect(result.copy.packId, 'p');
      expect(result.copy.category, 'プログラミング');
      expect(result.library.lists.map((l) => l.id), ['a', 'b', 's', 'c']);
    });

    test('testAListLimitCountsOwnListsOnly', () {
      var full = Library(
        packs: [pack('own', 'Own')],
        lists: [for (var i = 0; i < maxLists; i++) list('l$i', 'l$i', 'own')],
      );
      expect(
        thrownKey(
          () => saveViewList(full, list('n', 'n', null), editing: false),
        ),
        'listLimit',
      );
      full = followPack(Library.empty, catalogId: starterCatalogIds[0]);
      expect(
        () => saveViewList(full, list('n', 'n', null), editing: false),
        returnsNormally,
      );
    });
  });

  // TypleCoreTests.swift の v0.68 の変更のうち、保存の形にかかわるもの。
  group('TypleCoreTests (v0.68)', () {
    test('testCategoryAndTags', () {
      const saved =
          '{"version":1,"accountId":"g","revision":1,"devices":[],"packs":[{"id":"p","name":"X","category":"プログラミング","tags":["Go","CLI"],"createdAt":"2026-01-01"}],"lists":[{"id":"x","name":"X","packId":"p","createdAt":"2026-01-01","words":[{"display":"a","input":"a","annotation":""}],"records":[]}]}';
      final decoded = decodeWorkspaceFile(saved, accountId: 'g');
      expect(decoded.lists[0].category, isNull);
      final view = viewLists(decoded.document.library);
      expect(view[0].category, 'プログラミング');
      expect(view[0].tags, ['Go', 'CLI']);
      final body = encodeWorkspaceFile(decoded);
      expect(body.contains('"tags":["Go","CLI"]'), isTrue, reason: body);
      expect('category'.allMatches(body).length, 1, reason: body);
      final edited = view[0].copyWith(
        category: ' 語学 ',
        tags: [' Go', 'go', ''],
      );
      final library = saveViewList(
        decoded.document.library,
        edited,
        editing: true,
      );
      expect(library.packs[0].category, '語学');
      expect(library.packs[0].tags, ['Go']);
      final copy = duplicateListInLibrary(
        library,
        id: 'x',
        copyId: 'z',
        suffix: (_) => '（コピー）',
      ).copy;
      expect(copy.tags, ['Go']);
      expect(matchesQuery(viewLists(library)[0], '語学'), isTrue);
      // どの公式パックもラベルを持つ（typle-r v0.101.1 から）。
      expect(
        officialPacks()
            .where(
              (p) =>
                  p.pack.category != null &&
                  (p.pack.tags ?? const []).isNotEmpty,
            )
            .length,
        80,
      );
      expect(
        () => validateLists([
          WordList(
            id: 'a',
            name: 'A',
            words: words(['a']),
            createdAt: 'x',
            tags: ['t' * 51],
          ),
        ]),
        throwsA(isA<TypleError>()),
      );
    });

    test('testGroupAndLevels', () {
      const saved =
          '{"version":1,"accountId":"g","revision":1,"devices":[],"packs":[{"id":"p","name":"Linuxコマンド","createdAt":"2026-01-01"}],"lists":[{"id":"x","name":"X","packId":"p","levels":["基本","初級"],"createdAt":"2026-01-01","words":[{"display":"a","input":"a","annotation":""}],"records":[]}]}';
      final decoded = decodeWorkspaceFile(saved, accountId: 'g');
      // 古いアプリが保存した複数のレベルは 1 つになる。
      expect(decoded.lists[0].levels, ['基本・初級']);
      expect(viewLists(decoded.document.library)[0].group, 'Linuxコマンド');
      final body = encodeWorkspaceFile(decoded);
      expect(body.contains('"levels":["基本・初級"]'), isTrue, reason: body);
      expect(
        duplicateListInLibrary(
          decoded.document.library,
          id: 'x',
          copyId: 'z',
          suffix: (_) => '（コピー）',
        ).copy.levels,
        isNull,
      );
      final lists = officialPacks().expand((p) => p.lists);
      expect(lists.where((l) => l.levels != null).length, 302);
    });

    test('testOfficialAndStartingLibrary', () {
      final lists = officialPacks().expand((p) => p.lists).toList();
      // 公式のリストは typle-r の commands/manifest.json の順。
      expect(lists.map((l) => l.id).take(2), [
        '8f3cf116-1f9f-4579-a071-e600094b104d',
        'ef974a4b-3c7a-4eeb-9979-6721a0a1c81a',
      ]);
      expect(lists.length, 320);
      expect(
        [lists[9].id, lists[10].id, lists.last.id],
        ['arch-linux', 'arch-linux-beginner', 'japanese-sentences-advanced'],
      );
      // 手書きで練習してよい公式リストは印を持つ（typle-r v2.40.0）。
      expect(
        lists.firstWhere((l) => l.id == 'chinese-hsk5-words-1').writing,
        const WritingMark(language: WritingLanguage.zhHans),
      );
      // 端末はスターターパックをフォローして始まる。
      final start = startingLibrary();
      expect(start.packs.map((p) => p.origin?.catalogId), starterCatalogIds);
      expect(start.packs.every((p) => p.isFollowed), isTrue);
      expect(
        start.lists.every((l) => l.origin != null && l.words.isNotEmpty),
        isTrue,
      );
      expect(start.lists.length, starterPacks().expand((p) => p.lists).length);
      expect(() => validateLibrary(start), returnsNormally);
      // 公式パックを全部フォローしても workspace に入る：単語は保存しない。
      var all = Library.empty;
      for (final entry in officialPacks()) {
        all = followPack(all, catalogId: entry.catalogId);
      }
      expect(all.lists.length, 320);
      expect(
        () => encodeWorkspaceFile(
          WorkspaceFile(
            accountId: 'ipad:local',
            revision: 1,
            document: WorkspaceDocument(library: all),
          ),
        ),
        returnsNormally,
      );
    });
  });

  group('関心の読み込み', () {
    test('既定の関心は typle-r の DEFAULT_INTERESTS と同じ', () {
      expect(
        defaultInterests,
        jsonDecode(fixtureText('', 'default-interests.json')),
      );
    });

    test('関心は 50 個・50 文字まで、重なりと空を拒む', () {
      String file(String interests) =>
          '{"version":1,"accountId":"g","revision":1,"lists":[],"packs":[],"devices":[],"interests":$interests}';
      final fifty = jsonEncode([for (var i = 0; i < 50; i++) 'i$i']);
      final fiftyOne = jsonEncode([for (var i = 0; i < 51; i++) 'i$i']);
      expect(
        decodeWorkspaceFile(file(fifty), accountId: 'g').interests.length,
        50,
      );
      expect(
        decodeWorkspaceFile(file('["${'a' * 50}"]'), accountId: 'g').interests,
        ['a' * 50],
      );
      for (final bad in [fiftyOne, '["${'a' * 51}"]', '[""]', '["a","a"]']) {
        expect(
          thrownKey(() => decodeWorkspaceFile(file(bad), accountId: 'g')),
          'savedDataCorrupted',
          reason: bad,
        );
      }
    });
  });

  // Review Focus 1：今までの Flutter 版（v0.67 の形、packs なし）が書いたファイルを開く。
  // fixtures/flutter/workspace-v0.67.json は、このタスクの前の encodeWorkspaceFile で書いた。
  group('Flutter v0.67 のファイルの移し', () {
    WorkspaceFile read() {
      var count = 0;
      return decodeWorkspaceFile(
        fixtureText('flutter', 'workspace-v0.67.json'),
        accountId: 'flutter:local',
        now: now,
        newId: () => 'f${++count}',
      );
    }

    final before =
        jsonDecode(fixtureText('flutter', 'workspace-v0.67.json')) as Map;
    final beforeLists = [
      for (final l in before['lists'] as List)
        WordList.fromJson((l as Map).cast<String, Object?>()),
    ];

    test('公式と同じリストはフォローになり、記録と createdAt を残す', () {
      final file = read();
      expect(before.containsKey('packs'), isFalse);
      expect(file.revision, 7);
      expect(file.devices, [
        const PracticeDevice(id: 'd1', name: 'Pixel Keyboard', layout: 'US'),
      ]);
      final english = entryOf('pack-english-basic-words');
      final linux = entryOf('pack-0b27f311-38aa-40aa-9c29-ea17e374e1fe');
      expect(file.packs.map((p) => (p.id, p.isFollowed)), [
        ('f1', true),
        ('pack-english-basic-syntax', false),
        ('f2', true),
        ('pack-mine', false),
      ]);
      final basic = file.lists.firstWhere(
        (l) => l.id == 'f1:english-basic-words',
      );
      expect(basic.origin, const ListOrigin(listId: 'english-basic-words'));
      expect(basic.records, beforeLists[0].records);
      expect(basic.createdAt, beforeLists[0].createdAt);
      expect(basic.words, english.lists[0].words);
      // パックの公式のリストが全部来る。
      expect(
        file.lists.where((l) => l.packId == 'f1').map((l) => l.origin?.listId),
        english.lists.map((l) => l.id),
      );
      expect(
        file.lists.where((l) => l.packId == 'f2').map((l) => l.origin?.listId),
        linux.lists.map((l) => l.id),
      );
      expect(() => validateLibrary(file.document.library), returnsNormally);
    });

    test('編集した写しと自作は、記録ごと 1 リスト 1 パックになる', () {
      final file = read();
      final edited = file.lists.firstWhere(
        (l) => l.id == 'english-basic-syntax',
      );
      expect(edited.packId, 'pack-english-basic-syntax');
      expect(edited.origin, isNull);
      expect(edited.words, beforeLists[1].words);
      expect(edited.records, beforeLists[1].records);
      expect(edited.weakReview, beforeLists[1].weakReview);
      expect(edited.createdAt, beforeLists[1].createdAt);
      expect(edited.levels, ['基礎構文']);
      final syntax = file.packs.firstWhere((p) => p.id == edited.packId);
      expect(syntax.category, '語学');
      expect(syntax.tags, ['英語']);

      final mine = file.lists.firstWhere((l) => l.id == 'mine');
      final own = file.packs.firstWhere((p) => p.id == mine.packId);
      expect(own.name, '自分の単語');
      expect(own.category, '語学');
      expect(own.tags, ['英語', 'TOEIC']);
      expect(own.createdAt, beforeLists[3].createdAt);
      expect(mine.words, beforeLists[3].words);
      expect(mine.records, beforeLists[3].records);
      expect(mine.writing, beforeLists[3].writing);
      // 古いアプリの 2 つのレベルは 1 つになり、group はパックのものになる。
      expect(mine.levels, ['基本・初級']);
      expect(mine.group, isNull);
      // 記録は 1 つも失わない。
      expect(
        file.lists.expand((l) => l.records).map((r) => r.id).toSet(),
        beforeLists.expand((l) => l.records).map((r) => r.id).toSet(),
      );
    });

    test('保存して読み直すと同じになり、もう移さない', () {
      final file = read();
      final text = encodeWorkspaceFile(file);
      final again = decodeWorkspaceFile(
        text,
        accountId: 'flutter:local',
        newId: () => fail('no new pack'),
      );
      expect(again, file);
      expect(encodeWorkspaceFile(again), text);
      final json = jsonDecode(text) as Map;
      // フォローしているリストは単語なしで書く。
      expect(
        (json['lists'] as List)
            .where((l) => (l as Map)['origin'] != null)
            .every((l) => ((l as Map)['words'] as List).isEmpty),
        isTrue,
      );
    });
  });

  // Review Focus 5：保存の上限はフォローしているリストの単語を数えない。
  test('公式パックを 200 フォローしたライブラリは 1 MiB を超えない', () {
    final entries = officialPacks();
    var library = Library.empty;
    var count = 0;
    for (var i = 0; i < maxFollowedPacks; i++) {
      library = followPack(
        library,
        catalogId: entries[i % entries.length].catalogId,
        newId: () => 'p${++count}',
      );
    }
    expect(followedPackCount(library.packs), 200);
    final file = WorkspaceFile(
      accountId: 'flutter:local',
      revision: 1,
      document: WorkspaceDocument(library: library),
    );
    // 単語ごとなら上限を超える大きさ。
    final full = jsonEncode({
      'lists': [for (final l in library.lists) l.toJson()],
      'packs': [for (final p in library.packs) p.toJson()],
    });
    expect(utf8.encode(full).length, greaterThan(maxWorkspaceBytes));
    final text = encodeWorkspaceFile(file);
    expect(utf8.encode(text).length, lessThan(maxWorkspaceBytes));
    expect(decodeWorkspaceFile(text, accountId: 'flutter:local'), file);
    // 201 番目は followLimit。
    expect(
      thrownKey(() => followPack(library, catalogId: entries[0].catalogId)),
      'followLimit',
    );
    // 自作のリストの単語は数える。
    final huge = WordList(
      id: 'huge',
      name: 'Huge',
      words: List.filled(1000, Word(display: 'a' * 1000, input: 'b' * 1000)),
      createdAt: stamp,
    );
    expect(
      thrownKey(
        () => encodeWorkspaceFile(
          WorkspaceFile(
            accountId: 'flutter:local',
            revision: 1,
            document: WorkspaceDocument.fromLists([huge]),
          ),
        ),
      ),
      'guestQuotaExceeded',
    );
  });

  test('WorkspaceDocument.lists は画面の形（viewLists）', () {
    final document = WorkspaceDocument.fromLists([
      WordList(
        id: 'a',
        name: 'A',
        words: words(['a']),
        createdAt: stamp,
        category: '語学',
        tags: ['英語'],
      ),
    ]);
    expect(document.library.lists[0].category, isNull);
    expect(document.lists[0].category, '語学');
    expect(document.lists[0].packId, 'pack-a');
    expect(
      const ListEquality<WordList>().equals(
        document.lists,
        viewLists(document.library),
      ),
      isTrue,
    );
  });
}
