import 'dart:math';

import 'package:collection/collection.dart';

import 'dates.dart';
import 'models.dart';
import 'records.dart';
import 'support.dart';

// src/lib/dashboard.ts。記録は UTC の時刻で持ち、ここでの日と週の境目はどれも見る人の暦に従う。
// テストは自分の DayCalendar を渡して暦を決める。

const staleDays = 3;
const lowAccuracy = 90.0;
const _dashboardTrendPoints = 20;

const _defaultCalendar = LocalDayCalendar();

DateTime _instant(double millis) =>
    DateTime.fromMillisecondsSinceEpoch(millis.toInt(), isUtc: true);

/// [date] を含む週の月曜 0:00。
DateTime startOfWeek(DateTime date, {DayCalendar? calendar}) {
  final cal = calendar ?? _defaultCalendar;
  final day = cal.startOfDay(date);
  return cal.addDays(day, -(cal.weekday(day) - 1));
}

List<StoredRecord> _newestFirst(List<StoredRecord> records) =>
    stableSorted(records, (a, b) => timeOf(b.date).compareTo(timeOf(a.date)));

double _average(Iterable<double> values) =>
    values.reduce((a, b) => a + b) / values.length;

class Change {
  final double recent;
  final int recentCount;
  final double previous;
  final int previousCount;

  const Change({
    required this.recent,
    required this.recentCount,
    required this.previous,
    required this.previousCount,
  });

  @override
  bool operator ==(Object other) =>
      other is Change &&
      other.recent == recent &&
      other.recentCount == recentCount &&
      other.previous == previous &&
      other.previousCount == previousCount;

  @override
  int get hashCode => Object.hash(recent, recentCount, previous, previousCount);

  @override
  String toString() => 'Change($recent/$recentCount, $previous/$previousCount)';
}

Change? _change(
  List<double> newest, {
  required int recentCount,
  required int previousCount,
}) {
  if (recentCount <= 0 || previousCount <= 0) {
    return null;
  }
  return Change(
    recent: _average(newest.take(recentCount)),
    recentCount: recentCount,
    previous: _average(newest.skip(recentCount).take(previousCount)),
    previousCount: previousCount,
  );
}

class DashboardSummary {
  final DateTime weekStart;
  final int weekCount;
  final int previousWeekCount;
  final double weekSeconds;
  final double previousWeekSeconds;
  final int streak;
  final bool practicedToday;
  final ({double recent, int recentCount, Change? change})? accuracy;

  const DashboardSummary({
    required this.weekStart,
    required this.weekCount,
    required this.previousWeekCount,
    required this.weekSeconds,
    required this.previousWeekSeconds,
    required this.streak,
    required this.practicedToday,
    required this.accuracy,
  });
}

DashboardSummary summarize(
  List<WordList> lists, {
  DateTime? now,
  DayCalendar? calendar,
}) {
  final cal = calendar ?? _defaultCalendar;
  final current = now ?? DateTime.now().toUtc();
  final records = [for (final l in lists) ...l.records];
  final weekStart = startOfWeek(current, calendar: cal);
  List<StoredRecord> between(DateTime from, DateTime to) {
    final lo = from.millisecondsSinceEpoch, hi = to.millisecondsSinceEpoch;
    return [
      for (final r in records)
        if (timeOf(r.date) >= lo && timeOf(r.date) <= hi) r,
    ];
  }

  final week = between(
    weekStart,
    cal.addDays(weekStart, 7).subtract(const Duration(milliseconds: 1)),
  );
  // 先週の同じ時点と比べる。月曜に一週間まるごとと比べないため。
  final today = cal.startOfDay(current);
  final previousWeek = between(
    cal.addDays(weekStart, -7),
    cal.addDaysKeepingTime(current, -7),
  );
  final days = {
    for (final r in records)
      cal.startOfDay(_instant(timeOf(r.date))).millisecondsSinceEpoch,
  };
  final practicedToday = days.contains(today.millisecondsSinceEpoch);
  var streak = 0;
  var day = practicedToday ? today : cal.addDays(today, -1);
  while (days.contains(day.millisecondsSinceEpoch)) {
    streak++;
    day = cal.addDays(day, -1);
  }
  final newest = [
    for (final r in _newestFirst(recordsOfMode(records, PracticeMode.normal)))
      if (r.accuracy != null) r.accuracy!,
  ];
  final recentCount = min(10, newest.length);
  return DashboardSummary(
    weekStart: weekStart,
    weekCount: week.length,
    previousWeekCount: previousWeek.length,
    weekSeconds: week.fold(0.0, (sum, r) => sum + r.time),
    previousWeekSeconds: previousWeek.fold(0.0, (sum, r) => sum + r.time),
    streak: streak,
    practicedToday: practicedToday,
    accuracy: recentCount > 0
        ? (
            recent: _average(newest.take(recentCount)),
            recentCount: recentCount,
            change: _change(
              newest,
              recentCount: recentCount,
              previousCount: min(10, newest.length - recentCount),
            ),
          )
        : null,
  );
}

