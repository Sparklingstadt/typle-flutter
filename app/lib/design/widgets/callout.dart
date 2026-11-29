import 'package:flutter/material.dart';

import '../typle_colors.dart';

/// The tint of a callout box.
enum CalloutTone {
  /// A light red box with a red hairline, such as a save that failed.
  destructive,

  /// The amber of a best record.
  warning,

  /// A grey box for a note or a chart.
  muted,
}

/// A callout box behind [child], with the lg radius. The padding is the caller's.
class Callout extends StatelessWidget {
  const Callout({super.key, required this.tone, required this.child});

  final CalloutTone tone;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    final (fill, border) = switch (tone) {
      CalloutTone.destructive => (
        c.destructive.withValues(alpha: 0.05),
        c.destructive.withValues(alpha: 0.4),
      ),
      CalloutTone.warning => (c.amberSoft, null),
      CalloutTone.muted => (c.muted.withValues(alpha: 0.5), null),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(TypleRadius.lg),
        border: border == null ? null : Border.all(color: border),
      ),
      child: child,
    );
  }
}
