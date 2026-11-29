import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:typle/app/default_device_name.dart';
import 'package:typle/app/router.dart';
import 'package:typle/app/typle_app.dart';
import 'package:typle/platform/links.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/memory_workspace_repository.dart';
import 'package:typle/storage/settings_store.dart';
import 'package:typle/storage/workspace_repository.dart';
import 'package:typle_core/typle_core.dart';

class _FlakyLoad extends MemoryWorkspaceRepository {
  bool failing = true;

  @override
  Future<WorkspaceDocument> load() async {
    if (failing) {
      throw const TypleError('localReadFailed');
    }
    return super.load();
  }
}

late ProviderContainer container;
late GoRouter router;
final opened = <Uri>[];

Future<void> pumpApp(
  WidgetTester tester, {
  required double width,
  Map<String, Object> prefs = const {},
  WorkspaceRepository? repo,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 900);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  final store = SettingsStore(await SharedPreferences.getInstance());
  opened.clear();
  container = ProviderContainer(
    overrides: [
      workspaceRepositoryProvider.overrideWithValue(
        repo ?? MemoryWorkspaceRepository(),
      ),
      settingsStoreProvider.overrideWithValue(store),
      defaultDeviceNameProvider.overrideWith(localizedDefaultDeviceName),
      linkOpenerProvider.overrideWithValue((uri) async => opened.add(uri)),
    ],
  );
  addTearDown(container.dispose);
  router = createRouter();
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TypleApp(router: router),
    ),
  );
  await tester.pumpAndSettle();
}

String get location =>
    router.routerDelegate.currentConfiguration.uri.toString();

