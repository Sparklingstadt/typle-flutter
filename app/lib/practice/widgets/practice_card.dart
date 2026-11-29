import 'package:flutter/material.dart';

import '../../design/typle_colors.dart';

/// 練習の画面の白いカード（角丸と細い枠）。
class PracticeCard extends StatelessWidget {
  const PracticeCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(TypleRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: child,
    );
  }
}
