import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart' show PracticeMode;

import '../devices/devices_page.dart';
import '../home/home_page.dart';
import '../lists/list_editor_page.dart';
import '../lists/pack_editor_page.dart';
import '../lists/packs_page.dart';
import '../practice/practice_page.dart';
import '../records/rankings_page.dart';
import '../records/records_page.dart';
import '../settings/general_page.dart';
import '../settings/input_page.dart';
import '../shell/placeholder_page.dart';
import '../shell/shell_scaffold.dart';
import '../welcome/welcome_page.dart';

/// 旧 `/lists` 系の道筋を新しい道筋へ移す（残っていたリンクやブックマーク用）。
/// `/lists` → `/edit`、`/lists/new` → `/create`、`/lists/<id>`・`/lists/<id>/edit` → `/edit/list/<id>`。
/// 旧道筋でなければ null。クエリは引き継ぐ。
String? oldListsRedirect(Uri uri) {
  final segments = uri.pathSegments;
  if (segments.isEmpty || segments.first != 'lists') {
    return null;
  }
  final query = uri.hasQuery ? '?${uri.query}' : '';
  if (segments.length == 1) {
    return '/edit$query';
  }
  final id = segments[1];
  if (id == 'new' && segments.length == 2) {
    return '/create$query';
  }
  if (segments.length == 2 || (segments.length == 3 && segments[2] == 'edit')) {
    return '/edit/list/${Uri.encodeComponent(id)}$query';
  }
  return null;
}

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
      return oldListsRedirect(state.uri);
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
          // 単語パック。リストの編集・作成、パックの編集・公式パックもこの枝（Swift 版の navigationItem）。
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/edit',
                builder: (context, state) => PacksPage(
                  highlightPack: state.uri.queryParameters['pack'],
                  highlightList: state.uri.queryParameters['list'],
                ),
                routes: [
                  GoRoute(
                    path: 'list/:id',
                    builder: (context, state) =>
                        ListEditorPage(listId: state.pathParameters['id']),
                  ),
                ],
              ),
              GoRoute(
                path: '/create',
                // パックが変われば、別の下書きとして作り直す。
                builder: (context, state) {
                  final pack = state.uri.queryParameters['pack'];
                  return ListEditorPage(
                    key: ValueKey('create-${pack ?? ''}'),
                    packId: pack,
                  );
                },
              ),
              GoRoute(
                path: '/packs/edit/:id',
                // パックが変われば、別の下書きとして作り直す。
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return PackEditorPage(
                    key: ValueKey('pack-edit-$id'),
                    packId: id,
                  );
                },
              ),
              GoRoute(
                path: '/packs/catalog',
                builder: (context, state) => const PlaceholderPage(
                  pageKey: Key('page-catalog'),
                  title: 'catalog',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/words',
                builder: (context, state) => const PlaceholderPage(
                  pageKey: Key('page-words'),
                  title: 'words',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/packs/create',
                builder: (context, state) => const PackEditorPage(),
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
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/interests',
                builder: (context, state) => const PlaceholderPage(
                  pageKey: Key('page-interests'),
                  title: 'interests',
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
        ],
      ),
    ],
  );
}
