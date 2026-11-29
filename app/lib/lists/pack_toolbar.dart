import 'package:flutter/material.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';

/// これより狭いと、件数を検索の下に置く。
const _countBeside = 560.0;

/// 並び順の名前。
String listOrderLabel(AppLocalizations l, ListOrder order) => switch (order) {
  ListOrder.added => l.wordListsOrderAdded,
  ListOrder.practiced => l.wordListsOrderPracticed,
  ListOrder.name => l.wordListsOrderName,
  ListOrder.words => l.wordListsOrderWords,
};

/// パックの上の検索・カテゴリとタグの絞り込み・並び順・件数（Swift 版の `PackToolbar`）。
class PackToolbar extends StatelessWidget {
  const PackToolbar({
    super.key,
    required this.query,
    required this.onQuery,
    required this.filter,
    required this.onFilter,
    required this.order,
    required this.onOrder,
    required this.labels,
    required this.shownCount,
    required this.totalCount,
    required this.narrowed,
  });

  /// 検索欄の文字。外から消せるように、欄はこの値に合わせる。
  final TextEditingController query;
  final ValueChanged<String> onQuery;
  final ListFilter filter;
  final ValueChanged<ListFilter> onFilter;
  final ListOrder order;
  final ValueChanged<ListOrder> onOrder;
  final Labels labels;
  final int shownCount;
  final int totalCount;
  final bool narrowed;

