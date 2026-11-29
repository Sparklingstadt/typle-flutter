import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/memory_workspace_repository.dart';
import 'package:typle/storage/settings_store.dart';
import 'package:typle/storage/workspace_repository.dart';
import 'package:typle_core/typle_core.dart';

class _FailingLoad extends MemoryWorkspaceRepository {
  bool failing = true;

  @override
  Future<WorkspaceDocument> load() async {
    if (failing) {
      throw const TypleError('localReadFailed');
    }
    return super.load();
  }
}

WordList _list(String id, String name) => WordList(
  id: id,
  name: name,
  words: [Word(display: 'a', input: 'a')],
  createdAt: '2026-01-01T00:00:00.000Z',
);

Future<ProviderContainer> make(WorkspaceRepository repo) async {
  SharedPreferences.setMockInitialValues({});
  final store = SettingsStore(await SharedPreferences.getInstance());
  final c = ProviderContainer.test(
    overrides: [
      workspaceRepositoryProvider.overrideWithValue(repo),
      settingsStoreProvider.overrideWithValue(store),
      defaultDeviceNameProvider.overrideWithValue('デフォルト'),
    ],
  );
  await c.read(workspaceProvider.future);
  return c;
}

void main() {
  test('saveList のあと値にリストが入る', () async {
    final c = await make(MemoryWorkspaceRepository());
    await c
        .read(workspaceProvider.notifier)
        .saveList(_list('n1', 'ねこ'), editing: false);
    expect(
      c.read(workspaceProvider).value!.lists.any((l) => l.id == 'n1'),
      true,
    );
  });

  test('保存に失敗したら投げて state は前のまま', () async {
    final repo = MemoryWorkspaceRepository(
      failNextWriteWith: const TypleError('guestQuotaExceeded'),
    );
    final c = await make(repo);
    final before = c.read(workspaceProvider).value;
    await expectLater(
      c
          .read(workspaceProvider.notifier)
          .saveList(_list('n1', 'ねこ'), editing: false),
      throwsA(
        isA<TypleError>().having((e) => e.key, 'key', 'guestQuotaExceeded'),
      ),
    );
    final after = c.read(workspaceProvider);
    expect(after.hasError, false);
    expect(identical(after.value, before), true);
  });

  test('load が失敗すると AsyncError、reload で回復する', () async {
    final repo = _FailingLoad();
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore(await SharedPreferences.getInstance());
    final c = ProviderContainer.test(
      overrides: [
        workspaceRepositoryProvider.overrideWithValue(repo),
        settingsStoreProvider.overrideWithValue(store),
        defaultDeviceNameProvider.overrideWithValue('デフォルト'),
      ],
    );
    await expectLater(
      c.read(workspaceProvider.future),
      throwsA(isA<TypleError>()),
    );
    expect(c.read(workspaceProvider).hasError, true);
    repo.failing = false;
    await c.read(workspaceProvider.notifier).reload();
    expect(c.read(workspaceProvider).hasValue, true);
  });

  test('duplicateList は複製を返し、deleteList で消せる', () async {
    final c = await make(MemoryWorkspaceRepository());
    final n = c.read(workspaceProvider.notifier);
    await n.saveList(_list('n1', 'ねこ'), editing: false);
    final copy = await n.duplicateList('n1', suffix: (k) => ' コピー$k');
    expect(copy.id, isNot('n1'));
    expect(copy.words.length, 1);
    expect(
      c.read(workspaceProvider).value!.lists.any((l) => l.id == copy.id),
      true,
    );
    await n.deleteList(copy.id);
    expect(
      c.read(workspaceProvider).value!.lists.any((l) => l.id == copy.id),
      false,
    );
  });

  test('端末の保存と削除、選んだ端末', () async {
    final c = await make(MemoryWorkspaceRepository());
    final n = c.read(workspaceProvider.notifier);
    expect(c.read(chosenDeviceProvider)!.id, defaultDeviceId);
    expect(c.read(chosenDeviceProvider)!.name, 'デフォルト');
    await n.saveDevice(
      const PracticeDevice(id: 'd1', name: 'キーボード'),
      editing: false,
      defaultName: 'デフォルト',
    );
    await c.read(settingsProvider.notifier).setDeviceId('d1');
    expect(c.read(chosenDeviceProvider)!.name, 'キーボード');
    await n.deleteDevice('d1');
    expect(c.read(workspaceProvider).value!.devices, isEmpty);
    expect(c.read(chosenDeviceProvider)!.id, defaultDeviceId);
    await c.read(settingsProvider.notifier).setDeviceId('');
    expect(c.read(chosenDeviceProvider), isNull);
  });

  test('addRecord と deleteRecord', () async {
    final c = await make(MemoryWorkspaceRepository());
    final n = c.read(workspaceProvider.notifier);
    await n.saveList(_list('n1', 'ねこ'), editing: false);
    final rec = StoredRecord(
      id: 'r1',
      date: '2026-01-02T00:00:00.000Z',
      time: 10,
      accuracy: 100,
      mistakes: 0,
    );
    await n.addRecord(rec, listId: 'n1');
    WordList get() =>
        c.read(workspaceProvider).value!.lists.firstWhere((l) => l.id == 'n1');
    expect(get().records.length, 1);
    await n.deleteRecord(rec, listId: 'n1');
    expect(get().records, isEmpty);
  });
}
