import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:typle_core/typle_core.dart';

import '../../design/typle_colors.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/format.dart';
import '../../lists/pack_rows.dart' show labelChips;
import '../practice_controller.dart' show choiceMode;

/// 選べるリストの 1 行：丸いチェックと名前、語数とベスト（Web 版の WordListOptions）。
class ListOptionRow extends StatelessWidget {
  const ListOptionRow({
    super.key,
    required this.list,
    required this.selected,
    required this.onTap,
    this.mode = PracticeMode.normal,
  });

  final WordList list;
  final bool selected;
  final VoidCallback onTap;

  /// このリストを練習するときのモード。ベストはそのモードのもの。
  final PracticeMode mode;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final best = listBest(list, mode);
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(TypleRadius.lg),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? c.muted : null,
            borderRadius: BorderRadius.circular(TypleRadius.lg),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.check_circle : Icons.circle_outlined,
                size: 18,
                color: selected ? c.primary : c.border,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      list.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: c.foreground,
                      ),
                    ),
                    Text(
                      best == null
                          ? l.practiceOptionsNoRecord(list.words.length)
                          : l.practiceOptionsWithBest(
                              list.words.length,
                              formatSeconds(best.time),
                            ),
                      style: TextStyle(fontSize: 12, color: c.mutedForeground),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// リストの名前を、読み上げなどの文字で（Web 版の usePracticeName）。パックの中なら「パック › レベル」。
String practiceNameString(AppLocalizations l, WordList list) {
  final pack = list.group;
  return pack == null ? list.name : l.commonPackList(pack, levelName(list));
}

/// リストの名前（Web 版の PracticeName）：パックの中なら「パック › レベル」で、パックの名前は淡くする。
class PracticeNameText extends StatelessWidget {
  const PracticeNameText({
    super.key,
    required this.list,
    this.style,
    this.maxLines,
  });

  final WordList list;
  final TextStyle? style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final pack = list.group;
    if (pack == null) {
      return Text(
        list.name,
        style: style,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
      );
    }
    // 区切りと語順は文言から取り、名前をその場所に戻す。
    final parts = l.commonPackList('\u0001', '\u0002').split('\u0001');
    final level = levelName(list);
    return Text.rich(
      TextSpan(
        children: [
          for (final (i, part) in parts.indexed) ...[
            if (i > 0)
              TextSpan(
                text: pack,
                style: TextStyle(
                  fontWeight: FontWeight.w400,
                  color: c.mutedForeground,
                ),
              ),
            TextSpan(text: part.replaceAll('\u0002', level)),
          ],
        ],
      ),
      style: style,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }
}

/// リストの語数と、[mode] のベスト（なければ記録なし）。
String optionSummary(AppLocalizations l, WordList list, PracticeMode mode) {
  final best = listBest(list, mode);
  return best == null
      ? l.practiceOptionsNoRecord(list.words.length)
      : l.practiceOptionsWithBest(list.words.length, formatSeconds(best.time));
}

/// 選ぶリストを 1 つのカテゴリに絞る（Web 版の CategorySelect）：null はすべて、"" はカテゴリなし。
/// どのパックにもカテゴリがないあいだは出さない。
class CategorySelect extends StatelessWidget {
  const CategorySelect({
    super.key,
    required this.labels,
    required this.value,
    required this.onChanged,
    this.height = 36,
  });

  final Labels labels;
  final String? value;
  final ValueChanged<String?> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final value = this.value;
    if (labels.categories.isEmpty && value == null) {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final text = value == null
        ? l.wordListsFilterAllCategories
        : value.isEmpty
        ? l.wordListsFilterNoCategory
        : value;
    // null（すべて）を PopupMenuButton の値にできないので、選択肢は文字列の印で表す。
    const all = '\u0000all';
    final stale =
        value != null &&
        value.isNotEmpty &&
        !labels.categories.any((item) => item.name == value);
    return Semantics(
      label: l.wordListsFilterCategoryCurrent(text),
      button: true,
      excludeSemantics: true,
      child: PopupMenuButton<String>(
        tooltip: l.wordListsFilterCategory,
        onSelected: (picked) => onChanged(picked == all ? null : picked),
        itemBuilder: (context) => [
          CheckedPopupMenuItem(
            key: const Key('category-all'),
            value: all,
            checked: value == null,
            child: Text(l.wordListsFilterAllCategories),
          ),
          for (final item in labels.categories)
            CheckedPopupMenuItem(
              key: Key('category-${item.name}'),
              value: item.name,
              checked: value == item.name,
              child: Text(l.wordListsFilterOption(item.name, item.count)),
            ),
          if (stale)
            CheckedPopupMenuItem(
              key: Key('category-$value'),
              value: value,
              checked: true,
              child: Text(value),
            ),
          if (labels.uncategorized > 0)
            CheckedPopupMenuItem(
              key: const Key('category-none'),
              value: '',
              checked: value == '',
              child: Text(
                l.wordListsFilterOption(
                  l.wordListsFilterNoCategory,
                  labels.uncategorized,
                ),
              ),
            ),
        ],
        child: Container(
          constraints: BoxConstraints(minHeight: height),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(TypleRadius.lg),
            border: Border.all(
              color: value != null ? c.primary.withValues(alpha: 0.6) : c.input,
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.folder_outlined, size: 14, color: c.mutedForeground),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, color: c.foreground),
                ),
              ),
              Icon(Icons.expand_more, size: 16, color: c.mutedForeground),
            ],
          ),
        ),
      ),
    );
  }
}

