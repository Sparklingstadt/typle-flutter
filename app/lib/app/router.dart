import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart' show PracticeMode;

import '../devices/devices_page.dart';
import '../lists/list_editor_page.dart';
import '../lists/lists_page.dart';
import '../practice/practice_page.dart';
import '../records/rankings_page.dart';
import '../records/records_page.dart';
import '../settings/general_page.dart';
import '../shell/shell_scaffold.dart';

/// 画面の道筋。枝の並びは [ShellScaffold] と `nav_list.dart` の `NavDestination.branch` に合わせる。
GoRouter createRouter({String initialLocation = '/practice'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => ShellScaffold(shell: shell),
        branches: [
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
        ],
      ),
    ],
  );
}
