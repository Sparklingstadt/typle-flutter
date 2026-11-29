import 'package:collection/collection.dart';

import 'dates.dart';
import 'models.dart';
import 'support.dart';
import 'typing.dart';
import 'word_lists.dart' show maxWordField;

// src/lib/records.ts

/// 練習のしかた：普通のタイピング（`mode` なし）、思い出して打つ（recall）、手書き（writing）。
enum PracticeMode {
  normal('normal'),
  recall('recall'),
  writing('writing');

  final String value;
  const PracticeMode(this.value);

  static PracticeMode? fromValue(String value) {
    for (final m in values) {
      if (m.value == value) {
        return m;
      }
    }
    return null;
  }
}

/// 手書きが画面を取る。始めた練習は始めたときの方式のまま（端末と同じ）で、思い出して打つの選択は次の練習から効く。
/// 手書きは思い出して打つと重ならない（src/lib/practiceView.ts の currentMode）。
PracticeMode currentMode({
  required bool writing,
  required bool started,
  PracticeMode? runMode,
  required PracticeMode chosen,
}) => writing
    ? PracticeMode.writing
    : started
    ? (runMode ?? chosen)
    : chosen;

PracticeMode recordMode(StoredRecord record) {
  final mode = record.mode == null
      ? null
      : PracticeMode.fromValue(record.mode!);
  return mode ?? PracticeMode.normal;
}

List<StoredRecord> recordsOfMode(
  List<StoredRecord> records,
  PracticeMode mode,
) => [
  for (final r in records)
    if (recordMode(r) == mode) r,
];

StoredRecord makeRecord(
  TypingSession session, {
  required List<Word> words,
  required String id,
  required PracticeDevice? device,
  PracticeMode mode = PracticeMode.normal,
}) {
  final finishedAt = session.finishedAt;
  if (finishedAt == null || session.startedAt == null) {
    throw const TypleError('practiceIncomplete');
  }
  final result = sessionResult(session);
  final missed = missedWords(session, words: words);
  return StoredRecord(
    id: id,
    time: result.time,
    date: isoString(
      DateTime.fromMillisecondsSinceEpoch(finishedAt.truncate(), isUtc: true),
    ),
    mistakes: result.mistakes,
    accuracy: result.accuracy,
    device: device,
    wordCount: words.length,
    mode: mode == PracticeMode.normal ? null : mode.value,
    missed: missed.isEmpty ? null : missed,
  );
}

/// 記録を一度だけ足す。同じ記録 id をもう一度送ってもリストは変わらない。
List<WordList> addRecord(
  List<WordList> lists, {
  required String listId,
  required StoredRecord record,
}) {
  if (!lists.any((l) => l.id == listId)) {
    throw const TypleError('recordListDeleted');
  }
  return [
    for (final list in lists)
      if (list.id != listId ||
          list.records.any((r) => r.id != null && r.id == record.id))
        list
      else
        list.copyWith(records: [...list.records, record]),
  ];
}

enum RankOrder {
  /// 正確率が高いほうが上で、同じなら時間（正確率のない記録は最後）。
  accuracy('accuracy'),

  /// 時間が短いほうが上で、同じなら正確率。
  speed('speed');

  final String value;
  const RankOrder(this.value);
}

List<StoredRecord> rankRecords(
  List<StoredRecord> records, {
  RankOrder order = RankOrder.accuracy,
}) => [for (final i in rankIndices(records, order: order)) records[i]];

List<int> rankIndices(
  List<StoredRecord> records, {
  RankOrder order = RankOrder.accuracy,
}) {
  return stableSorted<int>(
    List.generate(records.length, (i) => i),
    byLess<int>((a, b) {
      final x = records[a], y = records[b];
      final accuracyX = x.accuracy ?? -1, accuracyY = y.accuracy ?? -1;
      switch (order) {
        case RankOrder.accuracy:
          return accuracyX != accuracyY
              ? accuracyX > accuracyY
              : x.time < y.time;
        case RankOrder.speed:
          return x.time != y.time ? x.time < y.time : accuracyX > accuracyY;
      }
    }),
  );
}

List<StoredRecord> bestRecords(
  List<StoredRecord> records, {
  int limit = 5,
  RankOrder order = RankOrder.accuracy,
}) => rankRecords(records, order: order).take(limit).toList();

/// [RunComparison.kind]：練習結果が走った記録について言うこと。
sealed class RunComparisonKind {
  const RunComparisonKind();
}

/// この語数での最初の記録。リストには他の語数の記録がある。
class FirstAtCount extends RunComparisonKind {
  const FirstAtCount();

