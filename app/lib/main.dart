import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:typle_core/typle_core.dart';

import 'app/default_device_name.dart';
import 'app/router.dart';
import 'app/typle_app.dart';
import 'app/welcome_gate.dart';
import 'state/providers.dart';
import 'storage/file_workspace_repository.dart';
import 'storage/memory_workspace_repository.dart';
import 'storage/settings_store.dart';
import 'storage/workspace_repository.dart';

/// `--dart-define=TYPLE_DEMO=true` なら、ファイルに触れずサンプルのデータで起動する（画面の確かめ用）。
const _demo = bool.fromEnvironment('TYPLE_DEMO');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final WorkspaceRepository repository;
  if (_demo) {
    final now = DateTime.now();
    repository = MemoryWorkspaceRepository(
      document: WorkspaceDocument(
        lists: sampleLists(now: now, weekStart: startOfWeek(now)),
        devices: [sampleDevice],
      ),
    );
  } else {
    repository = await FileWorkspaceRepository.standard();
  }
  final container = ProviderContainer(
    overrides: [
      workspaceRepositoryProvider.overrideWithValue(repository),
      settingsStoreProvider.overrideWithValue(SettingsStore(prefs)),
      defaultDeviceNameProvider.overrideWith(localizedDefaultDeviceName),
    ],
  );
  // ホームが一瞬見えてからツアーへ移らないよう、最初の画面の前に読んでおく。
  await preloadWorkspace(container);
  runApp(UncontrolledProviderScope(container: container, child: const _Root()));
}

class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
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
