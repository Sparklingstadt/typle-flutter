import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/badge.dart';
import '../design/widgets/confirm.dart';
import '../design/widgets/page_layout.dart';
import '../design/widgets/status_message.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../l10n/error_text.g.dart';
import '../l10n/format.dart';
import '../platform/file_share.dart';
import '../practice/practice_controller.dart';
import '../records/records_page.dart' show recordsListRequestProvider;
import '../state/providers.dart';

/// 画面の幅がこれより狭いと、行の操作を下の段に回す。
const _rowWrapBelow = 760.0;

/// 単語リストの一覧（Swift 版の `ListsView`）：検索・並び替え・練習・編集・複製・削除。
class ListsPage extends ConsumerStatefulWidget {
  const ListsPage({super.key});

  @override
  ConsumerState<ListsPage> createState() => _ListsPageState();
}

class _ListsPageState extends ConsumerState<ListsPage> {
  String _query = '';
  ListOrder _order = ListOrder.added;
  ({String text, bool failed})? _status;

  /// 共有シートを出しているあいだ。もう一度押しても重ねて共有しない。
  var _exporting = false;

  String _orderLabel(AppLocalizations l, ListOrder order) => switch (order) {
    ListOrder.added => l.wordListsOrderAdded,
    ListOrder.practiced => l.wordListsOrderPracticed,
    ListOrder.name => l.wordListsOrderName,
    ListOrder.words => l.wordListsOrderWords,
  };

  void _practice(String id) {
    ref.read(practiceRequestProvider.notifier).request(id);
    context.go('/practice');
  }

  /// 記録の画面を、このリストで絞って開く（Swift 版の `AppModel.showRecords(listId:)`）。
  void _showRecords(String id) {
    ref.read(recordsListRequestProvider.notifier).request(id);
    context.go('/records');
  }

  Future<void> _run(Future<String> Function() action) async {
    final l = AppLocalizations.of(context);
    String text;
    var failed = false;
    try {
      text = await action();
    } on TypleError catch (e) {
      text = errorText(l, e);
      failed = true;
    }
    if (mounted) {
      setState(() => _status = (text: text, failed: failed));
    }
  }

  Future<void> _duplicate(WordList list) {
    final l = AppLocalizations.of(context);
    return _run(() async {
      final copy = await ref
          .read(workspaceProvider.notifier)
          .duplicateList(
            list.id,
            suffix: (n) =>
                n == 1 ? l.listsCopySuffix : l.listsCopySuffixNumbered(n),
          );
      return l.wordListsPageCreated(copy.name);
    });
  }

  Future<void> _export(WordList list, Rect origin) async {
    if (_exporting) {
      return;
    }
    _exporting = true;
    final l = AppLocalizations.of(context);
    final sharer = ref.read(fileSharerProvider);
    String? text;
    var failed = false;
    try {
      await sharer.shareText(
        fileName: wordFilename(list.name, format: WordFileFormat.csv),
        text: encodeWordCsv(list.words),
        origin: origin,
      );
    } on TypleError catch (e) {
      text = errorText(l, e);
      failed = true;
    } catch (_) {
      // Exception でも Error でも、保存の失敗として出す。
      text = errorText(l, const TypleError('saveFailed'));
      failed = true;
    } finally {
      _exporting = false;
    }
    if (mounted) {
      setState(
        () => _status = text == null ? null : (text: text, failed: failed),
      );
    }
  }