sealed class NextListReason {
  const NextListReason();
}

class NextListNew extends NextListReason {
  const NextListNew();

  @override
  bool operator ==(Object other) => other is NextListNew;

  @override
  int get hashCode => 0;
}

class NextListStale extends NextListReason {
  final int days;

  const NextListStale({required this.days});

  @override
  bool operator ==(Object other) =>
      other is NextListStale && other.days == days;

  @override
  int get hashCode => Object.hash('stale', days);
}

class NextListAccuracy extends NextListReason {
  final double accuracy;
  final int count;

  const NextListAccuracy({required this.accuracy, required this.count});

  @override
  bool operator ==(Object other) =>
      other is NextListAccuracy &&
      other.accuracy == accuracy &&
      other.count == count;

  @override
  int get hashCode => Object.hash('accuracy', accuracy, count);
}

class NextList {
  final WordList list;
  final DateTime? lastPracticed;
  final NextListReason reason;

  const NextList({
    required this.list,
    required this.lastPracticed,
    required this.reason,
  });

  String get id => list.id;
}

/// 次に練習するリスト：まだ使っていないもの、何日も練習していないもの、最近の正確さが低いものを順に取る。
List<NextList> nextLists(
  List<WordList> lists, {
  DateTime? now,
  int limit = 3,
  DayCalendar? calendar,
}) {
  final cal = calendar ?? _defaultCalendar;
  final current = now ?? DateTime.now().toUtc();
  final groups = <List<NextList>>[[], [], []];
  for (final list in lists) {
    final records = _newestFirst(
      recordsOfMode(list.records, PracticeMode.normal),
    );
    if (records.isEmpty) {
      groups[0].add(
        NextList(list: list, lastPracticed: null, reason: const NextListNew()),
      );
      continue;
    }
    final lastPracticed = _instant(timeOf(records.first.date));
    final days = cal.daysBetween(lastPracticed, current);
    if (days >= staleDays) {
      groups[1].add(
        NextList(
          list: list,
          lastPracticed: lastPracticed,
          reason: NextListStale(days: days),
        ),
      );
      continue;
    }
    final recent = [
      for (final r in records)
        if (r.accuracy != null) r.accuracy!,
    ].take(5).toList();
    if (recent.isNotEmpty && _average(recent) < lowAccuracy) {
      groups[2].add(
        NextList(
          list: list,
          lastPracticed: lastPracticed,
          reason: NextListAccuracy(
            accuracy: _average(recent),
            count: recent.length,
          ),
        ),
      );
    }
  }
  int days(NextList item) => switch (item.reason) {
    NextListStale(:final days) => days,
    _ => 0,
  };
  double accuracy(NextList item) => switch (item.reason) {
    NextListAccuracy(:final accuracy) => accuracy,
    _ => 0,
  };
  groups[1] = stableSorted(groups[1], (a, b) => days(b).compareTo(days(a)));
  groups[2] = stableSorted(
    groups[2],
    (a, b) => accuracy(a).compareTo(accuracy(b)),
  );
  // 理由ごとに順に取り、使っていないリストが山ほどあっても放ったらかしや苦手なリストが隠れないようにする。
  final picked = <NextList>[];
  var index = 0;
  while (picked.length < limit && groups.any((g) => index < g.length)) {
    for (final group in groups) {
      if (index < group.length && picked.length < limit) {
        picked.add(group[index]);
      }
    }
    index++;
  }
  return picked;
}

class TrendPoint {
  final String date;
  final double value;

  const TrendPoint({required this.date, required this.value});

  @override
  bool operator ==(Object other) =>
      other is TrendPoint && other.date == date && other.value == value;

  @override
  int get hashCode => Object.hash(date, value);
}

class Trend {
  final List<TrendPoint> points;
  final Change? change;

  const Trend({required this.points, required this.change});

  @override
  bool operator ==(Object other) =>
      other is Trend &&
      const ListEquality<TrendPoint>().equals(other.points, points) &&
      other.change == change;

  @override
  int get hashCode =>
      Object.hash(const ListEquality<TrendPoint>().hash(points), change);
}

class ListTrend {
  final WordList list;
  final int count;
  final DateTime lastPracticed;
  final Trend speed;
  final Trend accuracy;
  final StoredRecord best;

  const ListTrend({
    required this.list,
    required this.count,
    required this.lastPracticed,
    required this.speed,
    required this.accuracy,
    required this.best,
  });

  String get id => list.id;
}

