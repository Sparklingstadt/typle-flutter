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
