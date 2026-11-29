import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../design/widgets/page_layout.dart';
import '../l10n/app_localizations.dart';
import '../practice/practice_page.dart';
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
                builder: (context, state) =>
                    _placeholder('lists', (l) => l.navLinksEdit),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) =>
                        _placeholder('lists', (l) => l.navLinksCreate),
                  ),
                  GoRoute(
                    path: ':id/edit',
                    builder: (context, state) =>
                        _placeholder('lists', (l) => l.navLinksEdit),
                  ),
                ],
              ),
            ],
          ),
          _branch('/records', 'records', (l) => l.navLinksRecords),
          // クエリ `list`・`mode` は Task 9 で読む。
          _branch('/rankings', 'rankings', (l) => l.navLinksRankings),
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
