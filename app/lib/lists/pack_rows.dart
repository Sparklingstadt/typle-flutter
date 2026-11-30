import 'package:flutter/material.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../l10n/format.dart';

/// 行の右の数字（語数と練習）を、この幅より狭いと名前の下に回す。
const _rowWrapBelow = 640.0;

/// 何回練習して最後はいつか（「練習 3回 · 最終 今日」）。まだなら「まだ練習していません」（Swift 版の `practiceText`）。
String practiceText(
  AppLocalizations l, {
  required int count,
  required double? lastPracticed,
}) {
  if (lastPracticed == null) {
    return l.wordListsRowNotPracticed;
  }
  return l.wordListsRowPracticed(
    count,
    formatDay(
      l,
      DateTime.fromMillisecondsSinceEpoch(lastPracticed.toInt(), isUtc: true),
    ),
  );
}

/// 保存したあとに指す行：しばらく緑にして、消えるときはゆっくり戻す（Swift 版の `rowHighlight`）。
class RowHighlight extends StatelessWidget {
  const RowHighlight({super.key, required this.on, required this.child});

  final bool on;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return AnimatedContainer(
      duration: on ? Duration.zero : const Duration(milliseconds: 700),
      curve: Curves.easeOut,
      color: on ? c.successSoft : c.successSoft.withValues(alpha: 0),
      child: child,
    );
  }
}

/// パックの名前のあとの category と tags（Swift 版の `LabelChips`）。なければ何も出さない。
List<Widget> labelChips(
  BuildContext context, {
  String? category,
  List<String>? tags,
}) {
  final l = AppLocalizations.of(context);
  final c = TypleColors.of(context);
  return [
    if (category != null && category.isNotEmpty)
      Semantics(
        label: '${l.wordListsLabelsCategory}: $category',
        excludeSemantics: true,
        child: Container(
          height: 20,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: c.muted,
            borderRadius: BorderRadius.circular(TypleRadius.sm),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.folder_outlined, size: 11),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    for (final tag in tags ?? const <String>[])
      Semantics(
        label: '${l.wordListsLabelsTag}: $tag',
        excludeSemantics: true,
        child: Container(
          height: 20,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: c.border),
          ),
          child: Align(
            widthFactor: 1,
            child: Text(
              '#$tag',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: c.mutedForeground),
            ),
          ),
        ),
      ),
  ];
}

/// 文字の入った小さな印（フォローしたパックの「公式」など。Swift 版の `TextBadge`）。
class TextBadge extends StatelessWidget {
  const TextBadge(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: c.muted,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Align(
        widthFactor: 1,
        child: Text(
          text,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}

/// 行の右の 2 段：語数と、練習の回数と最後の日。
class _RowStats extends StatelessWidget {
  const _RowStats({required this.wordCount, required this.usage});

  final String wordCount;
  final String usage;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          wordCount,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history, size: 12, color: c.mutedForeground),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                usage,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: c.mutedForeground),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 名前の側・数字・操作を、広ければ 1 行に、狭ければ数字と操作を下の段に並べる。
class _RowLayout extends StatelessWidget {
  const _RowLayout({
    required this.title,
    required this.stats,
    required this.actions,
  });

  final Widget title;
  final Widget stats;
  final Widget actions;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= _rowWrapBelow) {
          return Row(
            children: [
              Expanded(child: title),
              const SizedBox(width: 20),
              SizedBox(width: 176, child: stats),
              const SizedBox(width: 8),
              actions,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            title,
            const SizedBox(height: 8),
            // 英語のボタンは長いので、数字と操作が 1 行に入らなければ操作を次の行に回す。
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [stats, actions],
            ),
          ],
        );
      },
    );
  }
}

/// 行のメニューの 1 つ。[onTap] が null なら押せない。
typedef _MenuItem = ({
  Key key,
  String label,
  IconData icon,
  VoidCallback? onTap,
  bool destructive,
});