  @override
  bool operator ==(Object other) => other is FirstAtCount;

  @override
  int get hashCode => 1;

  @override
  String toString() => 'FirstAtCount';
}

/// このモードでのリスト最初の記録。
class FirstForList extends RunComparisonKind {
  const FirstForList();

  @override
  bool operator ==(Object other) => other is FirstForList;

  @override
  int get hashCode => 2;

  @override
  String toString() => 'FirstForList';
}

/// 1 位。[difference] は前のベストとの秒数の差（速いと負）。
class BestRun extends RunComparisonKind {
  final double difference;
  const BestRun({required this.difference});

  @override
  bool operator ==(Object other) =>
      other is BestRun && other.difference == difference;

  @override
  int get hashCode => Object.hash(3, difference);

  @override
  String toString() => 'BestRun($difference)';
}

/// 1 位でない：ほかの記録のうちのベスト。
class BehindRun extends RunComparisonKind {
  final StoredRecord previous;
  const BehindRun({required this.previous});

  @override
  bool operator ==(Object other) =>
      other is BehindRun && other.previous == previous;

  @override
  int get hashCode => Object.hash(4, previous);

  @override
  String toString() => 'BehindRun($previous)';
}

/// 終えた練習の順位（保存するまでは 0）と、練習結果が言うこと。
class RunComparison {
  final int rank;
  final RunComparisonKind kind;

  const RunComparison({required this.rank, required this.kind});

  @override
  bool operator ==(Object other) =>
      other is RunComparison && other.rank == rank && other.kind == kind;

  @override
  int get hashCode => Object.hash(rank, kind);

  @override
  String toString() => 'RunComparison(rank: $rank, kind: $kind)';
}

/// 終えた練習をリストのほかの記録と比べる（練習結果用）。順位はベスト記録と同じ順（正確率、次に時間）なので、
/// 1 位だけが改善として見せられる。語数が同じ記録、同じモードの記録だけを比べる。順位は保存してからつく。
RunComparison compareRun(
  StoredRecord? record,
  List<StoredRecord> allRecords, {
  required int wordCount,
  required bool saved,
  required PracticeMode mode,
}) {
  final records = recordsOfMode(allRecords, mode);
  final ranked = rankRecords([
    for (final r in records)
      if (r.wordCount == wordCount) r,
  ]);
  final index = ranked.indexWhere((r) => r.id == record?.id);
  final rank = record != null && saved ? index + 1 : 0;
  StoredRecord? previous;
  for (final r in ranked) {
    if (r.id != record?.id) {
      previous = r;
      break;
    }
  }
  if (previous == null) {
    return RunComparison(
      rank: rank,
      kind: records.any((r) => r.id != record?.id)
          ? const FirstAtCount()
          : const FirstForList(),
    );
  }
  if (rank == 1 && record != null) {
    return RunComparison(
      rank: rank,
      kind: BestRun(difference: record.time - previous.time),
    );
  }
  return RunComparison(
    rank: rank,
    kind: BehindRun(previous: previous),
  );
}

/// リストを直すと課題が変わるので、今の語数の記録だけを比べる。語数のない記録は照合できない。
/// 合う記録がなければ全部を比べる。指定したモードの記録だけを比べる。
List<StoredRecord> comparableRecords(
  WordList list, [
  List<StoredRecord>? records,
  PracticeMode mode = PracticeMode.normal,
]) {
  final ofMode = recordsOfMode(records ?? list.records, mode);
  final same = [
    for (final r in ofMode)
      if (r.wordCount == list.words.length) r,
  ];
  return same.isEmpty ? ofMode : same;
}

/// どの画面でもリストのベストとして見せる記録。
StoredRecord? listBest(
  WordList list, [
  PracticeMode mode = PracticeMode.normal,
]) {
  final best = bestRecords(comparableRecords(list, null, mode), limit: 1);
  return best.isEmpty ? null : best.first;
}

/// `list.records` の中での、モードごとのベストの位置。
int? listBestIndex(WordList list, PracticeMode mode) {
  final ofMode = [
    for (var i = 0; i < list.records.length; i++)
      if (recordMode(list.records[i]) == mode) i,
  ];
  final same = [
    for (final i in ofMode)
      if (list.records[i].wordCount == list.words.length) i,
  ];
  final candidates = same.isEmpty ? ofMode : same;
  final ranked = rankIndices([for (final i in candidates) list.records[i]]);
  return ranked.isEmpty ? null : candidates[ranked.first];
}