/// 選ぶリストのパック（Web 版の WordListOptions）。渡された順に並べる。1 リストのパックはそのリストの
/// 選択肢、複数リストのパックは 1 つの選択肢で、開くとレベルで選ぶ（レベルのあるリストが先）。[query] はパックを
/// 見つけた検索で、パックの中のリストで見つけたときは、開いてどれかを見せる。
class WordListOptions extends StatelessWidget {
  const WordListOptions({
    super.key,
    required this.packs,
    required this.selectedId,
    required this.onSelect,
    this.query = '',
    this.modeOf = _normal,
    this.selectedKey,
  });

  final List<PackOverview> packs;
  final String? selectedId;
  final String query;
  final void Function(String id) onSelect;

  /// そのリストを練習するときのモード。ベストはそのモードのもの。
  final PracticeMode Function(WordList list) modeOf;

  /// 選んでいるリストの選択肢に付けるキー。そこまで動かすのに使う。
  final GlobalKey? selectedKey;

  static PracticeMode _normal(WordList list) => PracticeMode.normal;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in packs) ...[
          ?_option(item),
          const SizedBox(height: 4),
        ],
      ],
    );
  }

  Widget? _option(PackOverview item) {
    final lists = packChoices(item);
    if (lists.length >= 2) {
      final current = _find(lists, selectedId);
      // 別のところでリストを選ぶと、そのリストからパックを始め直す。
      return _PackOption(
        key: ValueKey('${item.pack.id}:${current?.id ?? ''}'),
        item: item,
        lists: lists,
        selectedId: selectedId,
        matches: matchingListIds(item, query),
        modeOf: modeOf,
        selectedKey: selectedKey,
        onSelect: onSelect,
      );
    }
    final list = lists.firstOrNull;
    if (list == null) {
      return null;
    }
    final selected = list.id == selectedId;
    final option = _ListOption(
      key: ValueKey('option-${list.id}'),
      item: item,
      list: list,
      selected: selected,
      mode: modeOf(list),
      onTap: () => onSelect(list.id),
    );
    return selected && selectedKey != null
        ? KeyedSubtree(key: selectedKey, child: option)
        : option;
  }
}

/// [lists] のうち id が [id] のリスト。
WordList? _find(List<WordList> lists, String? id) {
  for (final list in lists) {
    if (list.id == id) return list;
  }
  return null;
}

