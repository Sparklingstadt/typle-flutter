import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design/typle_colors.dart';
import '../l10n/app_localizations.dart';
import '../platform/links.dart';

/// サイドバーの項目。[branch] は `createRouter` の枝の番号。
enum NavDestination {
  home('home', 0, Icons.home_outlined),
  practice('practice', 1, Icons.keyboard_outlined),
  packs('packs', 2, Icons.format_list_bulleted),
  words('words', 3, Icons.table_chart_outlined),
  createPack('create-pack', 4, Icons.add),
  records('records', 5, Icons.history),
  rankings('rankings', 6, Icons.emoji_events_outlined),
  general('general', 7, Icons.settings_outlined),
  input('input', 8, Icons.keyboard_alt_outlined),
  interests('interests', 9, Icons.auto_awesome_outlined),
  devices('devices', 10, Icons.computer_outlined);

  const NavDestination(this.id, this.branch, this.icon);

  final String id;
  final int branch;
  final IconData icon;

  String title(AppLocalizations l) => switch (this) {
    home => l.navLinksHome,
    practice => l.navLinksPlay,
    packs => l.navLinksEdit,
    words => l.navLinksWords,
    createPack => l.navLinksCreate,
    records => l.navLinksRecords,
    rankings => l.navLinksRankings,
    devices => l.navLinksDevices,
    general => l.navLinksGeneral,
    input => l.navLinksInput,
    interests => l.navLinksInterests,
  };
}

/// サイドバーとドロワーの中身（Swift 版の `NavList`）。
class NavList extends ConsumerWidget {
  const NavList({
    super.key,
    required this.currentBranch,
    required this.onSelect,
    required this.onNavigate,
  });

  final int currentBranch;
  final void Function(NavDestination) onSelect;

  /// 項目を押したあとに呼ぶ（ドロワーを閉じる）。
  final VoidCallback onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final open = ref.watch(linkOpenerProvider);

    Widget group(String? label, List<NavDestination> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) _GroupLabel(label),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: _Row(
              key: Key('nav-${item.id}'),
              icon: item.icon,
              title: item.title(l),
              current: item.branch == currentBranch,
              onTap: () {
                onSelect(item);
                onNavigate();
              },
            ),
          ),
      ],
    );

    Widget help(String id, IconData icon, String title, String url) => Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: _Row(
        key: Key('help-$id'),
        icon: icon,
        title: title,
        current: false,
        onTap: () {
          open(Uri.parse(url));
          onNavigate();
        },
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        group(null, [NavDestination.home]),
        group(l.navGroupsPractice, [
          NavDestination.practice,
          NavDestination.records,
          NavDestination.rankings,
        ]),
        group(l.navGroupsWordLists, [
          NavDestination.packs,
          NavDestination.words,
          NavDestination.createPack,
        ]),
        group(l.navGroupsSettings, [
          NavDestination.general,
          NavDestination.input,
          NavDestination.interests,
          NavDestination.devices,
        ]),
        const SizedBox(height: 24),
        Divider(color: c.border, height: 1),
        _GroupLabel(l.navHelp),
        help('guide', Icons.menu_book_outlined, l.navLinksGuide, guideUrl),
        help('about', Icons.info_outline, l.navLinksAbout, aboutUrl),
        help('github', Icons.open_in_new, 'GitHub', githubUrl),
      ],
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 4),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: TypleColors.of(context).mutedForeground,
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.icon,
    required this.title,
    required this.current,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Semantics(
      button: true,
      selected: current,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(TypleRadius.md),
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: current ? c.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(TypleRadius.md),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: current ? c.foreground : c.mutedForeground,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: current ? FontWeight.w500 : FontWeight.w400,
                    color: current
                        ? c.foreground
                        : c.foreground.withValues(alpha: 0.8),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
