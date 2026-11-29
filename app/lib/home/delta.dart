import 'package:flutter/material.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../l10n/app_localizations.dart';

/// 増減の一行（Swift 版の `Delta`）。[good] なら緑、そうでなければ控えめな色。
class Delta {
  const Delta({required this.icon, required this.good, required this.text});

  final IconData icon;
  final bool good;
  final String text;
}

class DeltaText extends StatelessWidget {
  const DeltaText(this.delta, {super.key});

  final Delta delta;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    final color = delta.good ? c.success : c.mutedForeground;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(delta.icon, size: 12, color: color),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(delta.text, style: TextStyle(fontSize: 12, color: color)),
        ),
      ],
    );
  }
}

/// 秒の差。小数 2 桁で 0 になるときは null（Swift 版の `secondsDifference`）。
String? secondsDifference(AppLocalizations l, double difference) {
  final value = difference.abs().toStringAsFixed(2);
  if (value == '0.00') {
    return null;
  }
  return difference > 0
      ? l.dashboardChangeSlower(value)
      : l.dashboardChangeFaster(value);
}

/// 正確率の差。小数 1 桁で 0 になるときは null（Swift 版の `pointDifference`）。
String? pointDifference(AppLocalizations l, double difference) {
  final value = difference.abs().toStringAsFixed(1);
  if (value == '0.0') {
    return null;
  }
  return difference > 0
      ? l.dashboardChangePointsUp(value)
      : l.dashboardChangePointsDown(value);
}

/// 英語の文は、前の語を省いても大文字で始める。
String capitalizedFirst(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

/// 「直近5回の平均は、その前の5回より 0.12 秒速い」。ラベルが期間を言っているときは [namedRecent] を false に。
Delta changeDelta(
  AppLocalizations l,
  Change change, {
  required bool lowerIsBetter,
  required String? Function(double) describe,
  bool namedRecent = true,
}) {
  final recent = !namedRecent
      ? ''
      : change.recentCount == 1
      ? l.dashboardChangeLatest
      : l.dashboardChangeRecentAverage(change.recentCount);
  final previous = change.previousCount == 1
      ? l.dashboardChangePreviousLatest
      : l.dashboardChangePreviousAverage(change.previousCount);
  final difference = change.recent - change.previous;
  final text = describe(difference);
  if (text == null) {
    return Delta(
      icon: Icons.remove,
      good: false,
      text: capitalizedFirst(l.dashboardChangeSame(recent, previous)),
    );
  }
  return Delta(
    icon: difference > 0 ? Icons.trending_up : Icons.trending_down,
    good: (difference > 0) != lowerIsBetter,
    text: capitalizedFirst(l.dashboardChangeDifferent(recent, previous, text)),
  );
}