void main() {
  testWidgets('上部バーはステータスバーの下から始まり、本体は横と下の余白を避ける', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 20, left: 10);
    tester.view.viewPadding = const FakeViewPadding(
      top: 24,
      bottom: 20,
      left: 10,
    );
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await pumpApp(tester, width: 1400, prefs: {'typle-r:language': 'ja'});
    expect(
      tester.getTopLeft(find.byKey(const Key('brand'))).dy,
      greaterThanOrEqualTo(24),
    );
    expect(
      tester.getTopLeft(find.byKey(const Key('theme-toggle'))).dy,
      greaterThanOrEqualTo(24),
    );
    expect(
      tester.getTopLeft(find.byKey(const Key('sidebar'))).dx,
      greaterThanOrEqualTo(10),
    );
    expect(
      tester.getBottomLeft(find.byKey(const Key('sidebar'))).dy,
      lessThanOrEqualTo(900 - 20),
    );
  });

  testWidgets('広い幅ではサイドバーに6項目が出て、起動時は練習', (tester) async {
    await pumpApp(tester, width: 1400, prefs: {'typle-r:language': 'ja'});
    expect(location, '/practice');
    expect(find.byKey(const Key('sidebar')), findsOneWidget);
    for (final name in [
      'practice',
      'lists',
      'records',
      'rankings',
      'devices',
      'general',
    ]) {
      expect(find.byKey(Key('nav-$name')), findsOneWidget, reason: name);
    }
    expect(find.byKey(const Key('menu-button')), findsNothing);
    expect(find.text('練習する'), findsOneWidget);
    expect(find.text('端末'), findsOneWidget);
    expect(find.byKey(const Key('page-practice')), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav-records')));
    await tester.pumpAndSettle();
    expect(location, '/records');
    expect(find.byKey(const Key('page-records')), findsOneWidget);
  });

  for (final width in [800.0, 375.0]) {
    testWidgets('幅 ${width.toInt()} ではメニューのドロワーで移動し、移ると閉じる', (tester) async {
      await pumpApp(tester, width: width, prefs: {'typle-r:language': 'ja'});
      expect(find.byKey(const Key('sidebar')), findsNothing);
      expect(find.byKey(const Key('nav-lists')), findsNothing);

      await tester.tap(find.byKey(const Key('menu-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('nav-lists')), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav-lists')));
      await tester.pumpAndSettle();
      expect(location, '/lists');
      expect(find.byKey(const Key('nav-lists')), findsNothing);
      expect(find.byKey(const Key('page-lists')), findsOneWidget);
    });
  }

  testWidgets('ドロワーを閉じるボタンで閉じる', (tester) async {
    await pumpApp(tester, width: 800, prefs: {'typle-r:language': 'ja'});
    await tester.tap(find.byKey(const Key('menu-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('drawer-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('nav-lists')), findsNothing);
    expect(location, '/practice');
  });

  testWidgets('/lists/new と /rankings?list=…&mode=… も開ける', (tester) async {
    await pumpApp(tester, width: 1400);
    router.go('/lists/new');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('page-list-editor')), findsOneWidget);
    router.go('/lists/abc/edit');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('page-list-editor')), findsOneWidget);
    router.go('/rankings?list=abc&mode=time');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('page-rankings')), findsOneWidget);
  });

  testWidgets('ライト／ダークの切り替えで外観が変わる', (tester) async {
    await pumpApp(tester, width: 1400, prefs: {'typle-r:theme': 'light'});
    await tester.tap(find.byKey(const Key('theme-toggle')));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).appearance, Appearance.dark);
    await tester.tap(find.byKey(const Key('theme-toggle')));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).appearance, Appearance.light);
  });

  testWidgets('表示言語を en にすると項目名が英語になる', (tester) async {
    await pumpApp(tester, width: 1400, prefs: {'typle-r:language': 'ja'});
    expect(find.text('単語リスト'), findsWidgets);
    await container.read(settingsProvider.notifier).setLanguage(AppLanguage.en);
    await tester.pumpAndSettle();
    expect(find.text('Word lists'), findsWidgets);
    expect(find.text('Devices'), findsOneWidget);
    expect(find.text('端末'), findsNothing);
  });

  testWidgets('ヘルプの項目は外部のページを開く', (tester) async {
    await pumpApp(tester, width: 1400, prefs: {'typle-r:language': 'ja'});
    await tester.tap(find.byKey(const Key('help-guide')));
    await tester.tap(find.byKey(const Key('help-about')));
    await tester.pump();
    expect(opened.map((u) => u.toString()), [
      'https://typle-r-six.vercel.app/guide',
      'https://typle-r-six.vercel.app/about',
    ]);
  });

  testWidgets('読み込みに失敗したら文言と再試行を出し、直れば戻る', (tester) async {
    final repo = _FlakyLoad();
    await pumpApp(
      tester,
      width: 1400,
      prefs: {'typle-r:language': 'ja'},
      repo: repo,
    );
    expect(find.text('読み込みに失敗しました。'), findsOneWidget);
    expect(find.textContaining('読み込めません'), findsOneWidget);
    expect(find.byKey(const Key('page-practice')), findsNothing);

    repo.failing = false;
    await tester.tap(find.text('再試行'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('page-practice')), findsOneWidget);
    expect(find.text('再試行'), findsNothing);
  });

  testWidgets('読み込みに失敗しても一般には行ける', (tester) async {
    await pumpApp(
      tester,
      width: 1400,
      prefs: {'typle-r:language': 'ja'},
      repo: _FlakyLoad(),
    );
    await tester.tap(find.byKey(const Key('nav-general')));
    await tester.pumpAndSettle();
    expect(location, '/general');
    expect(find.byKey(const Key('page-general')), findsOneWidget);
  });

  test('既定の端末名は表示言語に従い、言語が変われば変わる', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore(await SharedPreferences.getInstance());
    final c = ProviderContainer.test(
      overrides: [
        settingsStoreProvider.overrideWithValue(store),
        defaultDeviceNameProvider.overrideWith(localizedDefaultDeviceName),
      ],
    );
    await c.read(settingsProvider.notifier).setLanguage(AppLanguage.ja);
    expect(c.read(defaultDeviceNameProvider), 'デフォルト');
    await c.read(settingsProvider.notifier).setLanguage(AppLanguage.en);
    expect(c.read(defaultDeviceNameProvider), 'Default');
  });
}
