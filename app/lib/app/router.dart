import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart' show PracticeMode;

import '../devices/devices_page.dart';
import '../home/home_page.dart';
import '../lists/list_editor_page.dart';
import '../lists/lists_page.dart';
import '../practice/practice_page.dart';
import '../records/rankings_page.dart';
import '../records/records_page.dart';
import '../settings/general_page.dart';
import '../settings/input_page.dart';
import '../shell/shell_scaffold.dart';
import '../welcome/welcome_page.dart';

/// 画面の道筋。枝の並びは [ShellScaffold] と `nav_list.dart` の `NavDestination.branch` に合わせる。
///
/// [shouldWelcome] が true のあいだ、`/home` と `/practice` は `/welcome`（ツアー）へ移す。値が変わると
/// 今の場所を見直す。ほかの画面へは直接行ける（Swift 版の `AppModel.reload` と同じ）。
GoRouter createRouter({
  String initialLocation = '/home',
  ValueListenable<bool>? shouldWelcome,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: shouldWelcome,
    redirect: (context, state) {
      final path = state.uri.path;
      if ((shouldWelcome?.value ?? false) &&
          (path == '/home' || path == '/practice')) {
        return '/welcome';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomePage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => ShellScaffold(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/practice',
                builder: (context, state) => const PracticePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/lists',
                builder: (context, state) => const ListsPage(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) => const ListEditorPage(),
                  ),
                  GoRoute(
                    path: ':id/edit',
                    builder: (context, state) =>
                        ListEditorPage(listId: state.pathParameters['id']),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/records',
                builder: (context, state) => const RecordsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/rankings',
                // `list` は開くリストの id、`mode` は最初のモード。
                builder: (context, state) => RankingsPage(
                  listId: state.uri.queryParameters['list'],
                  mode: PracticeMode.fromValue(
                    state.uri.queryParameters['mode'] ?? '',
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/devices',
                builder: (context, state) => const DevicesPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/general',
                builder: (context, state) => const GeneralPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/input',
                builder: (context, state) => const InputPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
