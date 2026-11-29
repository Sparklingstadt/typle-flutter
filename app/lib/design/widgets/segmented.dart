import 'package:flutter/material.dart';

import '../typle_colors.dart';

/// 角の丸い切り替え（Swift 版の `SegmentedPills`）。選択肢の文字は [label] で決め、
/// 各選択肢は `Semantics(selected:)` を持つ。テストで押すときの鍵は [keyOf] で付ける。
class Segmented<T> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.values,
    required this.selected,
    required this.onChanged,
    required this.label,
    this.semanticLabel,
    this.keyOf,
  });

  final List<T> values;
  final T selected;
  final ValueChanged<T> onChanged;
  final String Function(T) label;
  final String? semanticLabel;
  final Key Function(T)? keyOf;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Semantics(
      container: true,
      label: semanticLabel,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: c.muted,
          borderRadius: BorderRadius.circular(40),
        ),
        child: Wrap(
          children: [
            for (final value in values)
              Semantics(
                button: true,
                selected: value == selected,
                child: InkWell(
                  key: keyOf?.call(value),
                  borderRadius: BorderRadius.circular(40),
                  onTap: () => onChanged(value),
                  child: Container(
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: value == selected ? c.card : null,
                      borderRadius: BorderRadius.circular(40),
                      border: value == selected
                          ? Border.all(color: c.border)
                          : null,
                    ),
                    child: Text(
                      label(value),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: value == selected
                            ? c.foreground
                            : c.mutedForeground,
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
}
