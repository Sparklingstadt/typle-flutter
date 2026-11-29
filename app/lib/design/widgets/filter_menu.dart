import 'package:flutter/material.dart';

import '../typle_colors.dart';

/// 「リスト」「端末」のような絞り込みの選び方：名前と今の選択を見せるボタンから開く。
class FilterMenu<T> extends StatelessWidget {
  const FilterMenu({
    super.key,
    required this.menuKey,
    required this.name,
    required this.value,
    required this.selected,
    required this.items,
    required this.onSelected,
  });

  final Key menuKey;
  final String name;
  final String value;
  final T selected;
  final List<({Key key, T value, String label})> items;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return PopupMenuButton<T>(
      key: menuKey,
      tooltip: name,
      initialValue: selected,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final item in items)
          CheckedPopupMenuItem<T>(
            key: item.key,
            value: item.value,
            checked: item.value == selected,
            child: Text(item.label),
          ),
      ],
      child: Container(
        height: 40,
        constraints: const BoxConstraints(maxWidth: 320),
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
              name,
              style: TextStyle(fontSize: 14, color: c.mutedForeground),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.expand_more, size: 16, color: c.mutedForeground),
          ],
        ),
      ),
    );
  }
}
