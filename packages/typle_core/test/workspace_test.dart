import 'dart:convert';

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
}
