import 'package:flutter/material.dart';

import '../../design/typle_colors.dart';

/// キーの形をしたチェックボックス（Swift 版の `KeyToggle`）。ステップ2では [shortcut] の数字キーでも切り替わる
/// （キーはページ側で受ける）。押したあとにフォーカスを持たないので、Return は主ボタンに届く。
class KeyToggle extends StatelessWidget {
  const KeyToggle({
    super.key,
    required this.checked,
    required this.label,
    required this.accessibleName,
    required this.onChanged,
    this.sub,
    this.mono = false,
    this.shortcut,
    this.disabled = false,
  });

  final bool checked;
  final String label;
  final String? sub;
  final bool mono;
  final String accessibleName;
  final String? shortcut;
  final bool disabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    final foreground = checked ? c.primaryForeground : c.foreground;
    final secondary = checked
        ? c.primaryForeground.withValues(alpha: 0.8)
        : c.mutedForeground;
    final radius = BorderRadius.circular(TypleRadius.md);
    return Semantics(
      button: true,
      selected: checked,
      enabled: !disabled,
      label: accessibleName,
      excludeSemantics: true,
      onTap: disabled ? null : onChanged,
      child: Opacity(
        opacity: disabled ? 0.6 : 1,
        child: MouseRegion(
          cursor: disabled ? MouseCursor.defer : SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: disabled ? null : onChanged,
            child: Transform.translate(
              offset: Offset(0, checked ? 1 : 0),
              child: Container(
                constraints: const BoxConstraints(minHeight: 40),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: checked ? c.primary : c.card,
                  borderRadius: radius,
                  border: Border.all(color: checked ? c.primary : c.border),
                  // キーの厚みを表す、下の濃い縁。
                  boxShadow: [
                    BoxShadow(
                      color: checked
                          ? c.primary.withValues(alpha: 0.7)
                          : c.foreground.withValues(alpha: 0.2),
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (shortcut != null) ...[
                          Text(
                            shortcut!,
                            style: TextStyle(fontSize: 12, color: secondary),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: foreground,
                              fontFamily: mono ? 'monospace' : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (sub != null)
                      Text(
                        sub!,
                        style: TextStyle(fontSize: 11, color: secondary),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