/// id で記録を消す。id のない古い記録は日付と時間で。
List<WordList> removeRecord(
  List<WordList> lists, {
  required String listId,
  required StoredRecord record,
}) => [
  for (final list in lists)
    if (list.id != listId)
      list
    else
      list.copyWith(
        records: [
          for (final item in list.records)
            if (!(record.id != null
                ? item.id == record.id
                : item.date == record.date && item.time == record.time))
              item,
        ],
      ),
];

class RecordRow {
  final WordList list;
  final StoredRecord record;
  final int index;
  final String id;

  /// 自分のモードの記録のうち、今リストで 1 位か。
  final bool best;
  final PracticeMode mode;

  const RecordRow({
    required this.list,
    required this.record,
    required this.index,
    required this.id,
    required this.best,
    required this.mode,
  });

  @override
  bool operator ==(Object other) =>
      other is RecordRow &&
      other.list == list &&
      other.record == record &&
      other.index == index &&
      other.id == id &&
      other.best == best &&
      other.mode == mode;

  @override
  int get hashCode => Object.hash(list, record, index, id, best, mode);
}

/// すべての記録をリストつきで、新しい順に。
List<RecordRow> recordRows(List<WordList> lists) {
  final rows = <RecordRow>[];
  for (final list in lists) {
    final best = {for (final m in PracticeMode.values) ?listBestIndex(list, m)};
    for (final (index, record) in list.records.indexed) {
      rows.add(
        RecordRow(
          list: list,
          record: record,
          index: index,
          id: '${list.id}-${record.id ?? '$index-${record.date}'}',
          best: best.contains(index),
          mode: recordMode(record),
        ),
      );
    }
  }
  return stableSorted(
    rows,
    byLess<RecordRow>((a, b) => timeOf(a.record.date) > timeOf(b.record.date)),
  );
}

/// 端末のない記録の絞り込みの値。
const noDevice = 'none';

bool matchesDevice(StoredRecord record, String? device) {
  if (device == null) {
    return true;
  }
  return device == noDevice
      ? record.device == null
      : record.device?.id == device;
}

List<RecordRow> filterRows(
  List<RecordRow> rows, {
  String? list,
  String? device,
}) => [
  for (final r in rows)
    if ((list == null || r.list.id == list) && matchesDevice(r.record, device))
      r,
];

class DeviceOption {
  final String value;
  final PracticeDevice? device;
  final int count;

  const DeviceOption({
    required this.value,
    required this.device,
    required this.count,
  });

  @override
  bool operator ==(Object other) =>
      other is DeviceOption &&
      other.value == value &&
      other.device == device &&
      other.count == count;

  @override
  int get hashCode => Object.hash(value, device, count);
}

/// 端末は記録そのものから取る。消した・名前を変えた端末も（id で、いちばん新しい名前で）選べる。
/// 端末のない記録は最後にまとめる。
List<DeviceOption> deviceOptions(List<StoredRecord> records) {
  final options = <DeviceOption>[];
  final sorted = stableSorted(
    records,
    byLess<StoredRecord>((a, b) => timeOf(a.date) > timeOf(b.date)),
  );
  for (final record in sorted) {
    final value = record.device?.id ?? noDevice;
    final index = options.indexWhere((o) => o.value == value);
    if (index >= 0) {
      final o = options[index];
      options[index] = DeviceOption(
        value: o.value,
        device: o.device,
        count: o.count + 1,
      );
    } else {
      options.add(DeviceOption(value: value, device: record.device, count: 1));
    }
  }
  return stableSorted(
    options,
    byLess<DeviceOption>((a, b) {
      final noneA = a.value == noDevice, noneB = b.value == noDevice;
      return noneA != noneB ? noneB : a.count > b.count;
    }),
  );
}

class RecordDay {
  final DateTime day;
  final List<RecordRow> rows;
  final double seconds;

  const RecordDay({
    required this.day,
    required this.rows,
    required this.seconds,
  });

  @override
  bool operator ==(Object other) =>
      other is RecordDay &&
      other.day == day &&
      other.seconds == seconds &&
      const ListEquality<RecordRow>().equals(other.rows, rows);

  @override
  int get hashCode => Object.hash(day, seconds, Object.hashAll(rows));
}

