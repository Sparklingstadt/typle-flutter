import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../state/providers.dart';
import '../storage/settings_store.dart';
import '../storage/workspace_repository.dart';
import 'default_device_name.dart';
import 'router.dart';
import 'typle_app.dart';
import 'welcome_gate.dart';

/// 保存先と設定から、最初に表示するウィジェット（`ProviderScope` と画面の根）を組む。
/// `main` と結合テストが同じ組み立てを使う。
Future<Widget> bootstrap({
  required WorkspaceRepository repository,
  required SharedPreferences prefs,
}) async {
  final container = ProviderContainer(
    overrides: [
      workspaceRepositoryProvider.overrideWithValue(repository),
      settingsStoreProvider.overrideWithValue(SettingsStore(prefs)),
      defaultDeviceNameProvider.overrideWith(localizedDefaultDeviceName),
    ],
  );
  // ホームが一瞬見えてからツアーへ移らないよう、最初の画面の前に読んでおく。
  await preloadWorkspace(container);
  return UncontrolledProviderScope(
    container: container,
    child: const TypleRoot(),
  );
}

class TypleRoot extends StatefulWidget {
  const TypleRoot({super.key});

  @override
  State<TypleRoot> createState() => _TypleRootState();
}

class _TypleRootState extends State<TypleRoot> {
  late final WelcomeGate _gate;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _gate = WelcomeGate(ProviderScope.containerOf(context, listen: false));
    _router = createRouter(shouldWelcome: _gate);
  }

  @override
  void dispose() {
    _router.dispose();
    _gate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TypleApp(router: _router);
}
