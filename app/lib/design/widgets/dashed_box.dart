import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

/// 角の丸い破線の枠（Swift 版の `StrokeStyle(lineWidth: 1, dash: [4, 3])`）。空の案内に使う。
class DashedBox extends StatelessWidget {
  const DashedBox({
    super.key,
    required this.color,
    required this.radius,
    required this.child,
    this.background,
    this.padding = EdgeInsets.zero,
  });

  final Color color;
  final double radius;
  final Color? background;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: DashedBorderPainter(color: color, radius: radius),
    child: Container(
      padding: padding,
      decoration: background == null
          ? null
          : BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(radius),
            ),
      child: child,
    ),
  );
}

/// 1 の太さで、4 描いて 3 空ける枠。
class DashedBorderPainter extends CustomPainter {
  const DashedBorderPainter({required this.color, required this.radius});

  static const dash = 4.0;
  static const gap = 3.0;

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          Radius.circular(radius),
        ),
      );
    for (final PathMetric metric in outline.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += dash + gap) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}
