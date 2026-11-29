import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/badge.dart';
import '../design/widgets/callout.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../l10n/format.dart';
import '../practice/practice_controller.dart';

/// この幅より狭いと、上位の記録の表を 2 段の行にする。
const _tableMinWidth = 560.0;

/// 1 つのリストのベスト記録：数字、所要時間の推移、上位の記録（Swift 版の `RankingDetailView`）。
class RankingDetail extends ConsumerWidget {
  const RankingDetail({
    super.key,
    required this.ranking,
    required this.order,
    required this.showAll,
    required this.onToggleAll,
    required this.onBack,
  });

  final ListRanking ranking;
  final RankOrder order;

  /// 上位だけでなく、順位のついたすべての記録を見せる。
  final bool showAll;
  final VoidCallback onToggleAll;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final stats = rankingStats(ranking.ranked);
    final shown = showAll
        ? ranking.ranked
        : ranking.ranked.take(rankingTop).toList();
    final best = ranking.best;
    final meta = [
      l.rankingsDetailWords(ranking.list.words.length),
      l.rankingsDetailRecords(ranking.records.length),
      if (ranking.lastPracticed case final last?)
        l.rankingsDetailLastPracticed(formatDay(l, last)),
    ].join('  ·  ');

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(TypleRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              key: const Key('rankings-back'),
              onTap: onBack,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.arrow_back, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      l.rankingsDetailBack,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.start,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ranking.list.name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      meta,
                      style: TextStyle(fontSize: 13, color: c.mutedForeground),
                    ),
                  ],
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  TypleButton(
                    key: const Key('rankings-view-records'),
                    variant: TypleButtonVariant.ghost,
                    onPressed: () => context.go('/records'),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(l.rankingsDetailViewRecords),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward, size: 12),
                      ],
                    ),
                  ),
                  TypleButton(
                    key: const Key('rankings-practice'),
                    onPressed: () {
                      ref
                          .read(practiceRequestProvider.notifier)
                          .request(ranking.list.id);
                      context.go('/practice');
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.keyboard_outlined, size: 16),
                        const SizedBox(width: 6),
                        Text(l.rankingsDetailPractice),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (ranking.records.isEmpty)
            Callout(
              tone: CalloutTone.muted,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.rankingsDetailNotPractisedTitle,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l.rankingsDetailNotPractisedDescription,
                      style: TextStyle(fontSize: 14, color: c.mutedForeground),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            _Figures(
              children: [
                if (best != null)
                  _Figure(
                    term: l.rankingsDetailStatsBest,
                    value: formatSeconds(best.time),
                    unit: l.formatSecondsUnit,
                    note: l.rankingsDetailStatsBestNote(
                      formatAccuracy(best.accuracy),
                      parseDate(best.date) == null
                          ? ''
                          : formatDay(l, parseDate(best.date)!),
                    ),
                    highlight: true,
                  ),
                _Figure(
                  term: l.rankingsDetailStatsRecentAverage(stats.recentCount),
                  value: stats.recentTime == null
                      ? '—'
                      : formatSeconds(stats.recentTime!),
                  unit: l.formatSecondsUnit,
                  note: _behindNote(l, stats.recentTime, best),
                ),
                _Figure(
                  term: l.rankingsDetailStatsAccuracy,
                  value: stats.recentAccuracy == null
                      ? '—'
                      : stats.recentAccuracy!.toStringAsFixed(1),
                  unit: '%',
                  note: l.rankingsDetailStatsRecent(stats.recentCount),
                ),
                _Figure(
                  term: l.rankingsDetailStatsRuns,
                  value: '${ranking.ranked.length}',
                  unit: l.rankingsDetailStatsRunsUnit(ranking.ranked.length),
                  note: l.rankingsDetailStatsAtCount(ranking.list.words.length),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 6,
              children: [
                Text(
                  l.rankingsDetailTrendTitle,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  l.rankingsDetailTrendRecent(stats.points.length),
                  style: TextStyle(fontSize: 14, color: c.mutedForeground),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Callout(
              tone: CalloutTone.muted,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: stats.points.length > 1
                    ? TrendChart(
                        key: const Key('rankings-trend'),
                        points: stats.points,
                        scale: speedScale([
                          for (final p in stats.points) p.value,
                        ]),
                      )
                    : Text(
                        l.rankingsDetailTrendNeedTwo,
                        style: TextStyle(
                          fontSize: 14,
                          color: c.mutedForeground,
                        ),
                      ),
              ),
            ),
            if (ranking.fallback) ...[
              const SizedBox(height: 24),
              Text(
                l.rankingsFallback(ranking.list.words.length),
                style: TextStyle(fontSize: 13, color: c.mutedForeground),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    children: [
                      Text(
                        l.rankingsDetailTopTitle,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        order == RankOrder.accuracy
                            ? l.rankingsDetailTopAccuracy
                            : l.rankingsDetailTopSpeed,
                        style: TextStyle(
                          fontSize: 14,
                          color: c.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  l.rankingsDetailTopShown(shown.length, ranking.ranked.length),
                  style: TextStyle(fontSize: 12, color: c.mutedForeground),
                ),
              ],
            ),
            const SizedBox(height: 4),
            _TopTable(records: shown),
            if (ranking.ranked.length > rankingTop)
              Align(
                alignment: Alignment.centerLeft,
                child: TypleButton(
                  key: const Key('rankings-show-all'),
                  variant: TypleButtonVariant.ghost,
                  size: TypleButtonSize.sm,
                  onPressed: onToggleAll,
                  child: Text(
                    showAll
                        ? l.rankingsDetailTopShowTop(rankingTop)
                        : l.rankingsDetailTopShowAll(ranking.ranked.length),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  String _behindNote(AppLocalizations l, double? recent, StoredRecord? best) {
    if (recent == null || best == null) {
      return '';
    }
    final behind = recent - best.time;
    return behind < 0.005
        ? l.rankingsDetailStatsSameAsBest
        : l.rankingsDetailStatsBehindBest(formatSeconds(behind));
  }
}

/// 数字のカードを、広ければ 4 列、狭ければ 2 列に並べる。
class _Figures extends StatelessWidget {
  const _Figures({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth >= 640 ? 4 : 2;
      const gap = 12.0;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class _Figure extends StatelessWidget {
  const _Figure({
    required this.term,
    required this.value,
    required this.unit,
    required this.note,
    this.highlight = false,
  });

  final String term;
  final String value;
  final String unit;
  final String note;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlight ? c.amberSoft.withValues(alpha: 0.35) : c.card,
        borderRadius: BorderRadius.circular(TypleRadius.xl),
        border: Border.all(color: highlight ? c.amberBorder : c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (highlight) ...[
                Icon(Icons.emoji_events_outlined, size: 12, color: c.amber),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  term,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: c.mutedForeground),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: ValueWithUnit(value: value, unit: unit, size: 24),
          ),
          const SizedBox(height: 4),
          Text(
            note,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: c.mutedForeground),
          ),
        ],
      ),
    );
  }
}

class _TopTable extends StatelessWidget {
  const _TopTable({required this.records});

  final List<StoredRecord> records;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final now = DateTime.now().millisecondsSinceEpoch;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= _tableMinWidth;
        TextStyle muted(double size) =>
            TextStyle(fontSize: size, color: c.mutedForeground);
        final header = wide
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.border)),
                ),
                child: DefaultTextStyle(
                  style: muted(12),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 36,
                        child: Text(l.rankingsDetailColumnsRank),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 130,
                        child: Text(l.recordsColumnsDuration),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 70,
                        child: Text(l.recordsColumnsAccuracy),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 46,
                        child: Text(l.recordsColumnsMistakes),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(l.rankingsDetailColumnsDevice)),
                      SizedBox(
                        width: 130,
                        child: Text(
                          l.rankingsDetailColumnsDate,
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : Divider(height: 1, color: c.border);
        return Column(
          children: [
            header,
            for (final (i, record) in records.indexed)
              _row(
                context,
                l,
                c,
                i,
                record,
                wide: wide,
                recent: switch (parseDate(record.date)) {
                  final d? =>
                    now - d.millisecondsSinceEpoch < improvedDays * 86400000,
                  null => false,
                },
              ),
          ],
        );
      },
    );
  }

  Widget _row(
    BuildContext context,
    AppLocalizations l,
    TypleColors c,
    int index,
    StoredRecord record, {
    required bool wide,
    required bool recent,
  }) {
    final time = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          formatSeconds(record.time),
          key: Key('rank-${index + 1}-time'),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 2),
        Text(
          l.formatSecondsUnit,
          style: TextStyle(fontSize: 11, color: c.mutedForeground),
        ),
      ],
    );
    final accuracy = Text(
      formatAccuracy(record.accuracy),
      style: const TextStyle(
        fontSize: 14,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
    );
    final mistakes = Text(
      record.mistakes?.toString() ?? '—',
      style: TextStyle(fontSize: 14, color: c.mutedForeground),
    );
    final device = Text(
      formatDevice(l, record.device),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 14),
    );
    final date = Text(
      formatDate(l, record.date),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.end,
      style: TextStyle(
        fontSize: 13,
        fontWeight: recent ? FontWeight.w500 : FontWeight.w400,
        color: recent ? c.success : c.mutedForeground,
      ),
    );
    return Container(
      key: Key('rank-row-${index + 1}'),
      color: index == 0 ? c.amberSoft.withValues(alpha: 0.4) : null,
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: wide ? 0 : 8),
      constraints: BoxConstraints(minHeight: wide ? 44 : 52),
      child: wide
          ? Row(
              children: [
                SizedBox(
                  width: 36,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: RankBadge(index + 1),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(width: 130, child: time),
                const SizedBox(width: 12),
                SizedBox(width: 70, child: accuracy),
                const SizedBox(width: 12),
                SizedBox(width: 46, child: mistakes),
                const SizedBox(width: 12),
                Expanded(child: device),
                SizedBox(width: 130, child: date),
              ],
            )
          : Row(
              children: [
                RankBadge(index + 1),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [time, accuracy, mistakes],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Expanded(child: device),
                          const SizedBox(width: 8),
                          Flexible(child: date),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

/// 所要時間の折れ線：3 本の目盛りの線と、薄く塗った折れ線、最新の点（Swift 版の `TrendChart`）。
class TrendChart extends StatelessWidget {
  const TrendChart({
    super.key,
    required this.points,
    required this.scale,
    this.height = 72,
  });

  final List<({String date, double value})> points;
  final Scale scale;
  final double height;

  String _short(AppLocalizations l, String value) {
    final date = parseDate(value);
    return date == null
        ? ''
        : DateFormat.Md(l.localeName).format(date.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final label = TextStyle(
      fontSize: 11,
      color: c.mutedForeground,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Semantics(
      label: points
          .map(
            (p) => '${_short(l, p.date)} ${formatNumber(p.value, digits: 2)}',
          )
          .join(', '),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: height + 16,
            child: Row(
              children: [
                SizedBox(
                  width: 32,
                  child: LayoutBuilder(
                    builder: (context, constraints) => Stack(
                      children: [
                        for (final tick in scale.ticks)
                          Positioned(
                            left: 0,
                            right: 0,
                            top: 8 + _y(tick, height) - 7,
                            child: Text(
                              tick.toStringAsFixed(scale.decimals),
                              textAlign: TextAlign.center,
                              style: label,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: CustomPaint(
                      painter: _TrendPainter(
                        points: points,
                        scale: scale,
                        line: c.trend,
                        grid: c.border,
                        dotBorder: c.card,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 40),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_short(l, points.first.date), style: label),
                Text(_short(l, points.last.date), style: label),
              ],
            ),
          ),
        ],
      ),
    );
  }

  double _y(double value, double height) {
    final (low, high) = scale.domain;
    return (1 - (value - low) / (high - low).clamp(0.000001, double.infinity)) *
        height;
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.points,
    required this.scale,
    required this.line,
    required this.grid,
    required this.dotBorder,
  });

  final List<({String date, double value})> points;
  final Scale scale;
  final Color line;
  final Color grid;
  final Color dotBorder;

  @override
  void paint(Canvas canvas, Size size) {
    // 上下 8 の余白の内側に描く。
    final h = size.height - 16;
    final (low, high) = scale.domain;
    double y(double v) =>
        8 + (1 - (v - low) / (high - low).clamp(0.000001, double.infinity)) * h;
    double x(int i) => points.length > 1
        ? i / (points.length - 1) * size.width
        : size.width / 2;
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final tick in scale.ticks) {
      canvas.drawLine(
        Offset(0, y(tick)),
        Offset(size.width, y(tick)),
        gridPaint,
      );
    }
    final path = Path();
    for (final (i, p) in points.indexed) {
      i == 0 ? path.moveTo(x(i), y(p.value)) : path.lineTo(x(i), y(p.value));
    }
    final area = Path.from(path)
      ..lineTo(x(points.length - 1), size.height - 8)
      ..lineTo(0, size.height - 8)
      ..close();
    canvas.drawPath(area, Paint()..color = line.withValues(alpha: 0.1));
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final last = Offset(x(points.length - 1), y(points.last.value));
    canvas.drawCircle(last, 5, Paint()..color = dotBorder);
    canvas.drawCircle(last, 3, Paint()..color = line);
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.points != points || old.scale != scale || old.line != line;
}
