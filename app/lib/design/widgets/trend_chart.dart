import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:typle_core/typle_core.dart';

import '../typle_colors.dart';

/// The web app's line chart: gridlines at `scale.ticks`, the line with a soft
/// fill and a dot on the latest point. Same look as Swift's `TrendChart`.
class TrendChart extends StatelessWidget {
  const TrendChart({
    super.key,
    required this.points,
    required this.scale,
    required this.format,
    this.height = 72,
  });

  final List<TrendPoint> points;
  final Scale scale;

  /// How a tick value is written (e.g. with the unit's decimals).
  final String Function(double) format;
  final double height;

  static const _axisWidth = 32.0;
  static const _labelStyle = TextStyle(
    fontSize: 11,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  @override
  Widget build(BuildContext context) {
    final colors = TypleColors.of(context);
    final labelStyle = _labelStyle.copyWith(color: colors.mutedForeground);
    final (low, high) = scale.domain;
    final lastIndex = points.length - 1;
    // One point sits in the middle, like Swift's chart.
    final spots = [
      for (var i = 0; i < points.length; i++)
        FlSpot(points.length > 1 ? i.toDouble() : 0.5, points[i].value),
    ];

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: [
        for (final p in points) '${_shortDate(p.date)} ${format(p.value)}',
      ].join(', '),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: SizedBox(
              height: height,
              child: Row(
                children: [
                  SizedBox(
                    width: _axisWidth,
                    child: Stack(
                      children: [
                        for (final t in scale.ticks)
                          Positioned(
                            left: 0,
                            right: 0,
                            top: _y(t, low, high) * height - 7,
                            height: 14,
                            child: Text(
                              format(t),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              style: labelStyle,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: LineChart(
                        duration: Duration.zero,
                        LineChartData(
                          minX: 0,
                          maxX: points.length > 1 ? lastIndex.toDouble() : 1,
                          minY: low,
                          maxY: low + _span(low, high),
                          borderData: FlBorderData(show: false),
                          lineTouchData: const LineTouchData(enabled: false),
                          clipData: const FlClipData.none(),
                          gridData: const FlGridData(show: false),
                          extraLinesData: ExtraLinesData(
                            horizontalLines: [
                              for (final t in scale.ticks)
                                HorizontalLine(
                                  y: t,
                                  color: colors.border,
                                  strokeWidth: 1,
                                ),
                            ],
                          ),
                          titlesData: const FlTitlesData(show: false),
                          lineBarsData: [
                            if (spots.isNotEmpty)
                              LineChartBarData(
                                spots: spots,
                                isCurved: false,
                                color: colors.trend,
                                barWidth: 2,
                                isStrokeCapRound: true,
                                isStrokeJoinRound: true,
                                dotData: FlDotData(
                                  show: true,
                                  checkToShowDot: (spot, _) =>
                                      spot.x == spots.last.x,
                                  getDotPainter: (spot, percent, bar, index) =>
                                      FlDotCirclePainter(
                                        radius: 5,
                                        color: colors.trend,
                                        strokeWidth: 2,
                                        strokeColor: colors.card,
                                      ),
                                ),
                                belowBarData: BarAreaData(
                                  show: true,
                                  color: colors.trend.withValues(alpha: 0.1),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: _axisWidth + 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_shortDate(points.firstOrNull?.date), style: labelStyle),
                Text(_shortDate(points.lastOrNull?.date), style: labelStyle),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static double _y(double value, double low, double high) =>
      1 - (value - low) / _span(low, high);

  static double _span(double low, double high) => high > low ? high - low : 1;

  static String _shortDate(String? value) {
    final date = value == null ? null : parseDate(value)?.toLocal();
    return date == null ? '' : '${date.month}/${date.day}';
  }
}
