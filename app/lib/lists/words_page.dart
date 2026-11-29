import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/page_layout.dart';
import '../design/widgets/screen_notice.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../practice/practice_controller.dart';
import '../practice/widgets/list_picker_sheet.dart';
import '../practice/widgets/practice_card.dart';
import '../state/providers.dart';
import 'pack_rows.dart' show labelChips;

/// これより広いと、リストの選択を左に置く（狭いと下のシート。練習の画面と同じ 900）。
const _asideFrom = 900.0;

/// 名前の横に操作を置くのは、見出しの欄がこれより広いとき。狭いと名前の下に回す。
const _actionsBeside = 560.0;

const _maxWidth = 1152.0;

/// 単語一覧（`/words?list=<id>`。Swift 版の `WordsView`）：1 つのリストの単語を表で見る。リストの選択は、
/// 広いと横の欄、狭いと下のシート。[listId] がないか消えていれば、先頭のリストを出す。
class WordsPage extends ConsumerStatefulWidget {
  const WordsPage({super.key, this.listId});

  final String? listId;

  @override
  ConsumerState<WordsPage> createState() => _WordsPageState();
}

class _WordsPageState extends ConsumerState<WordsPage> {
  /// カテゴリは横の欄とシートで共有して、同じ分野のリストを見たままにする（Web 版の useListChoosers）。
  /// 検索はそれぞれで持つ。
  String? _category;
  final _asideQuery = TextEditingController();
  final _asideSelected = GlobalKey();

  /// 横の欄で、選んでいるリストまで動かしたときのリスト。
  String? _shownInAside;

  @override
  void dispose() {
    _asideQuery.dispose();
    super.dispose();
  }

  void _choose(String id) =>
      context.go(Uri(path: '/words', queryParameters: {'list': id}).toString());

