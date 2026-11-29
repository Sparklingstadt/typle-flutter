import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:typle/practice/practice_controller.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/memory_workspace_repository.dart';
import 'package:typle/storage/settings_store.dart';
import 'package:typle_core/typle_core.dart';

WordList list(List<String> inputs) => WordList(
  id: 'a',
  name: 'List a',
  words: [for (final i in inputs) Word(display: i, input: i, annotation: '')],
  records: const [],
  createdAt: '2026-01-01T00:00:00.000Z',
);

Future<ProviderContainer> makeContainer(WordList l) async {
  SharedPreferences.setMockInitialValues({});
  final store = SettingsStore(await SharedPreferences.getInstance());
  final container = ProviderContainer(
    overrides: [
      workspaceRepositoryProvider.overrideWithValue(
        MemoryWorkspaceRepository(
          document: WorkspaceDocument.fromLists([l], devices: const []),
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
  test('typingOptionsProvider は設定のスイッチをそのまま映す', () async {
    final c = await makeContainer(list(['a']));
    expect(c.read(typingOptionsProvider), const TypingOptions());
    await c.read(settingsProvider.notifier).setSimpleSpecialInput(true);
    expect(
      c.read(typingOptionsProvider),
      const TypingOptions(ignoreAccents: true),
    );
    await c.read(settingsProvider.notifier).setIgnoreCase(true);
    expect(
      c.read(typingOptionsProvider),
      const TypingOptions(ignoreAccents: true, ignoreCase: true),
    );
  });

  test('打つ練習：大文字・小文字を区別しないをオンにすると、次のキーから通る', () async {
    final l = list(['Cat', 'Dog']);
    final c = await makeContainer(l);
    final ctl = c.read(practiceProvider.notifier);
    ctl.select('a');
    ctl.enter('c', list: l, now: 1000);
    expect(c.read(practiceProvider).session.mistakes, 1);
    expect(c.read(practiceProvider).session.input, '');
    await c.read(settingsProvider.notifier).setIgnoreCase(true);
    ctl.enter('c', list: l, now: 1100);
    expect(c.read(practiceProvider).session.input, 'C');
    expect(c.read(practiceProvider).session.mistakes, 1);
  });

  test('打つ練習：簡易入力をオンにすると é を e で打てる', () async {
    final l = list(['é']);
    final c = await makeContainer(l);
    final ctl = c.read(practiceProvider.notifier);
    ctl.select('a');
    ctl.enter('e', list: l, now: 1000);
    expect(c.read(practiceProvider).session.mistakes, 1);
    await c.read(settingsProvider.notifier).setSimpleSpecialInput(true);
    ctl.enter('e', list: l, now: 1100);
    expect(c.read(practiceProvider).finished, isTrue);
  });

  test('手書き：判定にも同じ設定を渡し、切り替えは次の判定から効く', () async {
    final l = list(['Cat', 'Dog']);
    final c = await makeContainer(l);
    final ctl = c.read(practiceProvider.notifier);
    ctl.select('a', mode: PracticeMode.writing, language: WritingLanguage.en);
    ctl.judgeWritten(['cat'], list: l, explicit: true, now: 1000);
    expect(c.read(practiceProvider).session.index, 0);
    expect(c.read(practiceProvider).session.mistakes, 1);
    await c.read(settingsProvider.notifier).setIgnoreCase(true);
    ctl.judgeWritten(['cat'], list: l, explicit: true, now: 1100);
    expect(c.read(practiceProvider).session.index, 1);
  });
}
