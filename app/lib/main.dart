import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:typle_core/typle_core.dart';

import 'app/bootstrap.dart';
import 'storage/file_workspace_repository.dart';
import 'storage/memory_workspace_repository.dart';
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
      // サンプルのリストは、それぞれ自分のパックに入れる（Library の形）。
      document: WorkspaceDocument.fromLists(
        sampleLists(now: now, weekStart: startOfWeek(now)),
        devices: [sampleDevice],
      ),
    );
  } else {
    repository = await FileWorkspaceRepository.standard();
  }
  runApp(await bootstrap(repository: repository, prefs: prefs));
}