  void _practice(String id) {
    ref.read(practiceRequestProvider.notifier).request(id);
    context.go('/practice');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final document = ref.watch(workspaceProvider).value;
    return KeyedSubtree(
      key: const Key('page-words'),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (document == null) {
            return const SizedBox.shrink();
          }
          final lists = document.lists;
          if (lists.isEmpty) {
            return TyplePage(
              title: l.wordListsWordsTitle,
              description: l.wordListsWordsDescription,
              maxWidth: _maxWidth,
              children: const [_NoWords()],
            );
          }
          final requested = _listById(lists, widget.listId);
          final list = requested ?? lists.first;
          final notFound = widget.listId != null && requested == null;
          final wide = constraints.maxWidth >= _asideFrom;
          final card = _card(context, document, list, wide: wide);
          if (!wide) {
            return TyplePage(
              title: l.wordListsWordsTitle,
              description: l.wordListsWordsDescription,
              maxWidth: _maxWidth,
              children: [if (notFound) _notFound(l), card],
            );
          }
          // 単語を動かしても、横の欄はその場に残る（Web 版の sticky な横の欄）。
          final c = TypleColors.of(context);
          return ColoredBox(
            color: c.page,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(32, 32, 32, 0),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PageHeader(
                        title: l.wordListsWordsTitle,
                        description: l.wordListsWordsDescription,
                      ),
                      if (notFound) ...[
                        const SizedBox(height: 24),
                        _notFound(l),
                      ],
                      const SizedBox(height: 24),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 320,
                              child: _aside(context, document, list),
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.only(bottom: 48),
                                child: card,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _notFound(AppLocalizations l) => KeyedSubtree(
    key: const Key('words-not-found'),
    child: ScreenNotice(text: l.wordListsPageNotFound),
  );

  // MARK: リストを選ぶ

  List<PackOverview> _overviews(WorkspaceDocument document) =>
      packsByRecentPractice(packOverviews(document.library));

  Widget _aside(
    BuildContext context,
    WorkspaceDocument document,
    WordList list,
  ) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final labels = packLabels(document.packs);
    final shown = matchingPacks(
      _overviews(document),
      category: _category,
      query: _asideQuery.text,
    );
    // 選んでいるリストを、欄の中で見えるところに出す。
    if (_shownInAside != list.id) {
      _shownInAside = list.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _asideSelected.currentContext;
        if (mounted && target != null) {
          Scrollable.ensureVisible(target, alignment: 0.5);
        }
      });
    }
    return Semantics(
      key: const Key('words-aside'),
      container: true,
      label: l.wordListsWordsLists,
      child: PracticeCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Semantics(
                header: true,
                child: Text(
                  l.wordListsWordsLists,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: c.foreground,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _SearchField(
                fieldKey: const Key('words-filter'),
                controller: _asideQuery,
                hint: l.wordListsWordsFilter,
                onChanged: (_) => setState(() {}),
              ),
            ),
            if (labels.categories.isNotEmpty || _category != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
                child: CategorySelect(
                  key: const Key('words-category'),
                  labels: labels,
                  value: _category,
                  onChanged: (value) => setState(() => _category = value),
                ),
              ),
            const SizedBox(height: 4),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 576),
                child: SingleChildScrollView(
                  child: shown.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          child: _NoMatch(l.wordListsWordsNoMatch),
                        )
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: WordListOptions(
                            packs: shown,
                            selectedId: list.id,
                            query: _asideQuery.text,
                            selectedKey: _asideSelected,
                            onSelect: (id) {
                              _asideQuery.clear();
                              _choose(id);
                            },
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openPicker(WorkspaceDocument document, WordList list) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    return showModalBottomSheet<void>(
      context: context,
      // 画面全体（サイドバーの上）に出す。キーボードは中身が避ける。
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: c.card,
      builder: (sheetContext) => ListPickerSheet(
        key: const Key('words-picker'),
        bottomSheet: true,
        packs: _overviews(document),
        labels: packLabels(document.packs),
        selectedId: list.id,
        title: l.wordListsWordsPickerTitle,
        description: l.wordListsWordsPickerDescription,
        filterHint: l.wordListsWordsFilter,
        category: _category,
        onCategory: (value) => setState(() => _category = value),
        onSelect: (id) {
          Navigator.of(sheetContext).pop();
          _choose(id);
        },
      ),
    );
  }

  // MARK: 単語

  Widget _card(
    BuildContext context,
    WorkspaceDocument document,
    WordList list, {
    required bool wide,
  }) {
    final c = TypleColors.of(context);
    final followed = _packById(document.packs, list.packId)?.isFollowed;
    return PracticeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.border)),
            ),
            // 操作は名前の横に、入らなければ名前の下に置く。
            child: LayoutBuilder(
              builder: (context, constraints) {
                final about = _about(context, list);
                final actions = _actions(
                  context,
                  document,
                  list,
                  wide: wide,
                  followed: followed ?? false,
                );
                if (constraints.maxWidth >= _actionsBeside) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: about),
                      const SizedBox(width: 16),
                      actions,
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [about, const SizedBox(height: 12), actions],
                );
              },
            ),
          ),
          _WordTable(list: list),
        ],
      ),
    );
  }

  Widget _about(BuildContext context, WordList list) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final chips = labelChips(context, category: list.category, tags: list.tags);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: PracticeNameText(
            list: list,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: c.foreground,
            ),
          ),
        ),
        if (chips.isNotEmpty) ...[
          const SizedBox(height: 4),
          Wrap(spacing: 4, runSpacing: 4, children: chips),
        ],
        const SizedBox(height: 4),
        Text(
          l.wordListsWordsWordCount(list.words.length),
          style: TextStyle(fontSize: 14, color: c.mutedForeground),
        ),
      ],
    );
  }

  Widget _actions(
    BuildContext context,
    WorkspaceDocument document,
    WordList list, {
    required bool wide,
    required bool followed,
  }) {
    final l = AppLocalizations.of(context);
    final name = practiceNameString(l, list);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (!wide)
          _action(
            key: const Key('words-switch'),
            label: l.wordListsWordsSwitchList(name),
            icon: Icons.unfold_more,
            text: l.wordListsWordsSwitch,
            variant: TypleButtonVariant.outline,
            onPressed: () => _openPicker(document, list),
          ),
        _action(
          key: const Key('words-practice'),
          label: l.wordListsWordsPracticeList(name),
          icon: Icons.keyboard_outlined,
          text: l.wordListsWordsPractice,
          variant: TypleButtonVariant.primary,
          onPressed: () => _practice(list.id),
        ),
        // フォロー中のリストは編集できないので、「編集」を出さない。
        if (!followed)
          _action(
            key: const Key('words-edit'),
            label: l.wordListsWordsEditList(name),
            icon: Icons.edit_outlined,
            text: l.wordListsWordsEdit,
            variant: TypleButtonVariant.outline,
            onPressed: () =>
                context.go('/edit/list/${Uri.encodeComponent(list.id)}'),
          ),
      ],
    );
  }

  Widget _action({
    required Key key,
    required String label,
    required IconData icon,
    required String text,
    required TypleButtonVariant variant,
    required VoidCallback onPressed,
  }) => Semantics(
    label: label,
    button: true,
    excludeSemantics: true,
    onTap: onPressed,
    child: TypleButton(
      key: key,
      variant: variant,
      size: TypleButtonSize.lg,
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon, size: 16), const SizedBox(width: 6), Text(text)],
      ),
    ),
  );
}