Trend _trend(List<TrendPoint> points) {
  final newest = [for (final p in points.reversed) p.value];
  final recentCount = min(5, (newest.length + 1) ~/ 2);
  return Trend(
    points: points.length > _dashboardTrendPoints
        ? points.sublist(points.length - _dashboardTrendPoints)
        : points,
    change: _change(
      newest,
      recentCount: recentCount,
      previousCount: min(5, newest.length - recentCount),
    ),
  );
}

List<ListTrend> listTrends(List<WordList> lists) {
  final trends = [
    for (final list in lists)
      if (recordsOfMode(list.records, PracticeMode.normal).isNotEmpty)
        _listTrend(list),
  ];
  return stableSorted(
    trends,
    (a, b) => b.lastPracticed.compareTo(a.lastPracticed),
  );
}

ListTrend _listTrend(WordList list) {
  final records = _newestFirst(recordsOfMode(list.records, PracticeMode.normal))
      .reversed
      .toList();
  return ListTrend(
    list: list,
    count: records.length,
    lastPracticed: _instant(timeOf(records.last.date)),
    // 一語あたりの秒なら、語を足したり減らしたりしても比べられる。
    speed: _trend([
      for (final r in records)
        if (r.wordCount != null)
          TrendPoint(date: r.date, value: r.time / r.wordCount!),
    ]),
    accuracy: _trend([
      for (final r in records)
        if (r.accuracy != null) TrendPoint(date: r.date, value: r.accuracy!),
    ]),
    best: listBest(list)!,
  );
}

class Scale {
  final (double, double) domain;
  final List<double> ticks;
  final int decimals;

  const Scale({
    required this.domain,
    required this.ticks,
    required this.decimals,
  });

  @override
  bool operator ==(Object other) =>
      other is Scale &&
      other.domain == domain &&
      const ListEquality<double>().equals(other.ticks, ticks) &&
      other.decimals == decimals;

  @override
  int get hashCode =>
      Object.hash(domain, const ListEquality<double>().hash(ticks), decimals);

  @override
  String toString() => 'Scale($domain, $ticks, $decimals)';
}

double _tidy(double value) => (value * 1e6).roundToDouble() / 1e6;

/// log10 の切り捨て。`log(x) / ln10` は 1000 で 2.9999999999999996 になるので、べきで確かめ直す。
double _floorLog10(double value) {
  var power = (log(value) / ln10).floor();
  if (pow(10.0, power + 1) <= value) {
    power++;
  } else if (pow(10.0, power) > value) {
    power--;
  }
  return power.toDouble();
}

double _niceStep(double value) {
  final power = pow(10.0, _floorLog10(value)).toDouble();
  final fraction = value / power;
  return _tidy(
    (fraction <= 1
            ? 1
            : fraction <= 2
            ? 2
            : fraction <= 2.5
            ? 2.5
            : fraction <= 5
            ? 5
            : 10) *
        power,
  );
}

int _decimals(double step) {
  var text = step.toString();
  if (text.endsWith('.0')) {
    text = text.substring(0, text.length - 2);
  }
  final parts = text.split('.').where((s) => s.isNotEmpty).toList();
  return parts.length > 1 ? parts[1].length : 0;
}

Scale speedScale(List<double> values) {
  final low0 = values.isEmpty ? 0.0 : values.reduce(min);
  final high = values.isEmpty ? 0.0 : values.reduce(max);
  var step = _niceStep(max(max(high - low0, high * 0.1), 0.01) / 2);
  var low = _tidy((low0 / step).floorToDouble() * step);
  while (_tidy(low + step * 2) < high) {
    step = _niceStep(step * 1.001);
    low = _tidy((low0 / step).floorToDouble() * step);
  }
  return Scale(
    domain: (low, _tidy(low + step * 2)),
    ticks: [_tidy(low + step * 2), _tidy(low + step), low],
    decimals: _decimals(step),
  );
}

Scale accuracyScale(List<double> values) {
  final lowest = values.isEmpty ? 0.0 : values.reduce(min);
  final low = max(0.0, min(80.0, (lowest / 10).floorToDouble() * 10));
  return Scale(
    domain: (low, 100),
    ticks: [100, (low + 100) / 2, low],
    decimals: 0,
  );
}

/// 練習時間の合計を整数の単位で。例：18 分 32 秒。
List<(String, TimeUnit)> durationParts(double seconds) {
  final total = seconds.round();
  if (total < 60) {
    return [('$total', TimeUnit.seconds)];
  }
  if (total < 3600) {
    return [
      ('${total ~/ 60}', TimeUnit.minutes),
      ('${total % 60}', TimeUnit.seconds),
    ];
  }
  return [
    ('${total ~/ 3600}', TimeUnit.hours),
    ('${total % 3600 ~/ 60}', TimeUnit.minutes),
  ];
}

enum DayKind { today, yesterday, thisYear, otherYear }

