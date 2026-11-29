import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

import 'support/tokyo.dart';

/// typle-r の tests/dashboard.test.cjs を、同じ東京の暦で。
void main() {
  // 2026-09-27（日）21:00 JST
  final now = parseDate('2026-09-27T12:00:00Z')!;
  const words = [
    Word(display: 'a', input: 'a'),
    Word(display: 'b', input: 'b'),
  ];

  StoredRecord record(
    String date, [
    double time = 10,
    int? wordCount = 2,
    double? accuracy = 100,
  ]) => StoredRecord(
    id: '$date$time',
    time: time,
    date: date,
    mistakes: 0,
    accuracy: accuracy,
    wordCount: wordCount,
  );

  WordList list(String id, List<StoredRecord> records) => WordList(
    id: id,
    name: id,
    words: words,
    records: records,
    createdAt: '2026-09-01',
  );

  test('testWeeksStartOnLocalMonday', () {
    expect(
      isoString(startOfWeek(now, calendar: tokyoCalendar)),
      '2026-09-20T15:00:00.000Z',
    );
    final summary = summarize(
      [
        list('a', [
          record('2026-09-20T23:30:00Z'),
          record('2026-09-20T14:30:00Z'),
        ]),
      ],
      now: now,
      calendar: tokyoCalendar,
    );
    expect(summary.weekCount, 1);
  });

  test('testSummaryComparesWithLastWeekAndCountsStreak', () {
    final summary = summarize(
      [
        list('a', [
          record('2026-09-27T01:00:00Z', 30),
          record('2026-09-26T01:00:00Z', 30),
          record('2026-09-25T01:00:00Z', 30),
          record('2026-09-23T01:00:00Z', 30),
          record('2026-09-14T01:00:00Z', 20),
          record('2026-09-20T13:00:00Z', 20),
        ]),
      ],
      now: now,
      calendar: tokyoCalendar,
    );
    expect(summary.weekCount, 4);
    expect(summary.weekSeconds, 120);
    expect(summary.previousWeekCount, 1);
    expect(summary.previousWeekSeconds, 20);
    expect(summary.streak, 3);
    expect(summary.practicedToday, isTrue);
  });

  for (final (name, mode, time) in [
    ('testRecallRecordsCountForTheWeekButNotTrends', 'recall', 30.0),
    ('testWritingRecordsCountForTheWeekButNotTrends', 'writing', 40.0),
  ]) {
    test(name, () {
      final other = StoredRecord(
        id: 'r',
        time: time,
        date: '2026-09-27T01:00:00Z',
        mistakes: 0,
        accuracy: 10,
        wordCount: 2,
        mode: mode,
      );
      final lists = [
        list('a', [other]),
      ];
      expect(listTrends(lists), isEmpty);
      expect(
        nextLists(
          lists,
          now: now,
          calendar: tokyoCalendar,
        ).map((n) => n.reason),
        [const NextListNew()],
      );
      final summary = summarize(lists, now: now, calendar: tokyoCalendar);
      expect(summary.weekCount, 1);
      expect(summary.weekSeconds, time);
      expect(summary.streak, 1);
      expect(summary.accuracy, isNull);
    });
  }

  test('testStreakContinuesFromYesterday', () {
    final summary = summarize(
      [
        list('a', [
          record('2026-09-26T01:00:00Z'),
          record('2026-09-25T01:00:00Z'),
        ]),
      ],
      now: now,
      calendar: tokyoCalendar,
    );
    expect(summary.practicedToday, isFalse);
    expect(summary.streak, 2);
    expect(
      summarize(
        [
          list('a', [record('2026-09-24T01:00:00Z')]),
        ],
        now: now,
        calendar: tokyoCalendar,
      ).streak,
      0,
    );
  });

  test('testAccuracyAveragesLatestTen', () {
    final records = [
      for (var index = 0; index < 14; index++)
        record(
          isoString(
            DateTime.fromMillisecondsSinceEpoch(
              (1788998400 + index * 86400) * 1000,
              isUtc: true,
            ),
          ),
          10,
          2,
          index < 4 ? 80 : 90,
        ),
      record('2026-09-26T00:00:00Z', 10, 2, null),
    ];
    final accuracy = summarize(
      [list('a', records)],
      now: now,
      calendar: tokyoCalendar,
    ).accuracy!;
    expect(accuracy.recentCount, 10);
    expect(accuracy.recent, 90);
    expect(accuracy.change?.previous, 80);
    expect(accuracy.change?.previousCount, 4);
    expect(
      summarize(
        [
          list('a', [record('2026-09-26T00:00:00Z', 1, 2, null)]),
        ],
        now: now,
        calendar: tokyoCalendar,
      ).accuracy,
      isNull,
    );
  });

  test('testNextListsRotate', () {
    final lists = [
      list('new-1', []),
      list('new-2', []),
      list('stale-4', [record('2026-09-23T01:00:00Z')]),
      list('stale-9', [record('2026-09-18T01:00:00Z')]),
      list('weak', [
        record('2026-09-26T01:00:00Z', 10, 2, 70),
        record('2026-09-10T01:00:00Z', 10, 2, 100),
      ]),
      list('fine', [record('2026-09-26T01:00:00Z', 10, 2, 95)]),
      list('legacy', [const StoredRecord(time: 5, date: '2026/09/26 10:05')]),
    ];
    final picked = nextLists(lists, now: now, calendar: tokyoCalendar);
    expect(picked.map((n) => n.list.id), ['new-1', 'stale-9', 'weak']);
    expect(picked[1].reason, const NextListStale(days: 9));
    expect(picked[2].reason, const NextListAccuracy(accuracy: 85, count: 2));
    expect(
      nextLists(
        lists,
        now: now,
        limit: 6,
        calendar: tokyoCalendar,
      ).map((n) => n.list.id),
      ['new-1', 'stale-9', 'weak', 'new-2', 'stale-4'],
    );
    expect(
      nextLists(
        [
          list('x', [record('2026-09-25T14:59:00Z')]),
        ],
        now: now,
        calendar: tokyoCalendar,
      ).length,
      0,
    );
    expect(
      nextLists(
        [
          list('x', [record('2026-09-24T14:59:00Z')]),
        ],
        now: now,
        calendar: tokyoCalendar,
      ).first.reason,
      const NextListStale(days: 3),
    );
  });

  test('testTrendsUseSecondsPerWord', () {
    final trends = listTrends([
      list('older', [record('2026-09-20T01:00:00Z')]),
      list('recent', [
        record('2026-09-26T01:00:00Z', 8, 4, 95),
        record('2026-09-24T01:00:00Z', 6, 2, 90),
        const StoredRecord(time: 9, date: '2026-09-22T01:00:00Z'),
        record('2026-09-25T01:00:00Z', 5, 2, 100),
      ]),
      list('empty', []),
    ]);
    expect(trends.map((t) => t.list.id), ['recent', 'older']);
    final recent = trends[0];
    expect(recent.count, 4);
    expect(recent.speed.points.map((p) => p.value), [3, 2.5, 2]);
    expect(recent.accuracy.points.map((p) => p.value), [90, 100, 95]);
    expect(
      recent.speed.change,
      const Change(recent: 2.25, recentCount: 2, previous: 3, previousCount: 1),
    );
    expect(recent.best.accuracy, 100);
    expect(trends[1].speed.change, isNull);
  });

  test('testTrendsKeepTwentyPoints', () {
    final records = [
      for (var index = 0; index < 25; index++)
        record(
          isoString(
            DateTime.fromMillisecondsSinceEpoch(
              (1788220800 + index * 86400) * 1000,
              isUtc: true,
            ),
          ),
          (index + 1).toDouble(),
          1,
        ),
    ];
    final trend = listTrends([list('a', records)])[0];
    expect(trend.speed.points.length, 20);
    expect(trend.speed.points[0].value, 6);
    expect(
      trend.speed.change,
      const Change(recent: 23, recentCount: 5, previous: 18, previousCount: 5),
    );
  });

  test('testChartScales', () {
    expect(
      speedScale([1.42, 1.92]),
      Scale(domain: (1, 2), ticks: [2, 1.5, 1], decimals: 1),
    );
    expect(
      speedScale([2.6, 3.5]),
      Scale(domain: (2.5, 3.5), ticks: [3.5, 3, 2.5], decimals: 1),
    );
    expect(speedScale([0.31, 0.33]).ticks, [0.34, 0.32, 0.3]);
    expect(speedScale([0, 0]).domain.$2, 0.01);
    for (final values in [
      [1.42, 1.92],
      [2.6, 3.5],
      [0.31, 0.33],
      [7.0, 70.0],
      [0.0, 0.0],
    ]) {
      final domain = speedScale(values).domain;
      final low = values.reduce((a, b) => a < b ? a : b);
      final high = values.reduce((a, b) => a > b ? a : b);
      expect(domain.$1 <= low && domain.$2 >= high, isTrue, reason: '$values');
    }
    expect(accuracyScale([92, 98]).ticks, [100, 90, 80]);
    expect(accuracyScale([55, 98]).ticks, [100, 75, 50]);
  });

  test('testDurationsAndDays', () {
    expect(durationParts(45.4).map((p) => p.$1), ['45']);
    expect(durationParts(1112).map((p) => p.$1), ['18', '32']);
    expect(durationParts(3725).map((p) => p.$1), ['1', '2']);
    expect(
      dayKind(
        parseDate('2026-09-27T00:30:00Z')!,
        now: now,
        calendar: tokyoCalendar,
      ),
      DayKind.today,
    );
    expect(
      dayKind(
        parseDate('2026-09-26T14:30:00Z')!,
        now: now,
        calendar: tokyoCalendar,
      ),
      DayKind.yesterday,
    );
    expect(
      dayKind(
        parseDate('2026-09-19T01:00:00Z')!,
        now: now,
        calendar: tokyoCalendar,
      ),
      DayKind.thisYear,
    );
    expect(
      dayKind(
        parseDate('2025-12-31T01:00:00Z')!,
        now: now,
        calendar: tokyoCalendar,
      ),
      DayKind.otherYear,
    );
  });

  test('先週の同じ時点は夏時間をまたいでも暦の時刻で測る', () {
    // 2026-03-08 に夏時間が始まる。now は 3/12 12:00 EDT（16:00Z）、先週の同じ時点は 3/5 12:00 EST（17:00Z）。
    final nyNow = DateTime.utc(2026, 3, 12, 16);
    int previous(String date) => summarize(
      [
        list('a', [record(date)]),
      ],
      now: nyNow,
      calendar: newYorkCalendar,
    ).previousWeekCount;
    expect(previous('2026-03-05T16:30:00Z'), 1); // 11:30 EST：経過で測ると外れる
    expect(previous('2026-03-05T17:00:00Z'), 1); // ちょうど境目は含む
    expect(previous('2026-03-05T17:00:01Z'), 0);
  });

  group('夏時間の当日を含む先週の同じ時点', () {
    int previous(String now, String date) => summarize(
      [
        list('a', [record(date)]),
      ],
      now: parseDate(now),
      calendar: newYorkCalendar,
    ).previousWeekCount;

    test('now が夏時間に入る日（3/8）の午後でも暦の時刻で測る', () {
      // now は 3/8 15:00 EDT（19:00Z）。日の始まりからの経過は 14 時間だが、暦では 15 時間。
      // 先週の同じ時点は 3/1 15:00 EST（20:00Z）。経過で足すと 19:00Z になり、境目の手前が外れる。
      const now = '2026-03-08T19:00:00Z';
      expect(previous(now, '2026-03-01T19:30:00Z'), 1); // 14:30 EST
      expect(previous(now, '2026-03-01T20:00:00Z'), 1); // ちょうど境目は含む
      expect(previous(now, '2026-03-01T20:00:01Z'), 0);
    });

    test('先週の同じ時点が夏時間に入る日（3/8）にあっても暦の時刻で測る', () {
      // now は 3/15 12:00 EDT（16:00Z）。先週の同じ時点は 3/8 12:00 EDT（16:00Z）。
      // 先週の日の始まり（3/8 00:00 EST = 05:00Z）に経過の 12 時間を足すと 17:00Z になり、境目の先が入ってしまう。
      const now = '2026-03-15T16:00:00Z';
      expect(previous(now, '2026-03-08T15:30:00Z'), 1); // 11:30 EDT
      expect(previous(now, '2026-03-08T16:00:00Z'), 1);
      expect(
        previous(now, '2026-03-08T16:30:00Z'),
        0,
      ); // 12:30 EDT：経過で足すと入ってしまう
    });
  });

  // Swift 版 WeakWordsTests の testWordMeaning（src/lib/landing.ts の wordMeaning）。
  test('wordMeaning は「表示 / 意味」の注釈から意味を取り、ほかは注釈のまま', () {
    expect(wordMeaning(display: 'cat', annotation: ' cat / 猫 '), '猫');
    expect(wordMeaning(display: 'cat', annotation: 'cat/猫'), '猫');
    expect(wordMeaning(display: 'cat', annotation: '猫'), '猫');
    expect(wordMeaning(display: 'cat', annotation: 'category'), 'category');
    expect(wordMeaning(display: '', annotation: ' / x '), '/ x');
  });
}
