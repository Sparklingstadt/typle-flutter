import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:typle/storage/file_workspace_repository.dart';
import 'package:typle/storage/memory_workspace_repository.dart';
import 'package:typle/storage/workspace_repository.dart';
import 'package:typle_core/typle_core.dart';

Matcher throwsTyple(String key) =>
    throwsA(isA<TypleError>().having((e) => e.key, 'key', key));

WorkspaceDocument withoutDevices(WorkspaceDocument d) =>
    WorkspaceDocument(lists: d.lists, devices: const []);

void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('typle_repo');
    file = File('${dir.path}/workspace.json');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('ファイルがなければ始まりのリストで revision 0、ファイルは作らない', () async {
    final repo = FileWorkspaceRepository(dir);
    expect(repo.revision, isNull);
    final doc = await repo.load();
    expect(doc.lists.length, initialLists().length);
    expect(repo.revision, 0);
    expect(file.existsSync(), isFalse);
  });

  test('change は書き、revision が増え、読み直すと同じ', () async {
    final repo = FileWorkspaceRepository(dir);
    await repo.load();
    final changed = await repo.change(
      (d) => WorkspaceDocument(lists: d.lists.sublist(1), devices: d.devices),
    );
    expect(repo.revision, 1);
    final again = FileWorkspaceRepository(dir);
    final doc = await again.load();
    expect(again.revision, 1);
    expect(doc.lists.map((l) => l.id), changed.lists.map((l) => l.id));
    expect(dir.listSync().map((e) => e.path.split('/').last), [
      'workspace.json',
    ]);
  });

  test('壊れたファイルは localReadFailed で、中身は変わらない', () async {
    file.writeAsStringSync('{broken');
    final repo = FileWorkspaceRepository(dir);
    await expectLater(repo.load(), throwsTyple('localReadFailed'));
    await expectLater(repo.change((d) => d), throwsTyple('localReadFailed'));
    expect(file.readAsStringSync(), '{broken');
  });

  test('1 MiB を超える変更は guestQuotaExceeded で、前のまま', () async {
    final repo = FileWorkspaceRepository(dir);
    await repo.load();
    await repo.change((d) => d);
    final before = file.readAsStringSync();
    final big = WordList(
      id: 'big',
      name: 'big',
      createdAt: '2026-01-01T00:00:00Z',
      words: [
        for (var i = 0; i < 1000; i++)
          Word(display: 'x' * 1000, input: 'abc$i'),
      ],
    );
    await expectLater(
      repo.change(
        (d) => WorkspaceDocument(lists: [...d.lists, big], devices: d.devices),
      ),
      throwsTyple('guestQuotaExceeded'),
    );
    expect(repo.revision, 1);
    expect(file.readAsStringSync(), before);
  });

  test('書けない場所では localWriteFailed で、revision は前のまま', () async {
    final blocker = File('${dir.path}/blocker')..writeAsStringSync('x');
    final repo = FileWorkspaceRepository(Directory('${blocker.path}/sub'));
    await repo.load();
    await expectLater(repo.change((d) => d), throwsTyple('localWriteFailed'));
    expect(repo.revision, 0);
  });

  test('重なった change は順に当たり、revision はぶつからない', () async {
    final repo = FileWorkspaceRepository(dir);
    await repo.load();
    final order = <int>[];
    final a = repo.change((d) {
      order.add(1);
      return WorkspaceDocument(lists: d.lists.sublist(1), devices: d.devices);
    });
    final b = repo.change((d) {
      order.add(2);
      return WorkspaceDocument(lists: d.lists.sublist(1), devices: d.devices);
    });
    await Future.wait([a, b]);
    expect(order, [1, 2]);
    expect(repo.revision, 2);
    final stored = jsonDecode(file.readAsStringSync()) as Map;
    expect(stored['revision'], 2);
    expect((stored['lists'] as List).length, initialLists().length - 2);
  });

  test('MemoryWorkspaceRepository は failNextWriteWith を一度だけ投げる', () async {
    final repo = MemoryWorkspaceRepository(
      failNextWriteWith: const TypleError('localWriteFailed'),
    );
    await expectLater(repo.change((d) => d), throwsTyple('localWriteFailed'));
    expect(repo.revision, 1);
    await repo.change((d) => withoutDevices(d));
    expect(repo.revision, 2);
    expect(localAccountId, 'flutter:local');
  });

  test('change は packs と interests をそのまま書き戻す', () async {
    final packs = [
      {
        'id': 'p',
        'name': 'X',
        'createdAt': '2026-01-01',
        'origin': {'catalogId': 'c', 'version': 2},
        'extra': [
          1,
          {'k': null},
        ],
      },
    ];
    final interests = ['language/english', 'programming/go'];
    file.writeAsStringSync(
      jsonEncode({
        'version': 1,
        'accountId': localAccountId,
        'revision': 4,
        'devices': [],
        'lists': [],
        'packs': packs,
        'interests': interests,
      }),
    );
    final repo = FileWorkspaceRepository(dir);
    await repo.load();
    await repo.change(
      (d) => WorkspaceDocument(
        lists: [
          WordList(
            id: 'n',
            name: 'N',
            words: const [Word(display: 'a', input: 'a')],
            createdAt: '2026-01-01',
          ),
        ],
        devices: d.devices,
      ),
    );
    final saved = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    expect(saved['revision'], 5);
    expect((saved['lists'] as List).length, 1);
    expect(saved['packs'], packs);
    expect(saved['interests'], interests);
  });
}
