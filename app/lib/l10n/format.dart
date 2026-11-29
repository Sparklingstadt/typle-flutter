import 'package:intl/intl.dart';
import 'package:typle_core/typle_core.dart';

import 'app_localizations.dart';

/// 秒は小数 2 桁（Swift 版の `Format.seconds`）。
String formatSeconds(double value) => value.toStringAsFixed(2);

/// 小数は [digits] 桁まで、末尾の 0 は付けない（Swift 版の `Format.number`）。
String formatNumber(double value, {int digits = 1}) {
  var text = value.toStringAsFixed(digits);
  if (text.contains('.')) {
    text = text
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
  return text;
}

/// 端末の名前。端末を記録しないときは「未記録」、キー配列があれば添える（Swift 版の `Format.device`）。
String formatDevice(AppLocalizations l, PracticeDevice? device) {
  if (device == null) {
    return l.formatNoDevice;
  }
  final name = device.id == defaultDeviceId
      ? l.formatDefaultDevice
      : device.name;
  return device.layout.isEmpty
      ? name
      : l.formatDeviceWithLayout(name, device.layout);
}

/// 「今日」「昨日」「10月18日」。年は今年と違うときだけ付ける（Swift 版の `Format.day`）。
String formatDay(AppLocalizations l, DateTime date, {DateTime? now}) =>
    switch (dayKind(date.toUtc(), now: now?.toUtc())) {
      DayKind.today => l.formatToday,
      DayKind.yesterday => l.formatYesterday,
      DayKind.thisYear => DateFormat.MMMd(l.localeName).format(date.toLocal()),
      DayKind.otherYear => DateFormat.yMMMd(
        l.localeName,
      ).format(date.toLocal()),
    };

String _unitName(AppLocalizations l, TimeUnit unit) => switch (unit) {
  TimeUnit.hours => l.formatHoursUnit,
  TimeUnit.minutes => l.formatMinutesUnit,
  TimeUnit.seconds => l.formatSecondsUnit,
};

/// 記録の時間を数と単位の組で（大きな数に小さな単位を添える表示用）：「1.08」「秒」。
List<(String, String)> formatDurationParts(
  AppLocalizations l,
  double seconds,
) => [
  for (final (value, unit) in recordTimeParts(seconds))
    (value, _unitName(l, unit)),
];

String _joinParts(AppLocalizations l, List<(String, String)> parts) => parts
    .map((p) => p.$1 + l.formatUnitSpace + p.$2)
    .join(l.formatTimeSeparator);

/// 記録の時間：「1.08秒」「1分15.50秒」（Swift 版の `Format.duration`）。
String formatDuration(AppLocalizations l, double seconds) =>
    _joinParts(l, formatDurationParts(l, seconds));

/// 練習時間の合計を整数の単位で：「18分32秒」（Swift 版の `Format.total`）。
String formatTotal(AppLocalizations l, double seconds) => _joinParts(l, [
  for (final (value, unit) in durationParts(seconds))
    (value, _unitName(l, unit)),
]);

/// 時刻：「09:05」（見る人の時刻で）。
String formatClock(String value) {
  final date = parseDate(value);
  return date == null ? value : DateFormat('HH:mm').format(date.toLocal());
}

/// 「今日 09:05」。読めない日付はそのまま返す。
String formatDate(AppLocalizations l, String value) {
  final date = parseDate(value);
  return date == null ? value : '${formatDay(l, date)} ${formatClock(value)}';
}

/// 「10月20日（火）」。
String formatDateWithWeekday(AppLocalizations l, DateTime date) {
  final local = date.toLocal();
  return l.formatDateWithWeekday(
    DateFormat.MMMd(l.localeName).format(local),
    DateFormat.E(l.localeName).format(local),
  );
}

/// 練習時間の合計を整数の単位で、数と単位の組に：「18」「分」「32」「秒」（Swift 版の `Format.totalParts`）。
List<(String, String)> formatTotalParts(AppLocalizations l, double seconds) => [
  for (final (value, unit) in durationParts(seconds))
    (value, _unitName(l, unit)),
];
