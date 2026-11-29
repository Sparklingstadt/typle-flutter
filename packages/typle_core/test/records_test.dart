import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

import 'support/tokyo.dart';

StoredRecord run(String id, double time, {int wordCount = 2, String? mode}) =>
    StoredRecord(
      id: id,
      time: time,
      date: '2026-09-01T00:00:00Z',
      accuracy: 100,
      wordCount: wordCount,
      mode: mode,
    );

void main() {
  group('RecordTests', () {
    test('testRecordOrderingAndDeletion', () {
      const legacy = StoredRecord(time: 1, date: '2026-01-01');
      const slow = StoredRecord(
        id: 'slow',
        time: 5,
        date: '2026-01-02',
        accuracy: 100,
      );
      const fast = StoredRecord(
        id: 'fast',
        time: 2,
        date: '2026-01-03',
        accuracy: 100,
      );
      const records = [legacy, slow, fast];
      expect(bestRecords(records), [fast, slow, legacy]);
      expect(bestRecords(records, order: RankOrder.speed), [
        legacy,
        fast,
        slow,
      ]);
      final lists = [
        const WordList(
          id: 'a',
          name: 'A',
          words: [Word(display: 'a', input: 'a')],
          records: records,
          createdAt: '2026-01-01',
        ),
        const WordList(
          id: 'b',
          name: 'B',
          words: [Word(display: 'b', input: 'b')],
          records: [legacy],
          createdAt: '2026-01-01',
        ),
      ];
      expect(recordRows(lists).first.record, fast);
      expect(removeRecord(lists, listId: 'a', record: legacy)[0].records, [
        slow,
        fast,
      ]);
      expect(removeRecord(lists, listId: 'a', record: fast)[0].records, [
        legacy,
        slow,
      ]);
      expect(removeRecord(lists, listId: 'a', record: fast)[1], lists[1]);
    });

    test('testMakeAndAddRecordOnce', () {
      final session = const TypingSession().copyWith(
        startedAt: 1000,
        finishedAt: 3500,
        attempts: 4,
        mistakes: 1,
      );
      final record = makeRecord(
        session,
        words: const [
          Word(display: 'a', input: 'a'),
          Word(display: 'b', input: 'b'),
        ],
        id: 'r1',
        device: const PracticeDevice(id: 'd1', name: 'iPad'),
      );
      expect(record.time, 2.5);
      expect(record.accuracy, 75);
      expect(record.date, '1970-01-01T00:00:03.500Z');
      const list = WordList(
        id: 'l',
        name: 'L',
        words: [Word(display: 'a', input: 'a')],
        createdAt: '2026-01-01',
      );
      final once = addRecord([list], listId: 'l', record: record);
      expect(addRecord(once, listId: 'l', record: record), once);
      expect(
        () => addRecord([], listId: 'l', record: record),
        throwsA(const TypleError('recordListDeleted')),
      );
      expect(
        () => makeRecord(
          const TypingSession(),
          words: const [Word(display: 'a', input: 'a')],
          id: 'x',
          device: null,
        ),
        throwsA(isA<TypleError>()),
      );
    });

    test('testBestComparesCurrentWordCount', () {
      const words = [
        Word(display: 'a', input: 'a'),
        Word(display: 'b', input: 'b'),
      ];
      const old = StoredRecord(
        id: 'old',
        time: 1,
        date: '2026-01-01T00:00:00.000Z',
        accuracy: 100,
        wordCount: 1,
      );
      const now = StoredRecord(
        id: 'now',
        time: 9,
        date: '2026-01-02T00:00:00.000Z',
        accuracy: 90,
        wordCount: 2,
      );
      const list = WordList(
        id: 'l',
        name: 'L',
        words: words,
        records: [old, now],
        createdAt: '2026-01-01',
      );
      expect(listBest(list), now);
      expect(recordRows([list]).where((r) => r.best).map((r) => r.record), [
        now,
      ]);
      final ranking = listRanking(list);
      expect(ranking.ranked, [now]);
      expect(ranking.others, [old]);
      expect(ranking.fallback, isFalse);
    });

    test('testTimePartsAndAccuracy', () {
      expect(recordTimeParts(59.999).map((e) => e.$1), ['1', '00.00']);
      expect(recordTimeParts(5).map((e) => e.$1), ['5.00']);
      expect(recordTimeParts(75.5).map((e) => e.$1), ['1', '15.50']);
      expect(recordTimeParts(75.5).map((e) => e.$2), [
        TimeUnit.minutes,
        TimeUnit.seconds,
      ]);
      expect(formatAccuracy(97.25), '97.3%');
      expect(formatAccuracy(100), '100%');
      expect(formatAccuracy(null), '—');
    });

    test('testDeviceOptionsPutRecordsWithoutDeviceLast', () {
      const device = PracticeDevice(id: 'd', name: 'iPad');
      const records = [
        StoredRecord(time: 1, date: '2026-01-01'),
        StoredRecord(time: 1, date: '2026-01-02', device: device),
      ];
      expect(deviceOptions(records).map((o) => o.value), ['d', noDevice]);
    });

    test('同じ正確率・時間の記録100件は保存の順のまま並ぶ', () {
      final records = List.generate(
        100,
        (i) => StoredRecord(
          id: 'r$i',
          time: 10,
          date: '2026-01-01',
          accuracy: 100,
          mistakes: 0,
          wordCount: 3,
        ),
      );
      expect(rankRecords(records).map((r) => r.id), records.map((r) => r.id));
      expect(
        rankRecords(records, order: RankOrder.speed).map((r) => r.id),
        records.map((r) => r.id),
      );
    });

    test('testRecallRecordsAreLeftOutOfBestsAndRankings', () {
      const words = [
        Word(display: 'a', input: 'a'),
        Word(display: 'b', input: 'b'),
      ];
      const normal = StoredRecord(
        id: 'n',
        time: 10,
        date: '2026-01-01T00:00:00.000Z',
        wordCount: 2,
      );
      const recall = StoredRecord(
        id: 'r',
        time: 5,
        date: '2026-01-02T00:00:00.000Z',
        wordCount: 2,
        mode: 'recall',
      );
      const list = WordList(
        id: 'a',
        name: 'A',
        words: words,
        records: [normal, recall],
        createdAt: 'x',
      );
      expect(listBest(list)?.time, 10);
      expect(listRanking(list).ranked.map((r) => r.id), ['n']);
      // Each mode has its own best in the records list (typle-r v2.10.0).
      expect(recordRows([list]).where((r) => r.best).map((r) => r.record.id), [
        'r',
        'n',
      ]);
      expect(listRanking(list).records.map((r) => r.id), ['n']);
      expect(
        recordsOfMode([normal, recall], PracticeMode.normal).map((r) => r.id),
        ['n'],
      );
      const onlyRecall = WordList(
        id: 'b',
        name: 'B',
        words: words,
        records: [recall],
        createdAt: 'x',
      );
      expect(listBest(onlyRecall), isNull);
      expect(listRanking(onlyRecall).best, isNull);
      expect(listRanking(onlyRecall).ranked, isEmpty);
      expect(listRanking(onlyRecall).records, isEmpty);
      expect(listRanking(onlyRecall).lastPracticed, isNull);
    });

    test('groupByDay は DayCalendar で日を区切り、同じ日の時間を足す', () {
      const list = WordList(
        id: 'l',
        name: 'L',
        words: [Word(display: 'a', input: 'a')],
        createdAt: 'x',
        records: [
          // 2026-01-02 08:00 JST と 2026-01-01 16:00 UTC (= 01:00 JST) は同じ東京の日。
          StoredRecord(
            id: 'a',
            time: 2,
            date: '2026-01-01T23:00:00.000Z',
            wordCount: 1,
          ),
          StoredRecord(
            id: 'b',
            time: 3,
            date: '2026-01-01T16:00:00.000Z',
            wordCount: 1,
          ),
          StoredRecord(
            id: 'c',
            time: 4,
            date: '2026-01-01T14:00:00.000Z',
            wordCount: 1,
          ),
        ],
      );
      final days = groupByDay(recordRows([list]), calendar: tokyoCalendar);
      expect(days.map((d) => d.rows.map((r) => r.record.id).toList()), [
        ['a', 'b'],
        ['c'],
      ]);
      expect(days.map((d) => d.seconds), [5, 4]);
      expect(days[0].day, DateTime.utc(2026, 1, 1, 15));
    });

    test('filterRows と matchesDevice', () {
      const device = PracticeDevice(id: 'd', name: 'iPad');
      const list = WordList(
        id: 'l',
        name: 'L',
        words: [Word(display: 'a', input: 'a')],
        createdAt: 'x',
        records: [
          StoredRecord(id: 'a', time: 1, date: '2026-01-01'),
          StoredRecord(id: 'b', time: 1, date: '2026-01-02', device: device),
        ],
      );
      final rows = recordRows([list]);
      expect(filterRows(rows, device: noDevice).map((r) => r.record.id), ['a']);
      expect(filterRows(rows, device: 'd').map((r) => r.record.id), ['b']);
      expect(filterRows(rows, list: 'zz'), isEmpty);
      expect(
        secondsPerWord(const StoredRecord(time: 6, date: 'x', wordCount: 3)),
        2,
      );
      expect(secondsPerWord(const StoredRecord(time: 6, date: 'x')), isNull);
    });
  });

  group('CompareRunTests', () {
    test('testRanksASavedRunAmongRunsOfItsModeAtTheSameWordCount', () {
      final record = run('new', 3);
      expect(
        compareRun(
          record,
          [record],
          wordCount: 2,
          saved: true,
          mode: PracticeMode.normal,
        ),
        const RunComparison(rank: 1, kind: FirstForList()),
      );
      expect(
        compareRun(
          record,
          [record, run('old', 5, wordCount: 3)],
          wordCount: 2,
          saved: true,
          mode: PracticeMode.normal,
        ),
        const RunComparison(rank: 1, kind: FirstAtCount()),
      );
      expect(
        compareRun(
          record,
          [record, run('old', 5)],
          wordCount: 2,
          saved: true,
          mode: PracticeMode.normal,
        ),
        const RunComparison(rank: 1, kind: BestRun(difference: -2)),
      );
      final faster = run('old', 1);
      expect(
        compareRun(
          record,
          [record, faster],
          wordCount: 2,
          saved: true,
          mode: PracticeMode.normal,
        ),
        RunComparison(rank: 2, kind: BehindRun(previous: faster)),
      );
    });

    test('testAnUnsavedRunHasNoRankSoIsNeverTheBest', () {
      final record = run('new', 3);
      expect(
        compareRun(
          record,
          [record, run('old', 5)],
          wordCount: 2,
          saved: false,
          mode: PracticeMode.normal,
        ),
        RunComparison(rank: 0, kind: BehindRun(previous: run('old', 5))),
      );
    });

    test('testARecallRunIsNeverComparedWithNormalRuns', () {
      final record = run('new', 3);
      expect(
        compareRun(
          record,
          [record, run('recall', 1, mode: 'recall')],
          wordCount: 2,
          saved: true,
          mode: PracticeMode.normal,
        ),
        const RunComparison(rank: 1, kind: FirstForList()),
      );
    });

    test('testWithoutARunItComparesTheListsRuns', () {
      expect(
        compareRun(
          null,
          [],
          wordCount: 2,
          saved: false,
          mode: PracticeMode.normal,
        ),
        const RunComparison(rank: 0, kind: FirstForList()),
      );
      final old = run('old', 5);
      expect(
        compareRun(
          null,
          [old],
          wordCount: 2,
          saved: false,
          mode: PracticeMode.normal,
        ),
        RunComparison(rank: 0, kind: BehindRun(previous: old)),
      );
    });
  });

  group('PracticeModeTests', () {
    const words = [
      Word(display: 'a', input: 'a'),
      Word(display: 'b', input: 'b'),
    ];
    WordList list() => const WordList(
      id: 'l',
      name: 'L',
      words: words,
      createdAt: '2026-11-01T00:00:00.000Z',
      records: [
        StoredRecord(
          id: 'n',
          time: 9,
          date: '2026-11-01T00:00:00.000Z',
          accuracy: 90,
          wordCount: 2,
        ),
        StoredRecord(
          id: 'r',
          time: 8,
          date: '2026-11-01T01:00:00.000Z',
          accuracy: 95,
          wordCount: 2,
          mode: 'recall',
        ),
        StoredRecord(
          id: 'w',
          time: 7,
          date: '2026-11-01T02:00:00.000Z',
          accuracy: 100,
          wordCount: 2,
          mode: 'writing',
        ),
      ],
    );

    test('testRecordMode', () {
      expect(list().records.map(recordMode), [
        PracticeMode.normal,
        PracticeMode.recall,
        PracticeMode.writing,
      ]);
      expect(
        recordsOfMode(list().records, PracticeMode.writing).map((r) => r.id),
        ['w'],
      );
    });

    test('testBestsAreKeptPerMode', () {
      expect(listBest(list())?.id, 'n');
      expect(listBest(list(), PracticeMode.recall)?.id, 'r');
      expect(listBest(list(), PracticeMode.writing)?.id, 'w');
      final rows = recordRows([list()]);
      expect(rows.where((r) => r.best).length, 3);
      expect(
        rows.firstWhere((r) => r.record.id == 'w').mode,
        PracticeMode.writing,
      );
    });

    test('testRankingOfWriting', () {
      expect(
        listRanking(list(), mode: PracticeMode.writing).ranked.map((r) => r.id),
        ['w'],
      );
      expect(listRanking(list()).ranked.map((r) => r.id), ['n']);
    });

    test('testMakeRecordWritesWritingMode', () {
      final session = const TypingSession().copyWith(
        startedAt: 1000,
        finishedAt: 2000,
        attempts: 2,
      );
      expect(
        makeRecord(
          session,
          words: const [
            Word(display: 'a', input: 'a'),
            Word(display: 'b', input: 'b'),
          ],
          id: 'x',
          device: null,
          mode: PracticeMode.writing,
        ).mode,
        'writing',
      );
      expect(
        makeRecord(
          session,
          words: const [
            Word(display: 'a', input: 'a'),
            Word(display: 'b', input: 'b'),
          ],
          id: 'x',
          device: null,
        ).mode,
        isNull,
      );
    });

    // testCurrentRecordCountIsNormalOnly は currentRecordCount（WordLists.swift）を移すタスクで移す。
  });

  group('missed words', () {
    List<Word> words(List<String> inputs) => [
      for (final i in inputs) Word(display: i, input: i),
    ];

    test('testAFinishedRunKeepsItsMissedWordsMostMistakesFirst', () {
      final list = words(['ab', 'cd', 'ef']);
      var s = typeInput(const TypingSession(), list, 'x', 1000);
      s = typeInput(s, list, 'ab', 1100);
      s = typeInput(s, list, 'cd', 1200);
      s = revealAnswer(s, list, 1300);
      s = typeInput(s, list, 'q', 1350);
      s = typeInput(s, list, 'w', 1360);
      s = typeInput(s, list, 'ef', 1400);
      const expected = [
        MissedWord(word: 'ef', count: 2),
        MissedWord(word: 'ab', count: 1),
      ];
      expect(missedWords(s, words: list), expected);
      final record = makeRecord(s, words: list, id: 'run-missed', device: null);
      expect(record.missed, expected);
      final clean = makeRecord(
        typeInput(const TypingSession(), words(['a']), 'a', 1000),
        words: words(['a']),
        id: 'clean',
        device: null,
      );
      expect(clean.missed, isNull);
      expect(clean.toJson().containsKey('missed'), isFalse);
      // A revealed word with no wrong key still counts once.
      final revealed = const TypingSession().copyWith(
        wordMistakes: [const WordMistake(index: 0, count: 0, revealed: true)],
      );
      expect(missedWords(revealed, words: list), [
        const MissedWord(word: 'ab', count: 1),
      ]);
      final many = const TypingSession().copyWith(
        wordMistakes: [
          for (var i = 0; i < 30; i++) WordMistake(index: i, count: 1),
        ],
      );
      expect(
        missedWords(
          many,
          words: words([for (var i = 0; i < 30; i++) 'w$i']),
        ).length,
        maxMissedWords,
      );
      expect(isMissedWords([const MissedWord(word: 'a', count: 0)]), isFalse);
    });

    test('testSampleListsKeepMissedWords', () {
      final weekStart = DateTime.utc(2027, 1, 4);
      final lists = sampleLists(
        now: weekStart.add(const Duration(days: 3)),
        weekStart: weekStart,
      );
      validateLists(lists);
      expect(lists[0].records[0].missed, const [
        MissedWord(word: 'git rebase -i', count: 1),
        MissedWord(word: 'git commit --amend', count: 1),
      ]);
      expect(lists[0].records[4].missed, isNull);
      expect(lists[1].records[0].missed, const [
        MissedWord(word: 'idempotent', count: 1),
        MissedWord(word: 'throughput', count: 1),
      ]);
    });
  });
}
