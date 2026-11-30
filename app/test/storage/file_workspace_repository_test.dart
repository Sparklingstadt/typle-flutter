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
    d.copyWith(devices: const []);

/// 自分のパックのリストを 1 つ足す（画面の保存と同じ道）。
WorkspaceDocument withList(WorkspaceDocument d, WordList list) =>
    d.copyWith(library: saveViewList(d.library, list, editing: false));

/// 最初のパックを、そのリストごと消す。
WorkspaceDocument withoutFirstPack(WorkspaceDocument d) {
  final rest = d.packs.skip(1).toList();
  final ids = {for (final p in rest) p.id};
  return d.copyWith(
    library: Library(
      packs: rest,
      lists: [
        for (final l in d.library.lists)
          if (ids.contains(l.packId)) l,
      ],
    ),
  );
}

final _own = WordList(
  id: 'own',
  name: 'Own',
  words: const [Word(display: 'a', input: 'a')],
  createdAt: '2026-01-01T00:00:00Z',
);

void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('typle_repo');
    file = File('${dir.path}/workspace.json');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('ファイルがなければスターターパックのフォローで revision 0、ファイルは作らない', () async {
    final repo = FileWorkspaceRepository(dir);
    expect(repo.revision, isNull);
    final doc = await repo.load();
    expect(doc.packs.map((p) => p.origin?.catalogId), starterCatalogIds);
    expect(doc.packs.every((p) => p.isFollowed), isTrue);
    expect(doc.lists.length, starterPacks().expand((p) => p.lists).length);
    expect(repo.revision, 0);
    expect(file.existsSync(), isFalse);
  });

  test('change は書き、revision が増え、読み直すと同じ', () async {
    final repo = FileWorkspaceRepository(dir);
    await repo.load();
    final changed = await repo.change((d) => withList(d, _own));
    expect(repo.revision, 1);
    final again = FileWorkspaceRepository(dir);
    final doc = await again.load();
    expect(again.revision, 1);
    expect(doc.lists.map((l) => l.id), changed.lists.map((l) => l.id));
    expect(doc, changed);
    // フォローしているパックのリストは単語なしで書く。
    final stored = jsonDecode(file.readAsStringSync()) as Map;
    expect(
      [
        for (final l in stored['lists'] as List)
          ((l as Map)['words'] as List).isEmpty,
      ],
      [for (final l in changed.lists) l.id != 'own'],
    );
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
      repo.change((d) => withList(d, big)),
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
      return withoutFirstPack(d);
    });
    final b = repo.change((d) {
      order.add(2);
      return withoutFirstPack(d);
    });
    await Future.wait([a, b]);
    expect(order, [1, 2]);
    expect(repo.revision, 2);
    final stored = jsonDecode(file.readAsStringSync()) as Map;
    expect(stored['revision'], 2);
    expect((stored['packs'] as List).length, starterCatalogIds.length - 2);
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

  test('change はパックの知らない項目と interests をそのまま書き戻す', () async {
    final packs = [
      {
        'id': 'p',
        'name': 'X',
        'createdAt': '2026-01-01',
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
        'lists': [
          {
            'id': 'x',
            'name': 'X',
            'packId': 'p',
            'createdAt': '2026-01-01',
            'words': [
              {'display': 'a', 'input': 'a', 'annotation': ''},
            ],
            'records': [],
          },
        ],
        'packs': packs,
        'interests': interests,
      }),
    );
    final repo = FileWorkspaceRepository(dir);
    await repo.load();
    await repo.change((d) => withList(d, _own));
    final saved = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    expect(saved['revision'], 5);
    expect((saved['lists'] as List).length, 2);
    expect((saved['packs'] as List).first, packs.first);
    expect(saved['interests'], interests);
  });

  test('v0.67 の形（packs なし）のファイルは移して読み、記録を残す', () async {
    file.writeAsStringSync(
      jsonEncode({
        'version': 1,
        'accountId': localAccountId,
        'revision': 2,
        'devices': [],
        'lists': [
          {
            'id': 'mine',
            'name': 'Mine',
            'category': '語学',
            'createdAt': '2026-01-01',
            'words': [
              {'display': 'a', 'input': 'a', 'annotation': ''},
            ],
            'records': [
              {'id': 'r', 'time': 5, 'date': '2026-01-02T00:00:00.000Z'},
            ],
          },
        ],
      }),
    );
    final repo = FileWorkspaceRepository(dir);
    final doc = await repo.load();
    expect(doc.packs.map((p) => p.id), ['pack-mine']);
    expect(doc.lists.single.category, '語学');
    expect(doc.lists.single.records.single.id, 'r');
    await repo.change((d) => d);
    final saved = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    expect((saved['packs'] as List).single, containsPair('category', '語学'));
  });
}