/// 選択肢の左の丸い印。選んでいればチェック。
class _OptionRadio extends StatelessWidget {
  const _OptionRadio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? c.primary : null,
        border: Border.all(color: selected ? c.primary : c.border, width: 2),
      ),
      child: selected
          ? Icon(Icons.check, size: 10, color: c.primaryForeground)
          : null,
    );
  }
}

/// パックの category と tags。なければ何も出さない。
class _OptionLabels extends StatelessWidget {
  const _OptionLabels({required this.item});

  final PackOverview item;

  @override
  Widget build(BuildContext context) {
    final chips = labelChips(
      context,
      category: item.pack.category,
      tags: item.pack.tags,
    );
    if (chips.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Wrap(spacing: 4, runSpacing: 4, children: chips),
    );
  }
}

/// 選択肢の行の形：角の丸い面で、選んでいれば色を付ける。
class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.highlighted,
    required this.onTap,
    required this.child,
  });

  final bool highlighted;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(TypleRadius.lg),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: highlighted ? c.muted : null,
            borderRadius: BorderRadius.circular(TypleRadius.lg),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// 1 リストのパックの選択肢。
class _ListOption extends StatelessWidget {
  const _ListOption({
    super.key,
    required this.item,
    required this.list,
    required this.selected,
    required this.mode,
    required this.onTap,
  });

