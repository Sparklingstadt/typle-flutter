// Typle が保存する日付の形（typle-r の Date.parse で読む）：自分の記録は toISOString、
// サンプルや ISO 以前のリストはスラッシュ形。Date.parse と同じく、時刻のない日付は UTC、
// ゾーンのない時刻は端末のローカル。

final _iso = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})(?::(\d{2})(?:\.(\d+))?)?(Z|[+-]\d{2}:\d{2})?$',
);
final _dateOnly = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
final _slash = RegExp(
  r'^(\d{4})/(\d{1,2})/(\d{1,2})(?: (\d{1,2}):(\d{2})(?::(\d{2}))?)?$',
);

/// 保存された日付を読む。Typle が受け付けない形なら null。
DateTime? parseDate(String value) {
  final iso = _iso.firstMatch(value);
  if (iso != null) {
    final zone = iso[8];
    final second = iso[6];
    // ゾーン付きは「秒あり」か「秒なし」、ゾーンなしは秒の有無を問わない。
    final y = int.parse(iso[1]!),
        mo = int.parse(iso[2]!),
        d = int.parse(iso[3]!);
    final h = int.parse(iso[4]!), mi = int.parse(iso[5]!);
    final s = second == null ? 0 : int.parse(second);
    // Go や Python は9桁まで書くので、ミリ秒（3桁）に切る。
    final ms = iso[7] == null ? 0 : int.parse(('${iso[7]!}00').substring(0, 3));
    if (zone != null) {
      final utc = _build(y, mo, d, h, mi, s, ms, utc: true);
      if (utc == null) return null;
      if (zone == 'Z') return utc;
      final sign = zone[0] == '-' ? -1 : 1;
      final oh = int.parse(zone.substring(1, 3)),
          om = int.parse(zone.substring(4, 6));
      if (oh > 23 || om > 59) return null;
      return utc.subtract(Duration(minutes: sign * (oh * 60 + om)));
    }
    return _build(y, mo, d, h, mi, s, ms, utc: false);
  }
  final date = _dateOnly.firstMatch(value);
  if (date != null) {
    return _build(
      int.parse(date[1]!),
      int.parse(date[2]!),
      int.parse(date[3]!),
      0,
      0,
      0,
      0,
      utc: true,
    );
  }
  final slash = _slash.firstMatch(value);
  if (slash != null) {
    return _build(
      int.parse(slash[1]!),
      int.parse(slash[2]!),
      int.parse(slash[3]!),
      slash[4] == null ? 0 : int.parse(slash[4]!),
      slash[5] == null ? 0 : int.parse(slash[5]!),
      slash[6] == null ? 0 : int.parse(slash[6]!),
      0,
      utc: false,
    );
  }
  return null;
}

/// 範囲外（2月30日・25時など）は null。ローカルの時刻は UTC にして返す。
DateTime? _build(
  int y,
  int mo,
  int d,
  int h,
  int mi,
  int s,
  int ms, {
  required bool utc,
}) {
  final date = utc
      ? DateTime.utc(y, mo, d, h, mi, s, ms)
      : DateTime(y, mo, d, h, mi, s, ms);
  if (date.year != y ||
      date.month != mo ||
      date.day != d ||
      date.hour != h ||
      date.minute != mi ||
      date.second != s) {
    return null;
  }
  return date.toUtc();
}

/// `Date.prototype.toISOString`：ミリ秒つきの UTC。例：`2026-10-10T02:00:00.000Z`。
String isoString(DateTime date) => DateTime.fromMillisecondsSinceEpoch(
  date.millisecondsSinceEpoch,
  isUtc: true,
).toIso8601String();

/// 保存された日付の 1970 年からのミリ秒。読めなければ 0（記録は読むときに検証済み）。
double timeOf(String value) =>
    (parseDate(value)?.millisecondsSinceEpoch ?? 0).toDouble();

/// 日の区切りの規則。既定は端末のローカル時刻。テストはゾーンを決めた実装を渡す。
/// 返す時刻はどれも UTC。
abstract class DayCalendar {
  /// [instant] を含む日の始まり。
  DateTime startOfDay(DateTime instant);

  /// 月曜 1 〜 日曜 7（Dart の `DateTime.weekday` と同じ）。
  int weekday(DateTime instant);

  /// [dayStart]（日の始まり）から [days] 日あとの日の始まり。
  DateTime addDays(DateTime dayStart, int days);

  /// [instant] と同じ暦の時刻（時分秒）で [days] 日あとの時刻（Swift の `date(byAdding: .day)`）。
  /// 夏時間をまたぐと経過時間は 24 時間ずつにならない。
  DateTime addDaysKeepingTime(DateTime instant, int days);

  /// [from] の日から [to] の日までの日数（暦の日で数える。同じ日なら 0）。
  int daysBetween(DateTime from, DateTime to);

  /// [instant] の暦の年。
  int year(DateTime instant);
}

class LocalDayCalendar implements DayCalendar {
  const LocalDayCalendar();

  @override
  DateTime startOfDay(DateTime instant) {
    final l = instant.toLocal();
    return DateTime(l.year, l.month, l.day).toUtc();
  }

  @override
  int weekday(DateTime instant) => instant.toLocal().weekday;

  @override
  DateTime addDays(DateTime dayStart, int days) {
    final l = dayStart.toLocal();
    return DateTime(l.year, l.month, l.day + days).toUtc();
  }

  @override
  DateTime addDaysKeepingTime(DateTime instant, int days) {
    final l = instant.toLocal();
    return DateTime(
      l.year,
      l.month,
      l.day + days,
      l.hour,
      l.minute,
      l.second,
      l.millisecond,
    ).toUtc();
  }

  @override
  int daysBetween(DateTime from, DateTime to) {
    final a = from.toLocal(), b = to.toLocal();
    return DateTime.utc(
      b.year,
      b.month,
      b.day,
    ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
  }

  @override
  int year(DateTime instant) => instant.toLocal().year;
}