/// 日は見る人のカレンダーで区切る。
List<RecordDay> groupByDay(List<RecordRow> rows, {DayCalendar? calendar}) {
  final cal = calendar ?? const LocalDayCalendar();
  final groups = <RecordDay>[];
  for (final row in rows) {
    final day = cal.startOfDay(
      parseDate(row.record.date) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
    if (groups.isNotEmpty && groups.last.day == day) {
      final last = groups.last;
      groups[groups.length - 1] = RecordDay(
        day: day,
        rows: [...last.rows, row],
        seconds: last.seconds + row.record.time,
      );
    } else {
      groups.add(RecordDay(day: day, rows: [row], seconds: row.record.time));
    }
  }
  return groups;
}

enum TimeUnit { hours, minutes, seconds }

/// 秒は小数 2 桁で近い記録を見分ける。1 分以上は分と秒に分ける。
List<(String, TimeUnit)> recordTimeParts(double seconds) {
  // 先に丸めて、59.999 が 60.00 秒でなく 1 分 00.00 秒になるようにする。
  final hundredths = (seconds * 100).round();
  if (hundredths < 6000) {
    return [((hundredths / 100).toStringAsFixed(2), TimeUnit.seconds)];
  }
  return [
    ((hundredths ~/ 6000).toString(), TimeUnit.minutes),
    (
      ((hundredths % 6000) / 100).toStringAsFixed(2).padLeft(5, '0'),
      TimeUnit.seconds,
    ),
  ];
}

double? secondsPerWord(StoredRecord record) {
  final wordCount = record.wordCount;
  if (wordCount == null || wordCount <= 0) {
    return null;
  }
  return record.time / wordCount;
}

String formatAccuracy(double? accuracy) {
  if (accuracy == null) {
    return '—';
  }
  final rounded = (accuracy * 10).round() / 10;
  return rounded == rounded.roundToDouble()
      ? '${rounded.toInt()}%'
      : '$rounded%';
}

/// 1 回の記録が持つ間違えた単語の数。
const maxMissedWords = 20;

/// 苦手な単語の復習が持つ間違えた単語の数：その `weakRuns` の回が挙げる単語すべて。
const maxWeakReviewMissed = 200;

/// [value] が記録の `missed` か：[limit] 語まで、どれも空でなく [maxWordField] 以内の文字で、回数は 1 以上。
bool isMissedWords(List<MissedWord> value, {int limit = maxMissedWords}) =>
    value.length <= limit &&
    value.every(
      (m) => m.word.isNotEmpty && m.word.length <= maxWordField && m.count >= 1,
    );

/// [value] がリストの `weakReview` か：読める日付と、[maxWeakReviewMissed] 語までの間違えた単語。
bool isWeakReview(WeakReview value) =>
    parseDate(value.date) != null &&
    (value.missed == null ||
        isMissedWords(value.missed!, limit: maxWeakReviewMissed));

/// 終えた練習の間違えた単語（記録に残す）：間違いの多い順、[limit] 語まで。
List<MissedWord> missedWords(
  TypingSession session, {
  required List<Word> words,
  int limit = maxMissedWords,
}) {
  final words0 = <String>[];
  final counts = <int>[];
  for (final mistake in session.wordMistakes) {
    if (mistake.index < 0 || mistake.index >= words.length) {
      continue;
    }
    final word = words[mistake.index].input;
    if (word.isEmpty) {
      continue;
    }
    final found = words0.indexOf(word);
    final add = mistake.count < 1 ? 1 : mistake.count;
    if (found >= 0) {
      counts[found] += add;
    } else {
      words0.add(word);
      counts.add(add);
    }
  }
  final sorted = stableSorted<int>(
    List.generate(words0.length, (i) => i),
    byLess<int>((a, b) => counts[a] > counts[b]),
  );
  return [
    for (final i in sorted.take(limit))
      MissedWord(word: words0[i], count: counts[i]),
  ];
}

/// 苦手な単語だけの練習を終えたときに、リストに残す復習。
WeakReview weakReviewOf(TypingSession session, {required List<Word> words}) {
  final finishedAt = session.finishedAt;
  if (finishedAt == null) {
    throw const TypleError('practiceIncomplete');
  }
  final missed = missedWords(session, words: words, limit: maxWeakReviewMissed);
  return WeakReview(
    date: isoString(
      DateTime.fromMillisecondsSinceEpoch(finishedAt.truncate(), isUtc: true),
    ),
    missed: missed.isEmpty ? null : missed,
  );
}

/// リスト [listId] に復習を持たせたリスト。リストがなければそのまま。
List<WordList> setWeakReview(
  List<WordList> lists, {
  required String listId,
  required WeakReview review,
}) => [
  for (final list in lists)
    if (list.id == listId) list.copyWith(weakReview: review) else list,
];