/// メニューの 1 つを、開いたボタンの画面上の四角（共有シートの出る位置）から作る。null は区切り。
typedef _MenuEntry = _MenuItem? Function(Rect origin);

/// 行の「…」とそのメニュー（Swift 版の `MoreButton`）。続く区切りと端の区切りは出さない。
class _MoreButton extends StatelessWidget {
  const _MoreButton({
    required this.buttonKey,
    required this.label,
    required this.items,
  });

  final Key buttonKey;
  final String label;
  final List<_MenuEntry> Function() items;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Builder(
      builder: (anchor) {
        Rect origin() {
          final box = anchor.findRenderObject() as RenderBox;
          return box.localToGlobal(Offset.zero) & box.size;
        }

        return PopupMenuButton<VoidCallback>(
          key: buttonKey,
          tooltip: label,
          icon: Icon(Icons.more_horiz, size: 18, color: c.mutedForeground),
          onSelected: (action) => action(),
          itemBuilder: (context) {
            final rect = origin();
            final entries = <PopupMenuEntry<VoidCallback>>[];
            for (final make in items()) {
              final item = make(rect);
              if (item == null) {
                if (entries.isNotEmpty && entries.last is! PopupMenuDivider) {
                  entries.add(const PopupMenuDivider());
                }
                continue;
              }
              final color = item.destructive ? c.destructive : null;
              entries.add(
                PopupMenuItem<VoidCallback>(
                  key: item.key,
                  value: item.onTap,
                  enabled: item.onTap != null,
                  child: Row(
                    children: [
                      Icon(item.icon, size: 16, color: color),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(item.label, style: TextStyle(color: color)),
                      ),
                    ],
                  ),
                ),
              );
            }
            if (entries.isNotEmpty && entries.last is PopupMenuDivider) {
              entries.removeLast();
            }
            return entries;
          },
        );
      },
    );
  }
}

/// メニューの 1 つを作る。
_MenuEntry _menuItem(
  Key key,
  String label,
  IconData icon,
  VoidCallback? onTap, {
  bool destructive = false,
}) =>
    (_) => (
      key: key,
      label: label,
      icon: icon,
      onTap: onTap,
      destructive: destructive,
    );

/// 押したボタンの四角を受けるメニューの 1 つ（共有シートを出すもの）。
_MenuEntry _shareMenuItem(
  Key key,
  String label,
  IconData icon,
  void Function(Rect origin) onTap,
) =>
    (origin) => (
      key: key,
      label: label,
      icon: icon,
      onTap: () => onTap(origin),
      destructive: false,
    );

/// 区切り。
_MenuEntry _menuDivider() =>
    (_) => null;

/// パックを 1 行にして、開くと中のリストを見せる（Swift 版の `PackRowView`）。「練習」は最後に練習したリスト、
/// なければ最初のリストで始める。[onAddList] と [onCopy] は、もうリストを保存できないとき null。
class PackRow extends StatelessWidget {
  const PackRow({
    super.key,
    required this.item,
    required this.open,
    required this.highlight,
    required this.disabled,
    required this.followed,
    required this.onToggle,
    required this.onPractice,
    required this.onEditPack,
    required this.onAddList,
    required this.onCopy,
    required this.onExport,
    required this.onDelete,
    required this.lists,
  });

  final PackOverview item;
  final bool open;
  final bool highlight;
  final bool disabled;

  /// フォローしている公式パック：編集の操作がなく、削除の代わりにフォロー解除。
  final bool followed;
  final VoidCallback onToggle;
  final void Function(String listId) onPractice;
  final VoidCallback onEditPack;
  final VoidCallback? onAddList;
  final VoidCallback? onCopy;

  /// パックファイルを共有する。書き出せないパックなら null。
  final void Function(Rect origin)? onExport;
  final VoidCallback onDelete;
  final List<Widget> lists;

