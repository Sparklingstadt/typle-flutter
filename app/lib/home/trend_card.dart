import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/trend_chart.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../l10n/format.dart';
import '../practice/practice_controller.dart';
import 'delta.dart';

/// 一つのリストの速さと正確率の推移（Swift 版の `TrendCard`）。
class TrendCard extends ConsumerWidget {
  const TrendCard({super.key, required this.trend, required this.now});

  final ListTrend trend;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final best = trend.best;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(TypleRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                trend.list.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                l.dashboardTrendsSummary(
                  trend.count,
                  formatDay(l, trend.lastPracticed, now: now),
                ),
                style: TextStyle(fontSize: 13, color: c.mutedForeground),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (trend.count < 2) ...[
            Text(
              l.dashboardTrendsNeedTwo,
              style: TextStyle(fontSize: 14, color: c.mutedForeground),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: TypleButton(
                key: Key('trend-practice-${trend.list.id}'),
                variant: TypleButtonVariant.outline,
                onPressed: () {
                  ref
                      .read(practiceRequestProvider.notifier)
                      .request(trend.list.id);
                  context.go('/practice');
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.keyboard_outlined, size: 16),
                    const SizedBox(width: 6),
                    Text(l.dashboardTrendsPractice),
                  ],
                ),
              ),
            ),
          ] else ...[
            _Metric(
              title: l.dashboardTrendsSpeed,
              trend: trend.speed,
              scaleOf: speedScale,
              format: (v) => l.dashboardTrendsSeconds(v.toStringAsFixed(2)),
              lowerIsBetter: true,
              describe: (d) => secondsDifference(l, d),
            ),
            const SizedBox(height: 20),
            _Metric(
              title: l.dashboardTrendsAccuracy,
              trend: trend.accuracy,
              scaleOf: accuracyScale,
              format: (v) => '${v.toStringAsFixed(1)}%',
              lowerIsBetter: false,
              describe: (d) => pointDifference(l, d),
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(top: 12),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: Text(
                l.dashboardTrendsBest(
                  best.accuracy == null
                      ? l.dashboardTrendsNotRecorded
                      : '${formatNumber(best.accuracy!, digits: 2)}%',
                  formatSeconds(best.time),
                  formatDay(l, parseDate(best.date) ?? now, now: now),
                ),
                style: TextStyle(fontSize: 13, color: c.mutedForeground),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.title,
    required this.trend,
    required this.scaleOf,
    required this.format,
    required this.lowerIsBetter,
    required this.describe,
  });

  final String title;
  final Trend trend;
  final Scale Function(List<double>) scaleOf;
  final String Function(double) format;
  final bool lowerIsBetter;
  final String? Function(double) describe;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final latest = trend.points.isEmpty ? null : trend.points.last;
    final change = trend.change;
    final scale = trend.points.length > 1
        ? scaleOf([for (final p in trend.points) p.value])
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(fontSize: 13, color: c.mutedForeground),
              ),
            ),
            if (latest != null) ...[
              Text(
                l.dashboardTrendsLatest,
                style: TextStyle(fontSize: 12, color: c.mutedForeground),
              ),
              const SizedBox(width: 4),
              Text(
                format(latest.value),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
        if (change != null) ...[
          const SizedBox(height: 8),
          DeltaText(
            changeDelta(
              l,
              change,
              lowerIsBetter: lowerIsBetter,
              describe: describe,
            ),
          ),
        ],
        const SizedBox(height: 8),
        if (scale != null)
          TrendChart(
            points: trend.points,
            scale: scale,
            format: (v) => v.toStringAsFixed(scale.decimals),
          )
        else
          Text(
            l.dashboardTrendsNoChart,
            style: TextStyle(fontSize: 14, color: c.mutedForeground),
          ),
      ],
    );
  }
}