/// 今日と並べた日の読み方：今日と昨日は名前で、ほかの日は日付で。年は今年と違うときだけ付ける。
DayKind dayKind(DateTime date, {DateTime? now, DayCalendar? calendar}) {
  final cal = calendar ?? _defaultCalendar;
  final current = now ?? DateTime.now().toUtc();
  final days = cal.daysBetween(date, current);
  if (days == 0) {
    return DayKind.today;
  }
  if (days == 1) {
    return DayKind.yesterday;
  }
  return cal.year(date) == cal.year(current)
      ? DayKind.thisYear
      : DayKind.otherYear;
}

/// リストの苦手な単語を数える直近の回数（通常と思い出して打つ）（WEAK_RUNS）。
const weakRuns = 10;
const _maxWeakLists = 3;

class WeakWord {
  final Word word;

  /// 数えた回のうち、間違えた回数。
  final int runs;

  /// その回での間違いの数。
  final int count;

  const WeakWord({required this.word, required this.runs, required this.count});

  @override
  bool operator ==(Object other) =>
      other is WeakWord &&
      other.word == word &&
      other.runs == runs &&
      other.count == count;

  @override
  int get hashCode => Object.hash(word, runs, count);

  @override
  String toString() => 'WeakWord($word, runs: $runs, count: $count)';
}

class WeakList {
  final WordList list;
  final List<WeakWord> words;

  const WeakList({required this.list, required this.words});

  @override
  bool operator ==(Object other) =>
      other is WeakList &&
      other.list == list &&
      const ListEquality<WeakWord>().equals(other.words, words);

  @override
  int get hashCode => Object.hash(list, Object.hashAll(words));

  @override
  String toString() => 'WeakList(${list.id}, $words)';
}

/// リストの直近 [weakRuns] 回で間違えた単語：間違えた回が多い順、次に間違いが多い順、次にリストの順。
/// 手書きの回は除く（書かなかった単語は打ち間違えた単語でない）。リストにない単語も除く。リストに二度出る単語は
/// 最初の一つとして一度だけ数える。
///
/// 苦手な単語だけの練習（`list.weakReview`）を終えると、そこからやり直す：それまでの回は数えず、その練習を間違えた
/// 単語とともに 1 回として数える。そこで正しく打てた単語はもう苦手でなく、間違えた単語は残る。
List<WeakWord> weakWords(WordList list) {
  final review = list.weakReview;
  final since = review == null ? double.negativeInfinity : timeOf(review.date);
  final runs = <List<MissedWord>?>[
    for (final r in _newestFirst([
      for (final r in list.records)
        if (recordMode(r) != PracticeMode.writing && timeOf(r.date) > since) r,
    ]).take(weakRuns))
      r.missed,
    if (review != null) review.missed,
  ];
  final tally = <String, (int, int)>{};
  for (final missed in runs) {
    for (final item in missed ?? const <MissedWord>[]) {
      final entry = tally[item.word] ?? (0, 0);
      tally[item.word] = (entry.$1 + 1, entry.$2 + item.count);
    }
  }
  final seen = <String>{};
  final found = <(Word, int, int, int)>[];
  for (final (index, word) in list.words.indexed) {
    final entry = tally[word.input];
    if (entry == null || !seen.add(word.input)) {
      continue;
    }
    found.add((word, index, entry.$1, entry.$2));
  }
  return [
    for (final f in stableSorted(found, (a, b) {
      if (a.$3 != b.$3) return b.$3.compareTo(a.$3);
      if (a.$4 != b.$4) return b.$4.compareTo(a.$4);
      return a.$2.compareTo(b.$2);
    }))
      WeakWord(word: f.$1, runs: f.$3, count: f.$4),
  ];
}

/// ホームに出す苦手な単語のあるリスト：苦手な単語の多い順（次に間違いの多い順）、3 つまで。
List<WeakList> weakLists(List<WordList> lists) {
  int total(List<WeakWord> words) => words.fold(0, (sum, w) => sum + w.count);
  final withWords = [
    for (final list in lists)
      if (weakWords(list) case final words when words.isNotEmpty)
        WeakList(list: list, words: words),
  ];
  return stableSorted(withWords, (a, b) {
    if (a.words.length != b.words.length) {
      return b.words.length.compareTo(a.words.length);
    }
    return total(b.words).compareTo(total(a.words));
  }).take(_maxWeakLists).toList();
}

/// 注釈から単語の意味を取る（src/lib/landing.ts の wordMeaning）。表示の文字と斜線で始まる注釈（"cat / 猫"）は
/// 斜線のあと、ほかの注釈はまるごとが意味。
String wordMeaning({required String display, required String annotation}) {
  final note = annotation.trim();
  if (display.isEmpty || !note.startsWith(display)) return note;
  final rest = note.substring(display.length).trimLeft();
  if (!rest.startsWith('/')) return note;
  return rest.substring(1).trim();
}