  String? get _practiceId {
    ListOverview? latest;
    for (final o in item.lists) {
      final t = o.lastPracticed;
      if (t != null && (latest == null || t > latest.lastPracticed!)) {
        latest = o;
      }
    }
    return (latest ?? item.lists.firstOrNull)?.list.id;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final pack = item.pack;
    final practiceId = _practiceId;

    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              header: true,
              expanded: open,
              child: InkWell(
                key: Key('pack-toggle-${pack.id}'),
                onTap: onToggle,
                borderRadius: BorderRadius.circular(TypleRadius.sm),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedRotation(
                      turns: open ? 0.25 : 0,
                      duration: const Duration(milliseconds: 150),
                      child: Icon(
                        Icons.chevron_right,
                        size: 16,
                        color: c.mutedForeground,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        pack.name,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: c.foreground,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ...labelChips(context, category: pack.category, tags: pack.tags),
            if (followed) TextBadge(l.wordListsFollowBadge),
          ],
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.only(left: 20),
          child: Text(
            item.lists.length > 1
                ? '${l.wordListsPackLists(item.lists.length)} · '
                      '${l.wordListsPackPracticed(item.practicedListCount, item.lists.length)}'
                : l.wordListsPackLists(item.lists.length),
            style: TextStyle(fontSize: 14, color: c.mutedForeground),
          ),
        ),
      ],
    );

