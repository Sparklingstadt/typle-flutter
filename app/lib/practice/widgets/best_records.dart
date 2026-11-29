import 'package:flutter/material.dart';
import 'package:typle_core/typle_core.dart';

import '../../design/typle_colors.dart';
import '../../design/widgets/badge.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/format.dart';

/// リストのベスト 5 件。[highlightId] の記録は今の練習のものとして目立たせる。
class BestRecords extends StatelessWidget {
  const BestRecords({super.key, required this.records, this.highlightId});

  final List<StoredRecord> records;
  final String? highlightId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final best = bestRecords(records);
    if (best.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Text(
          l.practiceBestEmpty,
          style: TextStyle(fontSize: 14, color: c.mutedForeground),
        ),
      );
    }
    const digits = [FontFeature.tabularFigures()];
    return Column(
      children: [
        for (var i = 0; i < best.length; i++) _row(l, c, i, best[i], digits),
      ],
    );
  }

  Widget _row(
    AppLocalizations l,
    TypleColors c,
    int index,
    StoredRecord record,
    List<FontFeature> digits,
  ) {
    final current = record.id != null && record.id == highlightId;
    return Container(
      key: ValueKey('best-$index'),
      height: 36,
      margin: const EdgeInsets.only(bottom: 2),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: current ? c.successSoft : null,
        borderRadius: BorderRadius.circular(TypleRadius.md),
      ),
      child: Row(
        children: [
          RankBadge(index + 1),
          const SizedBox(width: 10),
          Text(
            l.practiceBestSeconds(formatSeconds(record.time)),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: c.foreground,
              fontFeatures: digits,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            record.accuracy == null
                ? l.practiceBestNoAccuracy
                : '${formatNumber(record.accuracy!, digits: 2)}%',
            style: TextStyle(
              fontSize: 14,
              color: c.foreground,
              fontFeatures: digits,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              formatDevice(l, record.device),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: c.mutedForeground),
            ),
          ),
          if (current)
            Text(
              'NEW',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: c.success,
              ),
            ),
        ],
      ),
    );
  }
}
