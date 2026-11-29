import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:typle/practice/practice_controller.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/memory_workspace_repository.dart';
import 'package:typle/storage/settings_store.dart';
import 'package:typle_core/typle_core.dart';

WordList list(String id, List<String> inputs, {List<StoredRecord>? records}) =>
    WordList(
      id: id,
      name: 'List $id',
      words: [
        for (final i in inputs) Word(display: i, input: i, annotation: ''),
      ],
      records: records ?? const [],
      createdAt: '2026-01-01T00:00:00.000Z',
    );

Future<ProviderContainer> makeContainer(
  List<WordList> lists, {
  Object? failNextWriteWith,
}) async {
  SharedPreferences.setMockInitialValues({});
  final store = SettingsStore(await SharedPreferences.getInstance());
  final container = ProviderContainer(
    overrides: [
      workspaceRepositoryProvider.overrideWithValue(
        MemoryWorkspaceRepository(
          document: WorkspaceDocument.fromLists(lists, devices: const []),
          failNextWriteWith: failNextWriteWith,
        ),
      ),
      settingsStoreProvider.overrideWithValue(store),
      defaultDeviceNameProvider.overrideWithValue('Default'),
    ],
  );
  addTearDown(container.dispose);
  await container.read(workspaceProvider.future);
  return container;
}

void main() {
  test('最後の単語まで打つと記録ができて保存される', () async {
    final l = list('a', ['one', 'two', 'six']);
    final c = await makeContainer([l]);
    final ctl = c.read(practiceProvider.notifier);
    var now = 1000.0;
    for (final w in ['one', 'two', 'six']) {
      ctl.enter(w, list: l, now: now);
      now += 500;
    }
    expect(c.read(practiceProvider).record, isNotNull);
    expect(c.read(practiceProvider).saveState, SaveState.saving);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(practiceProvider).saveState, SaveState.saved);
    final saved = c.read(workspaceProvider).requireValue.lists.single.records;
    expect(saved, hasLength(1));
    expect(saved.single.id, c.read(practiceProvider).record!.id);
    expect(saved.single.wordCount, 3);
    expect(c.read(practiceProvider).device?.id, 'default');
  });

  test('保存に失敗しても結果と記録は残り、再試行で1件だけ保存される', () async {
    final l = list('a', ['x']);
    final c = await makeContainer([
      l,
    ], failNextWriteWith: const TypleError('localWriteFailed'));
    final ctl = c.read(practiceProvider.notifier);
    ctl.enter('x', list: l, now: 1000);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    var s = c.read(practiceProvider);
    expect(s.saveState, SaveState.failed);
    expect(s.saveError, const TypleError('localWriteFailed'));
    expect(s.record, isNotNull);
    expect(s.session.finishedAt, isNotNull);
    final id = s.record!.id;

    await ctl.retrySave();
    s = c.read(practiceProvider);
    expect(s.saveState, SaveState.saved);
    expect(s.saveError, isNull);
    final saved = c.read(workspaceProvider).requireValue.lists.single.records;
    expect(saved, hasLength(1));
    expect(saved.single.id, id);
  });

  test('かなのリストはローマ字を1文字ずつ打ってかなになる', () async {
    final l = list('k', ['し']);
    final c = await makeContainer([l]);
    final ctl = c.read(practiceProvider.notifier);
    expect(ctl.enter('s', list: l, now: 1000), '');
    expect(ctl.enter('sh', list: l, now: 1100), '');
    // 実際の欄は判定済みの入力に戻るので、次は戻った入力に 1 文字足したもの。
    expect(ctl.enter('i', list: l, now: 1200), 'し');
    expect(c.read(practiceProvider).session.input, 'し');
  });

  test('select は練習を最初からやり直す', () async {
    final a = list('a', ['one', 'two']);
    final b = list('b', ['x']);
    final c = await makeContainer([a, b]);
    final ctl = c.read(practiceProvider.notifier);
    ctl.enter('one', list: a, now: 1000);
    expect(c.read(practiceProvider).session.index, 1);
    final before = c.read(practiceProvider).restartCount;
    ctl.select('b');
    final s = c.read(practiceProvider);
    expect(s.listId, 'b');
    expect(s.session.startedAt, isNull);
    expect(s.restartCount, before + 1);
  });

  test(
    'select・restart・startReview は mode を渡さなければ今の方法のまま（思い出して打つを normal に戻さない）',
    () async {
      final a = list('a', ['one', 'two']);
      final b = list('b', ['x']);
      final c = await makeContainer([a, b]);
      final ctl = c.read(practiceProvider.notifier);
      ctl.select('a', mode: PracticeMode.recall);
      ctl.select('b');
      expect(c.read(practiceProvider).mode, PracticeMode.recall);
      ctl.restart();
      expect(c.read(practiceProvider).mode, PracticeMode.recall);
      ctl.startReview(ReviewKind.weak, b.words);
      expect(c.read(practiceProvider).mode, PracticeMode.recall);
      ctl.restart(mode: PracticeMode.normal);
      expect(c.read(practiceProvider).mode, PracticeMode.normal);
    },
  );

  test('端末は練習を始めたときのものが記録に残る', () async {
    final l = list('a', ['one', 'two']);
    final c = await makeContainer([l]);
    final ctl = c.read(practiceProvider.notifier);
    ctl.enter('one', list: l, now: 1000);
    await c.read(settingsProvider.notifier).setDeviceId('');
    ctl.enter('two', list: l, now: 1500);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(practiceProvider).record!.device?.id, 'default');
  });

  test('pause はタイピングでは何もしない', () async {
    final l = list('a', ['one', 'two']);
    final c = await makeContainer([l]);
    final ctl = c.read(practiceProvider.notifier);
    ctl.enter('one', list: l, now: 1000);
    final before = c.read(practiceProvider).session;
    ctl.pause(now: 1500);
    expect(c.read(practiceProvider).session, before);
    expect(c.read(practiceProvider).session.pausedAt, isNull);
  });

  test('終わったあとの入力は無視する', () async {
    final l = list('a', ['x']);
    final c = await makeContainer([l]);
    final ctl = c.read(practiceProvider.notifier);
    ctl.enter('x', list: l, now: 1000);
    final record = c.read(practiceProvider).record;
    ctl.enter('y', list: l, now: 1100);
    expect(c.read(practiceProvider).record, record);
  });
}
