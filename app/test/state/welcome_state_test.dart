import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:typle/app/welcome_gate.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/memory_workspace_repository.dart';
import 'package:typle/storage/settings_store.dart';
import 'package:typle/storage/workspace_repository.dart';
import 'package:typle_core/typle_core.dart';

Future<ProviderContainer> make(
  WorkspaceRepository repo, {
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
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

WordList _list(String id) => WordList(
  id: id,
  name: id,
  words: [Word(display: 'a', input: 'a')],
  createdAt: '2026-01-01T00:00:00.000Z',
);

/// 読み込みが終わるまで revision が null の repo（ファイルの repo と同じ）。
class _SlowLoad extends MemoryWorkspaceRepository {
  _SlowLoad({this.fail = false}) : super(revision: 0);

  final bool fail;
  bool loaded = false;

  @override
  int? get revision => loaded ? super.revision : null;

  @override
  Future<WorkspaceDocument> load() async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    if (fail) {
      throw const TypleError('localReadFailed');
    }
    loaded = true;
    return super.load();
  }
}

void main() {
  test('最初の画面の前に読んでおくと、初回でもホームを経ずにツアーと分かる', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore(await SharedPreferences.getInstance());
    final c = ProviderContainer.test(
      overrides: [
        workspaceRepositoryProvider.overrideWithValue(_SlowLoad()),
        settingsStoreProvider.overrideWithValue(store),
        defaultDeviceNameProvider.overrideWithValue('デフォルト'),
      ],
    );
    final before = c.listen(shouldWelcomeProvider, (_, _) {});
    expect(before.read(), false); // 読む前（ここで描くとホームが一瞬見える）
    await preloadWorkspace(c);
    expect(c.read(shouldWelcomeProvider), true);
  });

  test('読めなかったときも preloadWorkspace は投げず、失敗は状態に残る', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore(await SharedPreferences.getInstance());
    final c = ProviderContainer.test(
      overrides: [
        workspaceRepositoryProvider.overrideWithValue(_SlowLoad(fail: true)),
        settingsStoreProvider.overrideWithValue(store),
        defaultDeviceNameProvider.overrideWithValue('デフォルト'),
      ],
    );
    c.listen(workspaceProvider, (_, _) {});
    await preloadWorkspace(c);
    expect(c.read(workspaceProvider).hasError, true);
    expect(c.read(shouldWelcomeProvider), false);
  });

  test('保存したことがなく印もないとツアーを見せ、保存すると見せない', () async {
    final c = await make(MemoryWorkspaceRepository(revision: 0));
    expect(c.read(shouldWelcomeProvider), true);
    await c
        .read(workspaceProvider.notifier)
        .saveList(_list('x1'), editing: false);
    expect(c.read(workspaceRevisionProvider), 1);
    expect(c.read(shouldWelcomeProvider), false);
  });

  test('印があればツアーを見せない', () async {
    final c = await make(
      MemoryWorkspaceRepository(revision: 0),
      prefs: {
        'typle-r:welcome-dismissed': ['flutter:local'],
      },
    );
    expect(c.read(shouldWelcomeProvider), false);
  });

  test('dismissWelcome は配列のほかの値を残して印を足す', () async {
    final c = await make(
      MemoryWorkspaceRepository(revision: 0),
      prefs: {
        'typle-r:welcome-dismissed': ['other'],
      },
    );
    expect(c.read(shouldWelcomeProvider), true);
    await c.read(settingsProvider.notifier).dismissWelcome();
    expect(c.read(settingsProvider).welcomeDismissed, true);
    expect(c.read(shouldWelcomeProvider), false);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('typle-r:welcome-dismissed'), [
      'other',
      'flutter:local',
    ]);
    await c.read(settingsProvider.notifier).dismissWelcome();
    expect(prefs.getStringList('typle-r:welcome-dismissed')!.length, 2);
  });

  test('replacing: true は入門のパックを選んだパックのフォローに入れ替える', () async {
    final c = await make(MemoryWorkspaceRepository(revision: 0));
    final chosen = [officialPacks().first];
    await c
        .read(workspaceProvider.notifier)
        .addOfficialPacks(chosen, replacing: true);
    final doc = c.read(workspaceProvider).value!;
    expect(doc.packs.map((p) => p.origin?.catalogId), [chosen.first.catalogId]);
    expect(doc.packs.single.isFollowed, isTrue);
    expect(doc.lists.map((l) => l.origin?.listId).toList(), [
      for (final l in chosen.first.lists) l.id,
    ]);
  });

  // Swift の AppModel.addOfficialPacks(interests:)：初めてのツアーは選んだ関心も保存する。
  test('interests を渡すと関心を並べ直して一緒に保存し、渡さなければ変えない', () async {
    final c = await make(MemoryWorkspaceRepository(revision: 0));
    final notifier = c.read(workspaceProvider.notifier);
    final chosen = [officialPacks().first];
    await notifier.addOfficialPacks(chosen, replacing: false);
    expect(c.read(workspaceProvider).value!.interests, defaultInterests);
    await notifier.addOfficialPacks(
      chosen,
      replacing: true,
      interests: ['programming/go', 'x/y', 'programming'],
    );
    expect(c.read(workspaceProvider).value!.interests, [
      'programming',
      'programming/go',
      'x/y',
    ]);
  });

  test('replacing: false は後ろにフォローを足し、同じパックは増えない', () async {
    final c = await make(MemoryWorkspaceRepository());
    final notifier = c.read(workspaceProvider.notifier);
    await notifier.saveList(_list('mine'), editing: false);
    final chosen = [officialPacks().first];
    await notifier.addOfficialPacks(chosen, replacing: false);
    final ids = c
        .read(workspaceProvider)
        .value!
        .lists
        .map((l) => l.id)
        .toList();
    expect(ids.contains('mine'), true);
    final origins = c
        .read(workspaceProvider)
        .value!
        .lists
        .map((l) => l.origin?.listId)
        .toList();
    for (final l in chosen.first.lists) {
      expect(origins.contains(l.id), true);
    }
    await notifier.addOfficialPacks(chosen, replacing: false);
    expect(
      c.read(workspaceProvider).value!.lists.map((l) => l.id).toList(),
      ids,
    );
  });

  test('保存に失敗したら投げて state は前のまま', () async {
    final c = await make(
      MemoryWorkspaceRepository(
        failNextWriteWith: const TypleError('guestQuotaExceeded'),
      ),
    );
    final before = c.read(workspaceProvider).value;
    await expectLater(
      c.read(workspaceProvider.notifier).addOfficialPacks([
        officialPacks().first,
      ], replacing: false),
      throwsA(isA<TypleError>()),
    );
    expect(c.read(workspaceProvider).value, same(before));
  });
}
