import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

import 'support/tokyo.dart';

void main() {
  test('testStoredForms', () {
    expect(
      parseDate('2026-10-10T02:00:00.000Z')!.millisecondsSinceEpoch,
      1791597600000,
    );
    expect(
      parseDate('2026-10-10T11:00:00+09:00')!.millisecondsSinceEpoch,
      1791597600000,
    );
    expect(parseDate('2026-10-10')!.millisecondsSinceEpoch, 1791590400000);
    expect(parseDate('2024/09/22 10:05'), isNotNull);
    expect(parseDate('2026-09-26T03:01:23.866446Z'), isNotNull);
    expect(parseDate('abc'), isNull);
    expect(
      isoString(
        DateTime.fromMillisecondsSinceEpoch(1791597600000, isUtc: true),
      ),
      '2026-10-10T02:00:00.000Z',
    );
  });

  test('日付だけは UTC', () {
    expect(parseDate('2026-10-10'), DateTime.utc(2026, 10, 10));
    expect(parseDate('2026-10-10')!.isUtc, isTrue);
  });

  test('ゾーンのない時刻はローカル', () {
    expect(parseDate('2026-10-10T09:00'), DateTime(2026, 10, 10, 9).toUtc());
    expect(
      parseDate('2026-10-10T09:00:30'),
      DateTime(2026, 10, 10, 9, 0, 30).toUtc(),
    );
    expect(
      parseDate('2026-10-10T09:00:30.5'),
      DateTime(2026, 10, 10, 9, 0, 30, 500).toUtc(),
    );
    expect(parseDate('2026/1/2 3:04'), DateTime(2026, 1, 2, 3, 4).toUtc());
    expect(
      parseDate('2026/1/2 3:04:05'),
      DateTime(2026, 1, 2, 3, 4, 5).toUtc(),
    );
    expect(parseDate('2026/1/2'), DateTime(2026, 1, 2).toUtc());
  });

  test('小数は3桁に切る', () {
    final d = parseDate('2026-10-10T03:01:23.866446Z')!;
    expect(d, DateTime.utc(2026, 10, 10, 3, 1, 23, 866));
    expect(
      parseDate('2026-10-10T03:01:23.8Z'),
      DateTime.utc(2026, 10, 10, 3, 1, 23, 800),
    );
  });

  test('秒のないゾーン付き', () {
    expect(parseDate('2026-10-10T11:00+09:00'), DateTime.utc(2026, 10, 10, 2));
    expect(parseDate('2026-10-10T02:00Z'), DateTime.utc(2026, 10, 10, 2));
  });

  test('範囲外は null', () {
    expect(parseDate('2026-13-01'), isNull);
    expect(parseDate('2026-02-30'), isNull);
    expect(parseDate('2026-10-10T25:00:00Z'), isNull);
    expect(parseDate('2026/2/30'), isNull);
    expect(parseDate(''), isNull);
    expect(parseDate('2026-10-10 '), isNull);
  });

  test('isoString と timeOf', () {
    expect(
      isoString(DateTime.utc(2026, 10, 10, 2)),
      '2026-10-10T02:00:00.000Z',
    );
    expect(
      isoString(DateTime.utc(2026, 10, 10, 2, 0, 0, 123, 456)),
      '2026-10-10T02:00:00.123Z',
    );
    expect(timeOf('2026-10-10T02:00:00.000Z'), 1791597600000.0);
    expect(timeOf('abc'), 0.0);
  });

  test('DayCalendar（東京）', () {
    final instant = DateTime.utc(2026, 10, 10, 16); // 東京では 10/11 01:00 日曜
    expect(tokyoCalendar.startOfDay(instant), DateTime.utc(2026, 10, 10, 15));
    expect(tokyoCalendar.weekday(instant), DateTime.sunday);
    expect(
      tokyoCalendar.addDays(DateTime.utc(2026, 10, 10, 15), 1),
      DateTime.utc(2026, 10, 11, 15),
    );
    expect(
      tokyoCalendar.addDays(DateTime.utc(2026, 10, 10, 15), -1),
      DateTime.utc(2026, 10, 9, 15),
    );
    // 東京の 10/10 23:59 と 10/11 00:01 は 1 日違い。UTC では同じ日。
    expect(
      tokyoCalendar.daysBetween(
        DateTime.utc(2026, 10, 10, 14, 59),
        DateTime.utc(2026, 10, 10, 15, 1),
      ),
      1,
    );
    expect(
      tokyoCalendar.daysBetween(
        DateTime.utc(2026, 10, 10, 15, 1),
        DateTime.utc(2026, 10, 10, 14, 59),
      ),
      -1,
    );
    expect(tokyoCalendar.year(DateTime.utc(2026, 12, 31, 15)), 2027);
  });

  test('addDaysKeepingTime は夏時間をまたいでも暦の時刻を保つ', () {
    // 2026-03-08 に夏時間が始まる。3/12 12:00 EDT の 7 日前は 3/5 12:00 EST で、経過では 168 時間でなく 169 時間前。
    final now = DateTime.utc(2026, 3, 12, 16);
    expect(
      newYorkCalendar.addDaysKeepingTime(now, -7),
      DateTime.utc(2026, 3, 5, 17),
    );
    expect(
      tokyoCalendar.addDaysKeepingTime(DateTime.utc(2026, 10, 10, 16), 1),
      DateTime.utc(2026, 10, 11, 16),
    );
  });

  test('LocalDayCalendar は端末のローカル時刻', () {
    const cal = LocalDayCalendar();
    final noon = DateTime(2026, 10, 10, 12).toUtc();
    expect(cal.startOfDay(noon), DateTime(2026, 10, 10).toUtc());
    expect(cal.weekday(noon), DateTime.saturday);
    expect(
      cal.addDays(DateTime(2026, 10, 10).toUtc(), 2),
      DateTime(2026, 10, 12).toUtc(),
    );
    expect(
      cal.daysBetween(
        DateTime(2026, 10, 10, 23, 59).toUtc(),
        DateTime(2026, 10, 12, 0, 1).toUtc(),
      ),
      2,
    );
    expect(cal.year(DateTime(2026, 1, 1).toUtc()), 2026);
  });
}
