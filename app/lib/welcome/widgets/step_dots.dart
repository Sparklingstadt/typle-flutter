import 'package:flutter/material.dart';

import '../../design/typle_colors.dart';

/// ツアーの進み具合を短い棒で見せる（Swift 版の `StepDots`）。読み上げには出さない。
class StepDots extends StatelessWidget {
  const StepDots({super.key, required this.current, required this.total});

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < total; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Container(
              width: 24,
              height: 4,
              decoration: BoxDecoration(
                color: i < current ? c.primary : c.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