  /// 選んだタグは、どのパックも持たなくなってもメニューに残し、外せるようにする。
  List<LabelCount> get _tags => [
    ...labels.tags,
    for (final tag in filter.tags)
      if (!labels.tags.any((t) => nameKey(t.name) == nameKey(tag)))
        LabelCount(name: tag, count: 0),
  ];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final tags = _tags;
    return LayoutBuilder(
      builder: (context, constraints) {
        final search = SizedBox(
          width: constraints.maxWidth < 300 ? constraints.maxWidth : 300,
          child: TextField(
            key: const Key('packs-search'),
            controller: query,
            onChanged: onQuery,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: l.wordListsManagerSearch,
              prefixIcon: const Icon(Icons.search, size: 18),
              isDense: true,
              filled: true,
              fillColor: c.card,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(TypleRadius.lg),
                borderSide: BorderSide(color: c.input),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(TypleRadius.lg),
                borderSide: BorderSide(color: c.input),
              ),
            ),
          ),
        );
        final controls = Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            search,
            if (labels.categories.isNotEmpty || filter.category != null)
              _categoryMenu(context, l),
            if (tags.isNotEmpty) _tagMenu(context, l, tags),
            _orderMenu(context, l),
            if (filter.isFiltered)
              TypleButton(
                key: const Key('packs-filter-clear'),
                variant: TypleButtonVariant.ghost,
                onPressed: () => onFilter(const ListFilter()),
                child: Text(
                  l.wordListsFilterClear,
                  style: TextStyle(color: c.mutedForeground),
                ),
              ),
          ],
        );
        final count = Text(
          narrowed
              ? l.wordListsManagerCountFiltered(shownCount, totalCount)
              : l.wordListsManagerCount(totalCount),
          key: const Key('packs-count'),
          style: TextStyle(fontSize: 14, color: c.mutedForeground),
        );
        // 狭いと、件数は検索と絞り込みの下の行に置く。
        if (constraints.maxWidth < _countBeside) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [controls, const SizedBox(height: 8), count],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: controls),
            const SizedBox(width: 8),
            Padding(padding: const EdgeInsets.only(top: 10), child: count),
          ],
        );
      },
    );
  }

  String _categoryText(AppLocalizations l) {
    final category = filter.category;
    if (category == null) {
      return l.wordListsFilterAllCategories;
    }
    return category.isEmpty ? l.wordListsFilterNoCategory : category;
  }

  Widget _categoryMenu(BuildContext context, AppLocalizations l) {
    final text = _categoryText(l);
    // null（すべて）を PopupMenuButton の値にできないので、選択肢は文字列の印で表す。
    const all = '\u0000all';
    return Semantics(
      label: l.wordListsFilterCategoryCurrent(text),
      button: true,
      child: PopupMenuButton<String>(
        key: const Key('packs-category'),
        tooltip: l.wordListsFilterCategory,
        onSelected: (value) => onFilter(
          ListFilter(category: value == all ? null : value, tags: filter.tags),
        ),
        itemBuilder: (context) => [
          CheckedPopupMenuItem(
            key: const Key('category-all'),
            value: all,
            checked: filter.category == null,
            child: Text(l.wordListsFilterAllCategories),
          ),
          for (final item in labels.categories)
            CheckedPopupMenuItem(
              key: Key('category-${item.name}'),
              value: item.name,
              checked: filter.category == item.name,
              child: Text(l.wordListsFilterOption(item.name, item.count)),
            ),
          if (labels.uncategorized > 0)
            CheckedPopupMenuItem(
              key: const Key('category-none'),
              value: '',
              checked: filter.category == '',
              child: Text(
                l.wordListsFilterOption(
                  l.wordListsFilterNoCategory,
                  labels.uncategorized,
                ),
              ),
            ),
        ],
        child: _Trigger(
          icon: Icons.folder_outlined,
          text: text,
          active: filter.category != null,
        ),
      ),
    );
  }

  Widget _tagMenu(
    BuildContext context,
    AppLocalizations l,
    List<LabelCount> tags,
  ) {
    final text = filter.tags.isEmpty
        ? l.wordListsFilterAllTags
        : filter.tags.join(l.wordListsFilterSeparator);
    // 区切りの下の「タグの選択を解除」の印。タグの名前と重ならない。
    const clear = '\u0000clear';
    bool checked(String name) =>
        filter.tags.any((t) => nameKey(t) == nameKey(name));
    return Semantics(
      label: filter.tags.isEmpty
          ? l.wordListsFilterAllTags
          : l.wordListsFilterTagsCurrent(text),
      button: true,
      child: PopupMenuButton<String>(
        key: const Key('packs-tags'),
        tooltip: l.wordListsFilterTagsHint,
        onSelected: (value) {
          if (value == clear) {
            onFilter(ListFilter(category: filter.category));
          } else if (checked(value)) {
            onFilter(
              ListFilter(
                category: filter.category,
                tags: [
                  for (final t in filter.tags)
                    if (nameKey(t) != nameKey(value)) t,
                ],
              ),
            );
          } else {
            onFilter(
              ListFilter(
                category: filter.category,
                tags: [...filter.tags, value],
              ),
            );
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem<String>(
            enabled: false,
            height: 32,
            child: Text(
              l.wordListsFilterTagsHint,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          for (final tag in tags)
            CheckedPopupMenuItem(
              key: Key('tag-${tag.name}'),
              value: tag.name,
              checked: checked(tag.name),
              child: Text(l.wordListsFilterOption(tag.name, tag.count)),
            ),
          if (filter.tags.isNotEmpty) ...[
            const PopupMenuDivider(),
            PopupMenuItem(
              key: const Key('tags-clear'),
              value: clear,
              child: Text(l.wordListsFilterClearTags),
            ),
          ],
        ],
        child: _Trigger(
          icon: Icons.sell_outlined,
          text: text,
          active: filter.tags.isNotEmpty,
        ),
      ),
    );
  }

  Widget _orderMenu(BuildContext context, AppLocalizations l) {
    final c = TypleColors.of(context);
    return Semantics(
      label: l.wordListsOrderCurrent(listOrderLabel(l, order)),
      button: true,
      // 中の文字だけを読み上げから外す。PopupMenuButton のタップの動作は残す（読み上げのダブルタップで開く）。
      child: PopupMenuButton<ListOrder>(
        key: const Key('packs-order'),
        tooltip: l.wordListsOrderLabel,
        initialValue: order,
        onSelected: onOrder,
        itemBuilder: (context) => [
          for (final o in ListOrder.values)
            CheckedPopupMenuItem(
              key: Key('order-${o.value}'),
              value: o,
              checked: o == order,
              child: Text(listOrderLabel(l, o)),
            ),
        ],
        child: ExcludeSemantics(
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(TypleRadius.lg),
              border: Border.all(color: c.input),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l.wordListsOrderLabel,
                  style: TextStyle(fontSize: 14, color: c.mutedForeground),
                ),
                const SizedBox(width: 6),
                Text(
                  listOrderLabel(l, order),
                  style: TextStyle(fontSize: 14, color: c.foreground),
                ),
                const SizedBox(width: 6),
                Icon(Icons.expand_more, size: 16, color: c.mutedForeground),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 絞り込みのメニューを開くボタン：印・今の選択・下向きの矢印。選んでいると縁が色付きになる。
class _Trigger extends StatelessWidget {
  const _Trigger({
    required this.icon,
    required this.text,
    required this.active,
  });

  final IconData icon;
  final String text;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Container(
      constraints: const BoxConstraints(maxWidth: 240, minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(TypleRadius.lg),
        border: Border.all(
          color: active ? c.primary.withValues(alpha: 0.6) : c.input,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: c.mutedForeground),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 14, color: c.foreground),
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.expand_more, size: 16, color: c.mutedForeground),
        ],
      ),
    );
  }
}
