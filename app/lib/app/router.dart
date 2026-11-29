import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart' show PracticeMode;

import '../design/widgets/page_layout.dart';
import '../l10n/app_localizations.dart';
import '../lists/list_editor_page.dart';
import '../lists/lists_page.dart';
import '../practice/practice_page.dart';
import '../records/rankings_page.dart';
import '../records/records_page.dart';
import '../shell/shell_scaffold.dart';

/// 画面の道筋。枝の並びは [ShellScaffold] と `nav_list.dart` の `NavDestination.branch` に合わせる。
/// 各画面の中身は仮の見出しだけで、Task 7〜10 で置き換える。
GoRouter createRouter() {
  return GoRouter(
    initialLocation: '/practice',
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
          _branch('/devices', 'devices', (l) => l.navLinksDevices),
          _branch('/general', 'general', (l) => l.navLinksGeneral),
        ],
      ),
    ],
  );
}

StatefulShellBranch _branch(
  String path,
  String name,
  String Function(AppLocalizations) title,
) => StatefulShellBranch(
  routes: [
    GoRoute(path: path, builder: (context, state) => _placeholder(name, title)),
  ],
);

Widget _placeholder(String name, String Function(AppLocalizations) title) =>
    Builder(
      builder: (context) => TyplePage(
        key: Key('page-$name'),
        title: title(AppLocalizations.of(context)),
        children: const [],
      ),
    );