WordList? _listById(List<WordList> lists, String? id) {
  for (final list in lists) {
    if (list.id == id) return list;
  }
  return null;
}

WordPack? _packById(List<WordPack> packs, String? id) {
  for (final pack in packs) {
    if (pack.id == id) return pack;
  }
  return null;
}

/// リストの選択の検索欄。
class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.fieldKey,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(TypleRadius.lg),
      borderSide: BorderSide(color: c.input),
    );
    return TextField(
      key: fieldKey,
      controller: controller,
      onChanged: onChanged,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search, size: 18),
        isDense: true,
        filled: true,
        fillColor: c.card,
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
        border: border,
        enabledBorder: border,
      ),
    );
  }
}

class _NoMatch extends StatelessWidget {
  const _NoMatch(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 14,
      color: TypleColors.of(context).mutedForeground,
    ),
  );
}

/// 番号と、打つ文字（その下に、違えば表示と補足）の 2 列（Web 版の WordTable）。どの幅でも同じ。
class _WordTable extends StatelessWidget {
  const _WordTable({required this.list});

  final WordList list;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final words = list.words;
    return SelectionArea(
      child: Column(
        key: const Key('words-table'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.border)),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 32,
                    child: Semantics(
                      label: l.wordListsWordsNumber,
                      excludeSemantics: true,
                      child: const Text(
                        '#',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l.wordListsEditorInput,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final (index, word) in words.indexed)
            MergeSemantics(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  border: index < words.length - 1
                      ? Border(bottom: BorderSide(color: c.border))
                      : null,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    SizedBox(
                      width: 32,
                      child: Text(
                        '${index + 1}',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 14,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: c.mutedForeground,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            word.input,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              fontFamily: 'monospace',
                              color: c.foreground,
                            ),
                          ),
                          if (word.display != word.input) ...[
                            const SizedBox(height: 4),
                            Text(
                              word.display,
                              style: TextStyle(
                                fontSize: 14,
                                color: c.foreground,
                              ),
                            ),
                          ],
                          if (word.annotation.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              word.annotation,
                              style: TextStyle(
                                fontSize: 13,
                                color: c.mutedForeground,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// リストがまだないときの、パックを作る案内（Swift 版の `NoWords`）。
class _NoWords extends StatelessWidget {
  const _NoWords();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(TypleRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: c.muted, shape: BoxShape.circle),
            child: Icon(Icons.playlist_add, size: 22, color: c.mutedForeground),
          ),
          const SizedBox(height: 16),
          Text(
            l.wordListsEmptyTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: c.foreground,
            ),
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Text(
              l.wordListsEmptyDescription,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: c.mutedForeground),
            ),
          ),
          const SizedBox(height: 16),
          TypleButton(
            key: const Key('words-create'),
            onPressed: () => context.go('/packs/create'),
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
    );
  }
}
