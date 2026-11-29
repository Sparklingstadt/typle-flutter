import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart';

import '../../design/typle_colors.dart';
import '../../design/widgets/typle_button.dart';
import '../../l10n/app_localizations.dart';
import '../practice_controller.dart' show choiceMode;
import 'best_records.dart';
import 'list_picker_sheet.dart';
import 'practice_card.dart';

/// カードの横（狭いときは下）：切り替えるリストと、このリストのベスト記録。
class PracticeAside extends StatelessWidget {
  const PracticeAside({
    super.key,
    required this.lists,
    required this.list,
    required this.highlightId,
    required this.onSelect,
    required this.onShowAllLists,
    this.mode = PracticeMode.normal,
    this.writing = false,
    this.recall = false,
  });

  final List<WordList> lists;
  final WordList list;

  /// いまの練習のモード。ベストはこのモードの記録だけ。
  final PracticeMode mode;

  /// Handwriting を選んでいるか。各リストの行は、そのリストを練習するときのモードのベストを見せる。
  final bool writing;

  /// 思い出して打つを選んでいるか。印のない（Handwriting にならない）リストの行は、思い出して打つのベスト。
  final bool recall;

  /// 保存した今の練習の記録の id。
  final String? highlightId;
  final void Function(String id) onSelect;
  final VoidCallback onShowAllLists;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final candidates = comparableRecords(list, null, mode);
    final narrowed =
        candidates.length < recordsOfMode(list.records, mode).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PracticeCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l.practiceAsideLists,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: c.foreground,
                      ),
                    ),
                  ),
                  TypleButton(
                    key: const Key('aside-create'),
                    variant: TypleButtonVariant.ghost,
                    size: TypleButtonSize.lg,
                    onPressed: () => context.go('/packs/create'),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add, size: 16),
                        const SizedBox(width: 6),
                        Text(l.practiceAsideCreate),
                      ],
                    ),
                  ),
                ],
              ),
              for (final item in lists.take(8))
                ListOptionRow(
                  key: ValueKey('aside-${item.id}'),
                  list: item,
                  selected: item.id == list.id,
                  mode: choiceMode(item, writing: writing, recall: recall),
                  onTap: () => onSelect(item.id),
                ),
              if (lists.length > 8)
                TypleButton(
                  variant: TypleButtonVariant.ghost,
                  onPressed: onShowAllLists,
                  child: Text(l.practiceAsideAllLists),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        PracticeCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    l.practiceAsideBest,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: c.foreground,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      list.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: c.mutedForeground),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                narrowed
                    ? l.practiceAsideBestOrderAtCount(list.words.length)
                    : l.practiceAsideBestOrder,
                style: TextStyle(fontSize: 12, color: c.mutedForeground),
              ),
              const SizedBox(height: 8),
              BestRecords(records: candidates, highlightId: highlightId),
              const SizedBox(height: 8),
              TypleButton(
                key: const Key('aside-all-best'),
                variant: TypleButtonVariant.ghost,
                size: TypleButtonSize.sm,
                onPressed: () => context.go(
                  '/rankings?list=${Uri.encodeQueryComponent(list.id)}'
                  '${mode == PracticeMode.normal ? '' : '&mode=${mode.value}'}',
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l.practiceAsideAllBest),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_forward, size: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
