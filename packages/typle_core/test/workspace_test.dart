import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

const _words = [Word(display: 'a', input: 'a')];

String _count(String body, String needle) =>
    needle.allMatches(body).length.toString();

void main() {
  test('testWorkspaceFileRoundTrip', () {
    final list = WordList(
      id: '1',
      name: 'A',
      words: _words,
      records: const [
        StoredRecord(
          id: 'r',
          time: 1.5,
          date: '2026-01-01T00:00:00.000Z',
          mistakes: 0,
          accuracy: 100,
          wordCount: 1,
        ),
      ],
      createdAt: '2026-01-01',
    );
    final file = WorkspaceFile(
      accountId: 'flutter:local',
      revision: 3,
      document: WorkspaceDocument(
        lists: [list],
        devices: const [PracticeDevice(id: 'd', name: ' iPad ')],
      ),
    );
    final decoded = decodeWorkspaceFile(
      encodeWorkspaceFile(file),
      accountId: 'flutter:local',
    );
    expect(decoded.lists, [list]);
    expect(decoded.devices, [const PracticeDevice(id: 'd', name: 'iPad')]);
    expect(decoded.revision, 3);
    expect(
      () => decodeWorkspaceFile(encodeWorkspaceFile(file), accountId: 'other'),
      throwsA(isA<TypleError>()),
    );
    expect(
      () => decodeWorkspaceFile('{}', accountId: 'flutter:local'),
      throwsA(isA<TypleError>()),
    );
    // Web 版のリンク共有の項目は落とし、知らない記録の項目で読みが失敗しない。
    const web =
        '{"version":1,"accountId":"flutter:local","revision":0,"devices":[],"lists":[{"id":"x","name":"X","createdAt":"2026-01-01","shared":true,"shareId":"s","words":[{"display":"a","input":"a","annotation":""}],"records":[{"time":5,"date":"2024/09/22 10:05"}]}]}';
    expect(
      decodeWorkspaceFile(
        web,
        accountId: 'flutter:local',
      ).lists[0].records[0].time,
      5,
    );
    final written = jsonDecode(
      encodeWorkspaceFile(decodeWorkspaceFile(web, accountId: 'flutter:local')),
    ) as Map;
    expect((written['lists'] as List)[0].keys, isNot(contains('shared')));
  });

  test('読めない形はどれも savedDataUnreadable', () {
    for (final json in [
      '{',
      '[]',
      '{"version":2,"accountId":"a","revision":0,"lists":[],"devices":[]}',
      '{"version":1,"accountId":"a","revision":-1,"lists":[],"devices":[]}',
      '{"version":1,"accountId":"a","revision":0,"lists":"x","devices":[]}',
      '{"version":1,"accountId":"a","revision":0,"lists":[1],"devices":[]}',
    ]) {
      expect(
        () => decodeWorkspaceFile(json, accountId: 'a'),
        throwsA(const TypleError('savedDataUnreadable')),
        reason: json,
      );
    }
  });

  // Swift の testRecallModeSurvivesLocalAndAccountRoundTrip のうち、ローカルのファイルの方（アカウントの方は範囲外）。
  test('testRecallModeSurvivesLocalRoundTrip', () {
    const records =
        '[{"id":"r1","time":5,"date":"2026-01-01T00:00:00.000Z","wordCount":1,"mode":"recall"},{"id":"r2","time":9,"date":"2026-01-02T00:00:00.000Z","wordCount":1}]';
    const lists =
        '[{"id":"x","name":"X","createdAt":"2026-01-01","words":[{"display":"a","input":"a","annotation":""}],"records":$records}]';
    final local = decodeWorkspaceFile(
      '{"version":1,"accountId":"guest","revision":0,"lists":$lists,"devices":[]}',
      accountId: 'guest',
    );
    expect(local.lists[0].records[0].mode, 'recall');
    final localBody = encodeWorkspaceFile(local);
    expect(_count(localBody, '"mode":"recall"'), '1', reason: localBody);
    expect(_count(localBody, '"mode"'), '1', reason: localBody);
  });

  test('testOfficialAndInitialLists', () {
    final lists = officialLists();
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
    validateLists(lists);
    // 手書きで練習してよい公式リストは印を持つ（typle-r v2.40.0）。
    expect(
      lists.firstWhere((l) => l.id == 'chinese-hsk5-words-1').writing,
      const WritingMark(language: WritingLanguage.zhHans),
    );
    // この端末はスターターパックで始まる。workspace に余裕で入る。全部のリストは入らない。
    final initial = initialLists();
    final packs = officialPacks();
    expect({
      for (final list in initial)
        packs.firstWhere((p) => p.lists.any((l) => l.id == list.id)).catalogId,
    }, starterCatalogIds.toSet());
    encodeWorkspaceFile(
      WorkspaceFile(
        accountId: 'flutter:local',
        revision: 1,
        document: WorkspaceDocument(lists: initial, devices: const []),
      ),
    );
    expect(
      () => encodeWorkspaceFile(
        WorkspaceFile(
          accountId: 'flutter:local',
          revision: 1,
          document: WorkspaceDocument(lists: lists, devices: const []),
        ),
      ),
      throwsA(const TypleError('guestQuotaExceeded')),
    );
  });

  // Swift は 1 MiB の上限を書き出し（encodeWorkspaceFile）で見て、読み（decodeWorkspaceFile）では見ない。
  test('壊れた JSON は読めず、1 MiB を超える workspace は書き出しで断る', () {
    expect(
      () => decodeWorkspaceFile('{', accountId: 'flutter:local'),
      throwsA(anything),
    );
    final hugeList = WordList(
      id: 'huge',
      name: 'Huge',
      words: List.filled(1000, Word(display: 'a' * 1000, input: 'b' * 1000)),
      createdAt: '2026-01-01',
    );
    final file = WorkspaceFile(
      accountId: 'flutter:local',
      revision: 1,
      document: WorkspaceDocument(lists: [hugeList], devices: const []),
    );
    validateLists([hugeList]);
    expect(
      utf8.encode(jsonEncode(hugeList.toJson())).length,
      greaterThan(maxWorkspaceBytes),
    );
    expect(
      () => encodeWorkspaceFile(file),
      throwsA(const TypleError('guestQuotaExceeded')),
    );
  });

  test('書き出しは壊れたリストと端末を断る', () {
    final bad = WorkspaceFile(
      accountId: 'a',
      revision: 0,
      document: WorkspaceDocument(
        lists: [WordList(id: 'x', name: ' ', words: _words, createdAt: 'x')],
        devices: const [],
      ),
    );
    expect(
      () => encodeWorkspaceFile(bad),
      throwsA(const TypleError('listNameRequired')),
    );
    final badDevice = WorkspaceFile(
      accountId: 'a',
      revision: 0,
      document: const WorkspaceDocument(
        lists: [],
        devices: [PracticeDevice(id: 'x', name: ' ')],
      ),
    );
    expect(() => encodeWorkspaceFile(badDevice), throwsA(isA<TypleError>()));
  });

  group('v0.68 の保存の形', () {
    String file({String lists = '[]', String extra = ''}) =>
        '{"version":1,"accountId":"g","revision":1,"devices":[],"lists":$lists$extra}';
    String listWith({String record = '', String list = ''}) =>
        '[{"id":"a","name":"A","createdAt":"2026-09-06","words":[{"display":"a","input":"a","annotation":""}],"records":[{"time":1,"date":"2026-09-06T00:00:00Z"$record}]$list}]';
    WorkspaceFile decode(String json) =>
        decodeWorkspaceFile(json, accountId: 'g');
    String? errorKey(void Function() body) {
      try {
        body();
        return null;
      } on TypleError catch (e) {
        return e.key;
      }
    }

    test('testPacksInterestsMissedAndWeakReviewRoundTrip', () {
      const packs =
          '[{"id":"p","name":"X","category":"語学","tags":["a"],"createdAt":"2026-01-01","origin":{"catalogId":"c","version":2},"extra":[1,{"k":null}]}]';
      const interests = '["language/english","programming/go"]';
      final json = file(
        lists: listWith(
          record: ',"missed":[{"word":"one","count":2}],"mode":"recall"',
          list: ',"weakReview":{"date":"2026-09-07T00:00:00.000Z","missed":[{"word":"one","count":1}]}',
        ),
        extra: ',"packs":$packs,"interests":$interests',
      );
      final decoded = decode(json);
      expect(decoded.lists[0].records[0].missed, const [
        MissedWord(word: 'one', count: 2),
      ]);
      expect(
        decoded.lists[0].weakReview,
        const WeakReview(
          date: '2026-09-07T00:00:00.000Z',
          missed: [MissedWord(word: 'one', count: 1)],
        ),
      );
      final written =
          jsonDecode(encodeWorkspaceFile(decoded)) as Map<String, Object?>;
      final read = jsonDecode(json) as Map<String, Object?>;
      expect(written['packs'], read['packs']);
      expect(written['interests'], read['interests']);
      expect(written['lists'], read['lists']);
      expect(decode(encodeWorkspaceFile(decoded)), decoded);
      // ないときは書かない。
      final plain = jsonDecode(
        encodeWorkspaceFile(decode(file())),
      ) as Map<String, Object?>;
      expect(plain.containsKey('packs'), isFalse);
      expect(plain.containsKey('interests'), isFalse);
      final list = WordList(
        id: 'x',
        name: 'X',
        words: const [Word(display: 'a', input: 'a')],
        createdAt: '2026-01-01',
        records: const [StoredRecord(time: 1, date: '2026-01-01')],
      );
      expect(jsonEncode(list.toJson()), isNot(contains('weakReview')));
      expect(jsonEncode(list.records[0].toJson()), isNot(contains('missed')));
    });

    test('testPacksAndInterestsOfAnotherShapeAreUnreadable', () {
      for (final extra in [
        ',"packs":{}',
        ',"packs":[1]',
        ',"interests":"x"',
        ',"interests":[1]',
      ]) {
        expect(
          errorKey(() => decode(file(extra: extra))),
          'savedDataUnreadable',
          reason: extra,
        );
      }
      expect(decode(file(extra: ',"packs":[],"interests":[]')).packs, isEmpty);
      // null は「なし」（Swift と同じ）で、書き出さない。
      final none = decode(file(extra: ',"packs":null,"interests":null'));
      expect(none.packs, isNull);
      expect(none.interests, isNull);
      final written = jsonDecode(encodeWorkspaceFile(none)) as Map;
      expect(written.containsKey('packs'), isFalse);
      expect(written.containsKey('interests'), isFalse);
    });

    test('testSavedRecordsWithMissedWordsOfAnotherShapeAreRefused', () {
      String with_(String missed) =>
          file(lists: listWith(record: ',"missed":$missed'));
      for (final missed in [
        '[{"word":"a"}]',
        '[{"word":"a","count":1.5}]',
        '[{"word":"a","count":1,"typed":"x"}]',
      ]) {
        expect(
          errorKey(() => decode(with_(missed))),
          'savedDataUnreadable',
          reason: missed,
        );
      }
      for (final missed in [
        '[{"word":"","count":1}]',
        '[{"word":"a","count":0}]',
      ]) {
        expect(
          errorKey(() => decode(with_(missed))),
          'savedDataCorrupted',
          reason: missed,
        );
      }
      // null は「なし」。
      expect(decode(with_('null')).lists[0].records[0].missed, isNull);
    });

    test('testAWeakReviewOfAnotherShapeIsDropped', () {
      String with_(String review) =>
          file(lists: listWith(list: ',"weakReview":$review'));
      for (final wrong in [
        '{"date":"x"}',
        '{"date":"2026-09-07T00:00:00.000Z","missed":[{"word":"","count":1}]}',
        '{"date":"2026-09-07T00:00:00.000Z","other":1}',
        '[]',
        'null',
      ]) {
        expect(decode(with_(wrong)).lists[0].weakReview, isNull, reason: wrong);
      }
    });

    final records = Directory('test/fixtures/records');
    test('testRecordFixtures', () {
      for (final name in [
        'mode-recall',
        'mode-invalid',
        'missed',
        'missed-invalid-count',
        'missed-invalid-word',
        'missed-unknown-key',
        'missed-too-many',
      ]) {
        final fixture = jsonDecode(
          File('${records.path}/$name.json').readAsStringSync(),
        ) as Map<String, Object?>;
        final expected = fixture['expected'] as Map<String, Object?>;
        List<WordList>? saved;
        try {
          final lists = [
            for (final l in fixture['lists'] as List)
              WordList.fromJson((l as Map).cast<String, Object?>()),
          ];
          final record = StoredRecord.fromJson(
            (fixture['input'] as Map).cast<String, Object?>(),
          );
          saved = addRecord(
            lists,
            listId: fixture['listId'] as String,
            record: record,
          );
          validateLists(saved);
        } on FormatException {
          saved = null;
        } on TypleError {
          saved = null;
        }
        if (expected.containsKey('error')) {
          expect(saved, isNull, reason: name);
          continue;
        }
        expect(
          saved![0].records.last.toJson(),
          expected['record'],
          reason: name,
        );
      }
    });
  });
}