  Future<void> _delete(WordList list) async {
    final l = AppLocalizations.of(context);
    final confirmed = await confirmDestructive(
      context,
      title: l.wordListsDeleteTitle(list.name),
      message: list.records.isEmpty
          ? l.wordListsDeleteListOnly
          : l.wordListsDeleteWithRecords,
      confirmLabel: l.commonDeleteConfirm,
    );
    if (!confirmed || !mounted) {
      return;
    }
    await _run(() async {
      await ref.read(workspaceProvider.notifier).deleteList(list.id);
      return l.wordListsPageDeleted(list.name);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final document = ref.watch(workspaceProvider).value;
    final lists = document?.lists ?? const [];
    // 上限（maxLists）が数えるのは自作のリストだけ。フォローしているパックのリストは数えない（Swift と同じ）。
    final ownCount = document == null ? 0 : ownListCount(document.library);
    final all = listOverviews(lists);
    final items = sortOverviews([
      for (final o in all)
        if (matchesQuery(o.list, _query)) o,
    ], order: _order);

    return TyplePage(
      key: const Key('page-lists'),
      title: l.wordListsPageTitle,
      description: l.wordListsPageDescription,
      children: [
        if (_status case final status?)
          Align(
            alignment: Alignment.centerLeft,
            child: status.failed
                ? StatusMessage.error(status.text)
                : StatusMessage.success(status.text),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    l.wordListsManagerHeading,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                CountBadge('$ownCount / $maxLists'),
                const Spacer(),
                TypleButton(
                  key: const Key('lists-create'),
                  size: TypleButtonSize.lg,
                  onPressed: ownCount >= maxLists
                      ? null
                      : () => context.go('/lists/new'),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add, size: 16),
                      const SizedBox(width: 6),
                      Text(l.wordListsManagerCreate),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 384,
                  child: TextField(
                    key: const Key('lists-search'),
                    onChanged: (v) => setState(() => _query = v),
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      hintText: l.wordListsManagerSearch,
                      prefixIcon: const Icon(Icons.search, size: 18),
                      isDense: true,
                      filled: true,
                      fillColor: c.card,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(TypleRadius.md),
                        borderSide: BorderSide(color: c.input),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(TypleRadius.md),
                        borderSide: BorderSide(color: c.input),
                      ),
                    ),
                  ),
                ),
                PopupMenuButton<ListOrder>(
                  key: const Key('lists-order'),
                  tooltip: l.wordListsOrderLabel,
                  initialValue: _order,
                  onSelected: (o) => setState(() => _order = o),
                  itemBuilder: (context) => [
                    for (final o in ListOrder.values)
                      CheckedPopupMenuItem(
                        key: Key('order-${o.value}'),
                        value: o,
                        checked: o == _order,
                        child: Text(_orderLabel(l, o)),
                      ),
                  ],
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: c.card,
                      borderRadius: BorderRadius.circular(TypleRadius.md),
                      border: Border.all(color: c.input),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l.wordListsOrderLabel,
                          style: TextStyle(
                            fontSize: 14,
                            color: c.mutedForeground,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _orderLabel(l, _order),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.expand_more,
                          size: 16,
                          color: c.mutedForeground,
                        ),
                      ],
                    ),
                  ),
                ),
                Text(
                  _query.isEmpty
                      ? l.wordListsManagerCount(all.length)
                      : l.wordListsManagerCountFiltered(
                          items.length,
                          all.length,
                        ),
                  style: TextStyle(fontSize: 14, color: c.mutedForeground),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (items.isEmpty)
              _Empty(query: _query)
            else
              Container(
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(TypleRadius.xl),
                  border: Border.all(color: c.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final (i, item) in items.indexed) ...[
                      if (i > 0) Divider(height: 1, color: c.border),
                      _ListRow(
                        key: ValueKey(item.id),
                        item: item,
                        full: ownCount >= maxLists,
                        onPractice: () => _practice(item.id),
                        onRecords: () => _showRecords(item.id),
                        onDuplicate: () => _duplicate(item.list),
                        onExport: (origin) => _export(item.list, origin),
                        onDelete: () => _delete(item.list),
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 16),
            Text(
              l.wordListsManagerCsvNote,
              style: TextStyle(fontSize: 12, color: c.mutedForeground),
            ),
          ],
        ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(TypleRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          const IconTile(Icons.format_list_bulleted),
          const SizedBox(height: 12),
          Text(
            query.isEmpty
                ? l.wordListsEmptyTitle
                : l.wordListsManagerNoMatch(query),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          if (query.isEmpty) ...[
            const SizedBox(height: 12),
            Text(
              l.wordListsEmptyDescription,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: c.mutedForeground),
            ),
          ],
        ],
      ),
    );
  }
}

class _ListRow extends StatelessWidget {
  const _ListRow({
    super.key,
    required this.item,
    required this.full,
    required this.onPractice,
    required this.onRecords,
    required this.onDuplicate,
    required this.onExport,
    required this.onDelete,
  });

