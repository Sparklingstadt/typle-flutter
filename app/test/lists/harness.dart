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

List<WordList> get savedLists => container.read(workspaceProvider).value!.lists;

/// 一覧や編集の画面を開く。
Future<void> pumpLists(
  WidgetTester tester, {
  required List<WordList> lists,
  List<PracticeDevice> devices = const [],
  Map<String, Object> prefs = const {'typle-r:language': 'ja'},
  String path = '/lists',
  double width = 1400,
  double height = 1600,
  Object? failNextWriteWith,
  int revision = 1,
  List<Override> overrides = const [],
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  final store = SettingsStore(await SharedPreferences.getInstance());
  repo = MemoryWorkspaceRepository(
    document: WorkspaceDocument(lists: lists, devices: devices),
    failNextWriteWith: failNextWriteWith,
    revision: revision,
  );
  container = ProviderContainer(
    overrides: [
      workspaceRepositoryProvider.overrideWithValue(repo),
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