  final PackOverview item;
  final WordList list;
  final bool selected;
  final PracticeMode mode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final name = practiceNameString(l, list);
    final summary = optionSummary(l, list, mode);
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: selected
          ? l.practiceOptionsSelected(name)
          : l.practiceOptionsSelect(name),
      value: summary,
      excludeSemantics: true,
      onTap: onTap,
      child: _OptionRow(
        highlighted: selected,
        onTap: onTap,
        child: Row(
          children: [
            _OptionRadio(selected: selected),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PracticeNameText(
                    list: list,
                    maxLines: 2,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: c.foreground,
                    ),
                  ),
                  _OptionLabels(item: item),
                  const SizedBox(height: 2),
                  Text(
                    summary,
                    style: TextStyle(fontSize: 12, color: c.mutedForeground),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 複数リストのパックの選択肢（Web 版の PackOption）：選んだリストを含むか、検索が中のリストを見つけたときは
/// 開いて始まる。リストのレベルは 1 つまでなので、1 回で選べる。
class _PackOption extends StatefulWidget {
  const _PackOption({
    super.key,
    required this.item,
    required this.lists,
    required this.selectedId,
    required this.matches,
    required this.modeOf,
    required this.selectedKey,
    required this.onSelect,
  });

  final PackOverview item;
  final List<WordList> lists;
  final String? selectedId;

  /// 検索が名前か単語で見つけたリスト。
  final List<String> matches;
  final PracticeMode Function(WordList list) modeOf;
  final GlobalKey? selectedKey;
  final void Function(String id) onSelect;

  @override
  State<_PackOption> createState() => _PackOptionState();
}

class _PackOptionState extends State<_PackOption> {
  bool? _open;

  @override
  void didUpdateWidget(_PackOption oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.matches.isNotEmpty &&
        !listEquals(oldWidget.matches, widget.matches)) {
      _open = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final pack = widget.item.pack;
    final current = _find(widget.lists, widget.selectedId);
    final anyLevels = widget.lists.any(
      (list) => (list.levels ?? const <String>[]).isNotEmpty,
    );
    final open = _open ?? (current != null || widget.matches.isNotEmpty);
    final summary = current != null
        ? l.practiceOptionsGroupSelected(
            levelName(current),
            optionSummary(l, current, widget.modeOf(current)),
          )
        : anyLevels
        ? l.practiceOptionsGroupLists(widget.lists.length)
        : l.practiceOptionsGroupListsPlain(widget.lists.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          key: Key('pack-option-${pack.id}'),
          container: true,
          button: true,
          expanded: open,
          label: pack.name,
          value: summary,
          hint: anyLevels
              ? l.practiceOptionsLevels(pack.name)
              : l.practiceOptionsListsOf(pack.name),
          excludeSemantics: true,
          onTap: () => setState(() => _open = !open),
          child: _OptionRow(
            highlighted: current != null,
            onTap: () => setState(() => _open = !open),
            child: Row(
              children: [
                _OptionRadio(selected: current != null),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pack.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: c.foreground,
                        ),
                      ),
                      _OptionLabels(item: widget.item),
                      const SizedBox(height: 2),
                      Text(
                        summary,
                        style: TextStyle(
                          fontSize: 12,
                          color: c.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedRotation(
                  turns: open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: Icon(
                    Icons.expand_more,
                    size: 16,
                    color: c.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (open)
          Padding(
            padding: const EdgeInsets.fromLTRB(34, 4, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final list in widget.lists) ...[
                  _level(context, list),
                  const SizedBox(height: 2),
                ],
                if (current == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      anyLevels
                          ? l.practiceOptionsChooseLevel
                          : l.practiceOptionsChooseList,
                      style: TextStyle(fontSize: 12, color: c.mutedForeground),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _level(BuildContext context, WordList list) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final pressed = list.id == widget.selectedId;
    // 検索が見つけたリストへの選択肢には印を付ける。
    final match = widget.matches.contains(list.id);
    final summary = optionSummary(l, list, widget.modeOf(list));
    final color = pressed
        ? c.primaryForeground
        : match
        ? c.primary
        : c.foreground;
    final level = Semantics(
      key: Key('level-${list.id}'),
      container: true,
      button: true,
      selected: pressed,
      label: levelName(list),
      value: match ? '$summary, ${l.practiceOptionsMatch}' : summary,
      excludeSemantics: true,
      onTap: () => widget.onSelect(list.id),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(TypleRadius.md),
          onTap: () => widget.onSelect(list.id),
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: pressed
                  ? c.primary
                  : match
                  ? c.primary.withValues(alpha: 0.1)
                  : null,
              borderRadius: BorderRadius.circular(TypleRadius.md),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    levelName(list),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: match && !pressed
                          ? FontWeight.w500
                          : FontWeight.w400,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  summary,
                  style: TextStyle(
                    fontSize: 12,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: pressed
                        ? c.primaryForeground.withValues(alpha: 0.8)
                        : c.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return pressed && widget.selectedKey != null
        ? KeyedSubtree(key: widget.selectedKey, child: level)
        : level;
  }
}

/// パックとレベルからリストを選ぶ欄の中身：見出し・閉じる・検索・カテゴリ・候補（Web 版の
/// 「単語リストを選ぶ」）。カテゴリは [category] から始め、変えるたびに [onCategory] で知らせる（単語一覧では
/// 横の欄と同じものを使う）。検索はこの欄だけのもの。
class ListPickerSheet extends StatefulWidget {
  const ListPickerSheet({
    super.key,
    required this.packs,
    required this.labels,
    required this.selectedId,
    required this.onSelect,
    required this.title,
    required this.description,
    required this.filterHint,
    this.modeOf = WordListOptions._normal,
    this.category,
    this.onCategory,
    this.bottomSheet = false,
  });

  /// 並べるパック（最近練習した順など、並べる順で）。
  final List<PackOverview> packs;
  final Labels labels;
  final String? selectedId;
  final void Function(String id) onSelect;
  final String title;
  final String description;
  final String filterHint;
  final PracticeMode Function(WordList list) modeOf;
  final String? category;
  final ValueChanged<String?>? onCategory;

  /// 画面の下から出すシートか（違えばダイアログ）。
  final bool bottomSheet;

  @override
  State<ListPickerSheet> createState() => _ListPickerSheetState();
}

class _ListPickerSheetState extends State<ListPickerSheet> {
  final _query = TextEditingController();
  final _selectedKey = GlobalKey();
  late String? _category = widget.category;

  @override
  void initState() {
    super.initState();
    // 選んでいるリストを見えるところに出す。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _selectedKey.currentContext;
      if (mounted && target != null) {
        Scrollable.ensureVisible(target, alignment: 0.5);
      }
    });
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _setCategory(String? value) {
    setState(() => _category = value);
    widget.onCategory?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final shown = matchingPacks(
      widget.packs,
      category: _category,
      query: _query.text,
    );
    final content = Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.description,
                      style: TextStyle(fontSize: 14, color: c.mutedForeground),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('picker-close'),
                tooltip: l.commonClose,
                icon: const Icon(Icons.close, size: 18),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('picker-filter'),
            controller: _query,
            decoration: InputDecoration(
              hintText: widget.filterHint,
              prefixIcon: const Icon(Icons.search, size: 18),
              isDense: true,
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (widget.labels.categories.isNotEmpty || _category != null) ...[
            const SizedBox(height: 12),
            CategorySelect(
              key: const Key('picker-category'),
              labels: widget.labels,
              value: _category,
              onChanged: _setCategory,
              height: 40,
            ),
          ],
          const SizedBox(height: 12),
          Flexible(
            child: Semantics(
              label: l.wordListsWordsCandidates,
              child: SingleChildScrollView(
                child: shown.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          l.practicePickerNoMatch,
                          style: TextStyle(
                            fontSize: 14,
                            color: c.mutedForeground,
                          ),
                        ),
                      )
                    : WordListOptions(
                        packs: shown,
                        selectedId: widget.selectedId,
                        query: _query.text,
                        modeOf: widget.modeOf,
                        selectedKey: _selectedKey,
                        onSelect: widget.onSelect,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
    if (widget.bottomSheet) {
      // 下のシートはキーボードを避けないので、中身をキーボードの上に持ち上げ、高さも残りに収める。
      final keyboard = MediaQuery.viewInsetsOf(context).bottom;
      final height = MediaQuery.sizeOf(context).height;
      return Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        // キーボードが出ているあいだは、ホームバーの分の下の余白を足さない（キーボードがそこを覆っている）。
        child: SafeArea(
          bottom: keyboard == 0,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: (height - keyboard) * 0.9),
            child: content,
          ),
        ),
      );
    }
    return Dialog(
      backgroundColor: c.card,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TypleRadius.xl),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 448, maxHeight: 600),
        child: content,
      ),
    );
  }
}

/// 練習のリストを、パックとレベルの形で選ぶ（Web 版の「単語リストを選ぶ」）。選んだら閉じてから [onSelect] を
/// 呼ぶ。各リストのベストは、そのリストを練習するときのモード（Handwriting・思い出して打つ）のもの。
Future<void> showListPicker(
  BuildContext context, {
  required Library library,
  required String? selectedId,
  required void Function(String id) onSelect,
  bool writing = false,
  bool recall = false,
}) => showDialog<void>(
  context: context,
  builder: (context) {
    final l = AppLocalizations.of(context);
    return ListPickerSheet(
      packs: packsByRecentPractice(packOverviews(library)),
      labels: packLabels(
        library.packs,
        locale: Localizations.localeOf(context).languageCode,
      ),
      selectedId: selectedId,
      title: l.practicePickerTitle,
      description: l.practicePickerDescription,
      // 案内は Web 版の practice.picker.filter（英語は単語一覧の欄と句読点が違う）。当たるのはパック名・リスト名・グループ・カテゴリ・タグ・単語
      // （matchingPacks）で、Web 版も案内より広く当たる。
      filterHint: l.practicePickerFilter,
      modeOf: (list) => choiceMode(list, writing: writing, recall: recall),
      onSelect: (id) {
        Navigator.of(context).pop();
        onSelect(id);
      },
    );
  },
);