  final ListOverview item;

  /// リストの数が上限で、複製できない。
  final bool full;
  final VoidCallback onPractice;

  /// 「練習記録を見る」：記録の画面をこのリストで絞って開く。
  final VoidCallback onRecords;
  final VoidCallback onDuplicate;

  /// CSV を共有する。引数は、メニューを開いたボタンの、画面上の四角。
  final void Function(Rect origin) onExport;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final list = item.list;
    final followed = list.isFollowed;
    final preview = list.words
        .take(6)
        .map((w) => w.display.trim())
        .join(l.wordListsRowSeparator);
    final rest = list.words.length - 6;
    final lastPracticed = item.lastPracticed;

    void edit() => context.go('/lists/${list.id}/edit');

    final title = InkWell(
      key: Key('open-${list.id}'),
      onTap: followed ? onPractice : edit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            list.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 3),
          Text(
            rest > 0 ? l.wordListsRowMore(preview, rest) : preview,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 14, color: c.mutedForeground),
          ),
        ],
      ),
    );

    final stats = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.wordListsRowWordCount(list.words.length),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 3),
        Text(
          lastPracticed == null
              ? l.wordListsRowNotPracticed
              : l.wordListsRowPracticed(
                  item.practiceCount,
                  formatDay(
                    l,
                    DateTime.fromMillisecondsSinceEpoch(
                      lastPracticed.toInt(),
                      isUtc: true,
                    ),
                  ),
                ),
          style: TextStyle(fontSize: 12, color: c.mutedForeground),
        ),
      ],
    );

    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: l.wordListsRowPracticeList(list.name),
          child: TypleButton(
            key: Key('practice-${list.id}'),
            variant: TypleButtonVariant.ghost,
            size: TypleButtonSize.icon,
            onPressed: onPractice,
            child: Icon(
              Icons.keyboard_outlined,
              size: 18,
              color: c.mutedForeground,
            ),
          ),
        ),
        const SizedBox(width: 8),
        if (followed)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              l.wordListsRowOfficial,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: c.mutedForeground,
              ),
            ),
          )
        else
          Tooltip(
            message: l.wordListsRowEditList(list.name),
            child: TypleButton(
              key: Key('edit-${list.id}'),
              variant: TypleButtonVariant.outline,
              size: TypleButtonSize.lg,
              onPressed: edit,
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
        Builder(
          builder: (anchor) => PopupMenuButton<String>(
            key: Key('menu-${list.id}'),
            tooltip: l.wordListsRowMoreFor(list.name),
            icon: const Icon(Icons.more_horiz, size: 18),
            onSelected: (value) {
              switch (value) {
                case 'practice':
                  onPractice();
                case 'rankings':
                  context.go(
                    '/rankings?list=${Uri.encodeQueryComponent(list.id)}',
                  );
                case 'records':
                  onRecords();
                case 'export':
                  final box = anchor.findRenderObject() as RenderBox;
                  onExport(box.localToGlobal(Offset.zero) & box.size);
                case 'copy':
                  onDuplicate();
                case 'delete':
                  onDelete();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'practice',
                child: Text(l.wordListsRowPracticeThis),
              ),
              PopupMenuItem(
                value: 'rankings',
                child: Text(l.wordListsRowRankings),
              ),
              PopupMenuItem(
                value: 'records',
                child: Text(l.wordListsRowRecords),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(value: 'export', child: Text(l.wordListsRowExport)),
              PopupMenuItem(
                value: 'copy',
                enabled: !full,
                child: Text(l.wordListsRowCopy),
              ),
              if (!followed) ...[
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(
                    l.wordListsRowDelete,
                    style: TextStyle(color: c.destructive),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= _rowWrapBelow;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
          child: wide
              ? Row(
                  children: [
                    Expanded(child: title),
                    const SizedBox(width: 16),
                    SizedBox(width: 180, child: stats),
                    const SizedBox(width: 16),
                    actions,
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title,
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: stats),
                        actions,
                      ],
                    ),
                  ],
                ),
        );
      },
    );
  }
}
