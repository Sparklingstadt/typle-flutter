import 'dart:ui' show PathMetric;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../design/typle_colors.dart';
import '../../l10n/app_localizations.dart';
import '../../platform/handwriting_recognizer.dart';

/// 指・ペン・マウスで 1 語を書く 1 行の欄。線の持ち主は親で、欄は点を知らせるだけ。
class WritingCanvas extends StatelessWidget {
  const WritingCanvas({
    super.key,
    required this.strokes,
    required this.onStrokeStart,
    required this.onStrokeUpdate,
    required this.onStrokeEnd,
    required this.clock,
    this.error = false,
  });

  /// 引いた線の幅。
  static const double lineWidth = 4;

  final List<InkStroke> strokes;
  final ValueChanged<InkPoint> onStrokeStart;
  final ValueChanged<InkPoint> onStrokeUpdate;
  final VoidCallback onStrokeEnd;

  /// ミリ秒の時刻。本番は `() => DateTime.now().millisecondsSinceEpoch`。
  final int Function() clock;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final colors = TypleColors.of(context);
    return Semantics(
      container: true,
      label: AppLocalizations.of(context).practiceWritingCanvasLabel,
      child: ExcludeSemantics(
        child: _PointerTracker(
          onStart: onStrokeStart,
          onUpdate: onStrokeUpdate,
          onEnd: onStrokeEnd,
          clock: clock,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(TypleRadius.lg),
            ),
            // 枠は線の上に描く。枠の際まで書いても、線が 2px の枠にかからない。
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(TypleRadius.lg),
                border: Border.all(
                  color: error ? colors.destructive : colors.input,
                  width: 2,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(TypleRadius.lg),
                child: CustomPaint(
                  painter: _CanvasPainter(
                    strokes: strokes,
                    guide: colors.border,
                    ink: colors.foreground,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 最初に触れた 1 本だけを追う。描いている間の 2 本目は無視する。
class _PointerTracker extends StatefulWidget {
  const _PointerTracker({
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
    required this.clock,
    required this.child,
  });

  final ValueChanged<InkPoint> onStart;
  final ValueChanged<InkPoint> onUpdate;
  final VoidCallback onEnd;
  final int Function() clock;
  final Widget child;

  @override
  State<_PointerTracker> createState() => _PointerTrackerState();
}

class _PointerTrackerState extends State<_PointerTracker> {
  int? _active;

  InkPoint _point(PointerEvent e) =>
      InkPoint(e.localPosition.dx, e.localPosition.dy, widget.clock());

  @override
  void dispose() {
    // 書いている途中で欄が消えても、その 1 画を終える。
    if (_active != null) {
      _active = null;
      widget.onEnd();
    }
    super.dispose();
  }

  void _down(PointerDownEvent e) {
    // マウスは主ボタンだけ（右ボタンなどでは書かない）。指とペンは触れれば主ボタン。
    if (_active != null || e.buttons & kPrimaryButton == 0) return;
    _active = e.pointer;
    widget.onStart(_point(e));
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _active) return;
    widget.onUpdate(_point(e));
  }

  void _end(PointerEvent e) {
    if (e.pointer != _active) return;
    _active = null;
    widget.onEnd();
  }

  @override
  Widget build(BuildContext context) {
    // 空の縦・横ドラッグで取り合いに勝ち、外のスクロールを止める。
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: {
        VerticalDragGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<VerticalDragGestureRecognizer>(
              VerticalDragGestureRecognizer.new,
              (r) => r
                ..onStart = (_) {}
                ..onUpdate = (_) {}
                ..onEnd = (_) {},
            ),
        HorizontalDragGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<
              HorizontalDragGestureRecognizer
            >(
              HorizontalDragGestureRecognizer.new,
              (r) => r
                ..onStart = (_) {}
                ..onUpdate = (_) {}
                ..onEnd = (_) {},
            ),
      },
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _end,
        onPointerCancel: _end,
        child: widget.child,
      ),
    );
  }
}

class _CanvasPainter extends CustomPainter {
  _CanvasPainter({
    required this.strokes,
    required this.guide,
    required this.ink,
  });

  final List<InkStroke> strokes;
  final Color guide;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    // 書く高さの目安。ノートの罫線のような破線（6 引いて 4 あける）。
    final y = size.height * 0.75;
    final line = Path()
      ..moveTo(16, y)
      ..lineTo(size.width - 16, y);
    final guidePaint = Paint()
      ..color = guide
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final PathMetric m in line.computeMetrics()) {
      for (double d = 0; d < m.length; d += 10) {
        canvas.drawPath(
          m.extractPath(d, (d + 6).clamp(0, m.length)),
          guidePaint,
        );
      }
    }

    final paint = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = WritingCanvas.lineWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;
      final first = stroke.points.first;
      final path = Path()..moveTo(first.x, first.y);
      // タップは点を残す。
      if (stroke.points.length == 1) path.lineTo(first.x + 0.5, first.y);
      for (final p in stroke.points.skip(1)) {
        path.lineTo(p.x, p.y);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_CanvasPainter old) =>
      // 線は書き換えるたびに新しいリストになるので、同じリストなら描き直さない。
      !identical(old.strokes, strokes) || old.guide != guide || old.ink != ink;
}
