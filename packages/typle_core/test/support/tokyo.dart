import 'package:timezone/data/latest.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:typle_core/typle_core.dart';

bool _ready = false;

/// Asia/Tokyo で日を区切る DayCalendar（テスト用。Task 7 でも使う）。
class TokyoCalendar implements DayCalendar {
  TokyoCalendar() {
    if (!_ready) {
      initializeTimeZones();
      _ready = true;
    }
    _location = tz.getLocation('Asia/Tokyo');
  }

  late final tz.Location _location;

  tz.TZDateTime _at(DateTime instant) => tz.TZDateTime.from(instant, _location);

  @override
  DateTime startOfDay(DateTime instant) {
    final t = _at(instant);
    return tz.TZDateTime(_location, t.year, t.month, t.day).toUtc();
  }

  @override
  int weekday(DateTime instant) => _at(instant).weekday;

  @override
  DateTime addDays(DateTime dayStart, int days) {
    final t = _at(dayStart);
    return tz.TZDateTime(_location, t.year, t.month, t.day + days).toUtc();
  }

  @override
  int daysBetween(DateTime from, DateTime to) {
    final a = _at(from), b = _at(to);
    return DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
  }

  @override
  int year(DateTime instant) => _at(instant).year;
}

final DayCalendar tokyoCalendar = TokyoCalendar();
