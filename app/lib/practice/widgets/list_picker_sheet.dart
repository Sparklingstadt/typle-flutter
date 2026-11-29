import 'package:flutter/material.dart';
import 'package:typle_core/typle_core.dart';

import '../../design/typle_colors.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/format.dart';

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

/// リストを名前で絞り込んで選ぶ。選んだら閉じてから [onSelect] を呼ぶ。
Future<void> showListPicker(
  BuildContext context, {
  required List<WordList> lists,
  required String? selectedId,
  required void Function(String id) onSelect,
  bool writing = false,
}) => showDialog<void>(
  context: context,
  builder: (context) => ListPickerSheet(
    lists: lists,
    selectedId: selectedId,
    writing: writing,
    onSelect: (id) {
      Navigator.of(context).pop();
      onSelect(id);
    },
  ),
);

class ListPickerSheet extends StatefulWidget {
  const ListPickerSheet({
    super.key,
    required this.lists,
    required this.selectedId,
    required this.onSelect,
    this.writing = false,
  });

  final List<WordList> lists;
  final String? selectedId;
  final void Function(String id) onSelect;

  /// Handwriting を選んでいるか。印のあるリストは Handwriting のベストを見せる。
  final bool writing;

  @override
  State<ListPickerSheet> createState() => _ListPickerSheetState();
}

class _ListPickerSheetState extends State<ListPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final filtered = [
      for (final list in widget.lists)
        if (matchesName(list, _query)) list,
    ];
    return Dialog(
      backgroundColor: c.card,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TypleRadius.xl),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 448, maxHeight: 560),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.practicePickerTitle,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l.practicePickerDescription,
                          style: TextStyle(
                            fontSize: 14,
                            color: c.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l.commonClose,
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('picker-filter'),
                decoration: InputDecoration(
                  hintText: l.practicePickerFilter,
                  prefixIcon: const Icon(Icons.search, size: 18),
                  isDense: true,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final list in filtered)
                      ListOptionRow(
                        key: ValueKey('option-${list.id}'),
                        list: list,
                        selected: list.id == widget.selectedId,
                        mode: practiceMode(list, writing: widget.writing),
                        onTap: () => widget.onSelect(list.id),
                      ),
                    if (filtered.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          l.practicePickerNoMatch,
                          style: TextStyle(
                            fontSize: 14,
                            color: c.mutedForeground,
                          ),
                        ),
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
