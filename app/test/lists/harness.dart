import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:typle/app/default_device_name.dart';
import 'package:typle/app/router.dart';
import 'package:typle/app/typle_app.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/memory_workspace_repository.dart';
import 'package:typle/storage/settings_store.dart';
import 'package:typle/storage/workspace_repository.dart';
import 'package:typle_core/typle_core.dart';

WordList makeList(
  String id,
  String name,
  List<String> words, {
  ListOrigin? origin,
  List<StoredRecord> records = const [],
  String createdAt = '2026-01-01T00:00:00.000Z',
}) => WordList(
  id: id,
  name: name,
  words: [for (final w in words) Word(display: w, input: w)],
  records: records,
  createdAt: createdAt,
  origin: origin,
);

late ProviderContainer container;
late GoRouter router;
late MemoryWorkspaceRepository repo;

String get location =>
    router.routerDelegate.currentConfiguration.uri.toString();

/// 画面が見る形（viewLists）のリスト。
List<WordList> get savedLists => container.read(workspaceProvider).value!.lists;

/// 公式リストへの印（フォローしているリストの origin）。フォローしたリストの id は `<pack id>:<list id>`。
List<String?> get savedOrigins => [
  for (final l in savedLists) l.origin?.listId,
];

/// 一覧や編集の画面を開く。
Future<void> pumpLists(
  WidgetTester tester, {
  List<WordList> lists = const [],

  /// 渡せば [lists] の代わりにこのライブラリで始める（フォローしているパックを持つ形など）。
  Library? library,
  List<PracticeDevice> devices = const [],

  /// 保存した関心。null なら既定（全部）。
  List<String>? interests,
  Map<String, Object> prefs = const {'typle-r:language': 'ja'},
  String path = '/edit',
  double width = 1400,
  double height = 1600,
  Object? failNextWriteWith,
  int revision = 1,
  List<Override> overrides = const [],

  /// 渡せば、画面はこれを通してリポジトリを読む（読み込みを待たせるなど）。
  WorkspaceRepository Function(MemoryWorkspaceRepository repo)? wrapRepository,

  /// 渡せば、設定はこれに保存する（保存を待たせる・失敗させるなど）。
  SettingsStore Function(SharedPreferences prefs)? settingsStore,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  final shared = await SharedPreferences.getInstance();
  final store = settingsStore?.call(shared) ?? SettingsStore(shared);
  repo = MemoryWorkspaceRepository(
    document: library != null
        ? WorkspaceDocument(
            library: library,
            devices: devices,
            interests: interests,
          )
        : WorkspaceDocument.fromLists(
            lists,
            devices: devices,
            interests: interests,
          ),
    failNextWriteWith: failNextWriteWith,
    revision: revision,
  );
  container = ProviderContainer(
    overrides: [
      workspaceRepositoryProvider.overrideWithValue(
        wrapRepository?.call(repo) ?? repo,
      ),
      settingsStoreProvider.overrideWithValue(store),
      defaultDeviceNameProvider.overrideWith(localizedDefaultDeviceName),
      ...overrides,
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
  router.go(path);
  await tester.pumpAndSettle();
}
