import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:typle/app/default_device_name.dart';
import 'package:typle/app/router.dart';
import 'package:typle/app/typle_app.dart';
import 'package:typle/app/welcome_gate.dart';
import 'package:typle/practice/practice_controller.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/memory_workspace_repository.dart';
import 'package:typle/storage/settings_store.dart';

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('初回起動：ツアー → 追加 → 練習 → ホームに記録が出る（ゲートを通して）', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1400, 1000);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    SharedPreferences.setMockInitialValues({'typle-r:language': 'ja'});
    final store = SettingsStore(await SharedPreferences.getInstance());
    final container = ProviderContainer(
      overrides: [
        workspaceRepositoryProvider.overrideWithValue(
          MemoryWorkspaceRepository(revision: 0),
        ),
        settingsStoreProvider.overrideWithValue(store),
        defaultDeviceNameProvider.overrideWith(localizedDefaultDeviceName),
      ],
    );
    addTearDown(container.dispose);
    final gate = WelcomeGate(container);
    addTearDown(gate.dispose);
    final router = createRouter(shouldWelcome: gate);
    addTearDown(router.dispose);
    String location() =>
        router.routerDelegate.currentConfiguration.uri.toString();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TypleApp(router: router),
      ),
    );
    await tester.pumpAndSettle();

    // 初回は /home を経ずにツアー。
    expect(location(), '/welcome');
    await _tap(tester, 'interest-language/en');
    await _tap(tester, 'welcome-next');
    await _tap(tester, 'welcome-add');
    await _tap(tester, 'welcome-start');
    expect(location(), '/practice');

    final list = container
        .read(workspaceProvider)
        .requireValue
        .lists
        .firstWhere((l) => l.id == container.read(practiceProvider).listId);
    for (final word in list.words) {
      var typed = container.read(practiceProvider).session.input;
      for (final ch in word.input.split('')) {
        typed += ch;
        await tester.enterText(find.byType(TextField), typed);
        await tester.pump();
        final fields = find.byType(TextField);
        if (fields.evaluate().isEmpty) {
          break;
        }
        typed = tester.widget<TextField>(fields).controller!.text;
      }
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('result-time')), findsOneWidget);
    expect(container.read(workspaceProvider).requireValue.lists, isNotEmpty);

    // ツアーは閉じた印が付いていて、ホームへ行っても戻されず、今回の記録が出る。
    router.go('/home');
    await tester.pumpAndSettle();
    expect(location(), '/home');
    final count = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('home-stat-count')),
        matching: find.text('1'),
      ),
    );
    expect(count.data, '1');
  });
}
