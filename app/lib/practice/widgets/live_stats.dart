import 'dart:async';

import 'package:flutter/material.dart';
import 'package:typle_core/typle_core.dart';

import '../../design/typle_colors.dart';
import '../../l10n/app_localizations.dart';

/// 練習中の経過時間・速さ・正確率・ミス。時計は練習中だけ、1 秒に 5 回動かす。
class LiveStats extends StatefulWidget {
  const LiveStats({
    super.key,
    required this.session,
    this.showsSpeed = true,
    this.clock = _wallClock,
  });

  final TypingSession session;

  /// Handwriting は語ごとに判定するので、1 分あたりの打鍵数を出さない（Swift 版の `showsSpeed`）。
  final bool showsSpeed;

  /// 今の時刻（ミリ秒）。テストで差し替える。
  final double Function() clock;

  static double _wallClock() =>
      DateTime.now().millisecondsSinceEpoch.toDouble();

  @override
  State<LiveStats> createState() => _LiveStatsState();
}

class _LiveStatsState extends State<LiveStats> {
  Timer? _timer;

  bool get _running =>
      widget.session.startedAt != null && widget.session.finishedAt == null;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(LiveStats oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTimer();
  }

  void _syncTimer() {
    if (_running) {
      _timer ??= Timer.periodic(const Duration(milliseconds: 200), (_) {
        if (mounted) {
          setState(() {});
        }
      });
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _clock(double milliseconds) {
    final seconds = milliseconds / 1000;
    final minutes = seconds ~/ 60;
    final rest = (seconds % 60).toStringAsFixed(1).padLeft(4, '0');
    return '$minutes:$rest';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final session = widget.session;
    final now = widget.clock();
    final elapsed = _running ? elapsedTime(session, now) : 0.0;
    final speed = _running && widget.showsSpeed
        ? typingSpeed(session, now)
        : null;
    return Semantics(
      container: true,
      label: l.practiceStatsLabel,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: c.muted.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(TypleRadius.xl),
          border: Border.all(color: c.border),
        ),
        child: Row(
          children: [
            _stat(
              c,
              Icons.timer_outlined,
              l.practiceStatsElapsed,
              _clock(elapsed),
            ),
            if (widget.showsSpeed)
              _stat(
                c,
                Icons.speed,
                l.practiceStatsSpeed,
                speed == null ? '—' : '$speed',
                unit: l.practiceStatsSpeedUnit,
              ),
            _stat(
              c,
              Icons.gps_fixed,
              l.practiceStatsAccuracy,
              session.attempts > 0
                  ? formatAccuracy(sessionResult(session).accuracy)
                  : '—',
            ),
            _stat(
              c,
              Icons.close,
              l.practiceStatsMistakes,
              '${session.mistakes}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(
    TypleColors c,
    IconData icon,
    String term,
    String value, {
    String? unit,
  }) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 11, color: c.mutedForeground),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  term,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: c.mutedForeground),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: c.foreground,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (unit != null) ...[
                const SizedBox(width: 2),
                Text(
                  unit,
                  style: TextStyle(fontSize: 12, color: c.mutedForeground),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