    final menu = _MoreButton(
      buttonKey: Key('pack-menu-${pack.id}'),
      label: l.wordListsPackMoreFor(pack.name),
      items: () => [
        if (practiceId != null)
          _menuItem(
            const Key('pack-practice'),
            l.wordListsPackPractice,
            Icons.keyboard_outlined,
            () => onPractice(practiceId),
          ),
        if (!followed) ...[
          _menuItem(
            const Key('pack-edit'),
            l.wordListsPackEdit,
            Icons.edit_outlined,
            disabled ? null : onEditPack,
          ),
          if (onAddList case final add?)
            _menuItem(
              const Key('pack-add-list'),
              l.wordListsPackAddList,
              Icons.playlist_add,
              disabled ? null : add,
            ),
        ],
        if (onCopy case final copy?)
          _menuItem(
            const Key('pack-copy'),
            l.wordListsPackCopy,
            Icons.copy_outlined,
            disabled ? null : copy,
          ),
        if (onExport case final export?)
          _shareMenuItem(
            const Key('pack-export'),
            l.wordListsPackExport,
            Icons.ios_share,
            export,
          ),
        _menuDivider(),
        if (followed)
          _menuItem(
            const Key('pack-unfollow'),
            l.wordListsFollowUnfollow,
            Icons.person_remove_outlined,
            disabled ? null : onDelete,
            destructive: true,
          )
        else
          _menuItem(
            const Key('pack-delete'),
            l.wordListsPackDelete,
            Icons.delete_outline,
            disabled ? null : onDelete,
            destructive: true,
          ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RowHighlight(
          key: Key('pack-${pack.id}'),
          on: highlight,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 8, 14),
            child: _RowLayout(
              title: title,
              stats: _RowStats(
                wordCount: l.wordListsPackWordCount(item.wordCount),
                usage: practiceText(
                  l,
                  count: item.practiceCount,
                  lastPracticed: item.lastPracticed,
                ),
              ),
              actions: menu,
            ),
          ),
        ),
        if (open)
          Semantics(
            container: true,
            label: l.wordListsPackListsOf(pack.name),
            child: Padding(
              padding: const EdgeInsets.only(left: 24),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: c.border),
                    left: BorderSide(color: c.border),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, row) in lists.indexed) ...[
                      if (i > 0) Divider(height: 1, color: c.border),
                      row,
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// パックの中の 1 リスト（Swift 版の `ListRowView`）：単語と練習。「練習」と「編集」を前に出し、ほかはメニューに。
/// フォローしたパックのリストは練習と書き出しだけで、編集・複製・削除はしない。
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.item,
    required this.highlight,
    required this.disabled,
    required this.canCopy,
    required this.readOnly,
    required this.onPractice,
    required this.onEdit,
    required this.onRankings,
    required this.onRecords,
    required this.onExport,
    required this.onCopy,
    required this.onDelete,
  });

  final ListOverview item;
  final bool highlight;
  final bool disabled;
  final bool canCopy;
  final bool readOnly;
  final VoidCallback onPractice;
  final VoidCallback onEdit;
  final VoidCallback onRankings;
  final VoidCallback onRecords;
  final void Function(Rect origin) onExport;
  final VoidCallback onCopy;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final list = item.list;
    final words = list.words
        .take(6)
        .map((w) => w.display.trim())
        .join(l.wordListsRowSeparator);
    final rest = list.words.length - 6;

    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          list.name,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 2),
        Semantics(
          label: '${l.wordListsRowExamples} $words',
          excludeSemantics: true,
          child: Text(
            rest > 0 ? l.wordListsRowMore(words, rest) : words,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 14, color: c.mutedForeground),
          ),
        ),
      ],
    );

    // 狭い幅の英語では 1 行に入らないので、ボタンを折り返せるようにする。
    final actions = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 4,
      children: [
        Semantics(
          label: l.wordListsRowPracticeList(list.name),
          button: true,
          excludeSemantics: true,
          onTap: onPractice,
          child: TypleButton(
            key: Key('practice-${list.id}'),
            variant: TypleButtonVariant.ghost,
            onPressed: onPractice,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.keyboard_outlined,
                  size: 16,
                  color: c.mutedForeground,
                ),
                const SizedBox(width: 6),
                Text(
                  l.wordListsRowPractice,
                  style: TextStyle(color: c.mutedForeground),
                ),
              ],
            ),
          ),
        ),
        if (!readOnly) ...[
          const SizedBox(width: 4),
          Semantics(
            label: l.wordListsRowEditList(list.name),
            button: true,
            excludeSemantics: true,
            onTap: disabled ? null : onEdit,
            child: TypleButton(
              key: Key('edit-${list.id}'),
              variant: TypleButtonVariant.outline,
              onPressed: disabled ? null : onEdit,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.edit_outlined, size: 16),
                  const SizedBox(width: 6),
                  Text(l.wordListsRowEdit),
                ],
              ),
            ),
          ),
        ],
        _MoreButton(
          buttonKey: Key('menu-${list.id}'),
          label: l.wordListsRowMoreFor(list.name),
          items: () => [
            if (item.practiceCount > 0) ...[
              _menuItem(
                const Key('list-rankings'),
                l.wordListsRowRankings,
                Icons.emoji_events_outlined,
                onRankings,
              ),
              _menuItem(
                const Key('list-records'),
                '${l.wordListsRowRecords}  '
                '${l.wordListsRowRecordCount(item.practiceCount)}',
                Icons.history,
                onRecords,
              ),
              _menuDivider(),
            ],
            _shareMenuItem(
              const Key('list-export'),
              l.wordListsRowExport,
              Icons.ios_share,
              onExport,
            ),
            if (!readOnly) ...[
              _menuItem(
                const Key('list-copy'),
                l.wordListsRowCopy,
                Icons.copy_outlined,
                disabled || !canCopy ? null : onCopy,
              ),
              _menuDivider(),
              _menuItem(
                const Key('list-delete'),
                l.wordListsRowDelete,
                Icons.delete_outline,
                disabled ? null : onDelete,
                destructive: true,
              ),
            ],
          ],
        ),
      ],
    );

    return RowHighlight(
      key: Key('list-${list.id}'),
      on: highlight,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 8, 14),
        child: _RowLayout(
          title: title,
          stats: _RowStats(
            wordCount: l.wordListsRowWordCount(list.words.length),
            usage: practiceText(
              l,
              count: item.practiceCount,
              lastPracticed: item.lastPracticed,
            ),
          ),
          actions: actions,
        ),
      ),
    );
  }
}
