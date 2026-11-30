import 'dates.dart';
import 'models.dart';
import 'name_order.dart';
import 'records.dart';
import 'support.dart';

// src/lib/rankings.ts

const rankingTop = 5;

/// この日数以内にベストが出ていれば、リストで改善と印をつける。
const improvedDays = 7.0;
const _dayMs = 24.0 * 60 * 60 * 1000;
const _trendPoints = 20;
const _recentRuns = 5;

class ListRanking {
  final WordList list;

  /// 選んだ端末でのリストの記録（どの語数でも）。
  final List<StoredRecord> records;
  final List<StoredRecord> ranked;

  /// 今のリストと違う語数の記録。頼まれたときか、ほかにないときだけ順位をつける。
  final List<StoredRecord> others;
  final List<({int? wordCount, int count})> otherCounts;
  final bool fallback;
  final StoredRecord? best;
  final DateTime? lastPracticed;
  final bool improved;

  const ListRanking({
    required this.list,
    required this.records,
    required this.ranked,
    required this.others,
    required this.otherCounts,
    required this.fallback,
    required this.best,
    required this.lastPracticed,
    required this.improved,
  });

  String get id => list.id;
}

/// `listBest` と同じ比べ方なので、ここでの 1 位はほかの画面のベストと同じ。
ListRanking listRanking(
  WordList list, {
  String? device,
  RankOrder order = RankOrder.accuracy,
  bool includeOthers = false,
  DateTime? now,
  PracticeMode mode = PracticeMode.normal,
}) {
  final nowMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
  // 選んだモード・端末でのリストの記録（どの語数でも）。
  final records = [
    for (final r in recordsOfMode(list.records, mode))
      if (matchesDevice(r, device)) r,
  ];
  final others = [
    for (final r in records)
      if (r.wordCount != list.words.length) r,
  ];
  final fallback = others.isNotEmpty && others.length == records.length;
  final ranked = rankRecords(
    includeOthers ? records : comparableRecords(list, records, mode),
    order: order,
  );
  final counts = <({int? wordCount, int count})>[];
  for (final record in others) {
    final index = counts.indexWhere((c) => c.wordCount == record.wordCount);
    if (index >= 0) {
      counts[index] = (
        wordCount: counts[index].wordCount,
        count: counts[index].count + 1,
      );
    } else {
      counts.add((wordCount: record.wordCount, count: 1));
    }
  }
  var last = 0.0;
  for (final r in records) {
    final t = timeOf(r.date);
    if (t > last) {
      last = t;
    }
  }
  final best = ranked.isEmpty ? null : ranked.first;
  final bestTime = best == null ? 0.0 : timeOf(best.date);
  return ListRanking(
    list: list,
    records: records,
    ranked: ranked,
    others: others,
    otherCounts: stableSorted(
      counts,
      byLess<({int? wordCount, int count})>(
        (a, b) => (a.wordCount ?? -1) > (b.wordCount ?? -1),
      ),
    ),
    fallback: fallback,
    best: best,
    lastPracticed: last > 0
        ? DateTime.fromMillisecondsSinceEpoch(last.toInt(), isUtc: true)
        : null,
    improved:
        best != null &&
        nowMs - bestTime < improvedDays * _dayMs &&
        ranked.any((r) => timeOf(r.date) < bestTime),
  );
}

enum ListSort {
  recent('recent'),
  name('name'),
  count('count');

  final String value;
  const ListSort(this.value);
}

/// 名前の順は表示言語 [locale] の照合（Web 版の `localeCompare(locale)` と同じく数は文字のまま）で、同じなら元の順。
List<ListRanking> sortRankings(
  List<ListRanking> rankings, {
  required ListSort sort,
  String locale = 'ja',
}) {
  bool recent(ListRanking a, ListRanking b) =>
      (a.lastPracticed?.millisecondsSinceEpoch ?? 0) >
      (b.lastPracticed?.millisecondsSinceEpoch ?? 0);
  return stableSorted(
    rankings,
    byLess<ListRanking>((a, b) {
      switch (sort) {
        case ListSort.name:
          return collateNames(a.list.name, b.list.name, locale: locale) < 0;
        case ListSort.count:
          return a.records.length != b.records.length
              ? a.records.length > b.records.length
              : recent(a, b);
        case ListSort.recent:
          return recent(a, b);
      }
    }),
  );
}

class RankingStats {
  final int recentCount;
  final double? recentTime;
  final double? recentAccuracy;
  final List<({String date, double value})> points;

  const RankingStats({
    required this.recentCount,
    required this.recentTime,
    required this.recentAccuracy,
    required this.points,
  });
}

/// 表の上の数字：最近の練習が今の調子を、ベストと並べて見せる。
RankingStats rankingStats(List<StoredRecord> ranked) {
  final byDate = stableSorted(
    ranked,
    byLess<StoredRecord>((a, b) => timeOf(a.date) < timeOf(b.date)),
  );
  final recent = byDate.length > _recentRuns
      ? byDate.sublist(byDate.length - _recentRuns)
      : byDate;
  final accuracies = [for (final r in recent) ?r.accuracy];
  final tail = byDate.length > _trendPoints
      ? byDate.sublist(byDate.length - _trendPoints)
      : byDate;
  return RankingStats(
    recentCount: recent.length,
    recentTime: recent.isEmpty
        ? null
        : recent.fold(0.0, (s, r) => s + r.time) / recent.length,
    recentAccuracy: accuracies.isEmpty
        ? null
        : accuracies.fold(0.0, (s, a) => s + a) / accuracies.length,
    points: [for (final r in tail) (date: r.date, value: r.time)],
  );
}
