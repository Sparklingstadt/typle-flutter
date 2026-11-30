import 'dart:convert';

import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

/// typle-ipad v0.68.0 の WeakWordsTests.swift（苦手な単語の規則）。
void main() {
  List<Word> words(List<String> inputs) => [
    for (final i in inputs) Word(display: i, input: i),
  ];

  String? errorKey(void Function() body) {
    try {
      body();
      return null;
    } on TypleError catch (e) {
      return e.key;
    }
  }

  group('weakReview', () {
    test('testAFinishedReviewOfTheWeakWordsIsKeptOnItsList', () {
      final list = words(['ab', 'cd']);
      var s = typeInput(const TypingSession(), list, 'ab', 1000);
      s = typeInput(s, list, 'x', 1100);
      s = typeInput(s, list, 'cd', 1200);
      final review = weakReviewOf(s, words: list);
      expect(
        review,
        WeakReview(
          date: isoString(
            DateTime.fromMillisecondsSinceEpoch(1200, isUtc: true),
          ),
          missed: const [MissedWord(word: 'cd', count: 1)],
        ),
      );
      expect(isWeakReview(review), isTrue);
      final clean = weakReviewOf(
        typeInput(
          typeInput(const TypingSession(), list, 'ab', 1000),
          list,
          'cd',
          1100,
        ),
        words: list,
      );
      expect(clean.missed, isNull);
      expect(
        errorKey(() => weakReviewOf(const TypingSession(), words: list)),
        'practiceIncomplete',
      );
      final lists = [
        WordList(id: 'a', name: 'A', words: list, createdAt: '2026-09-06'),
        WordList(id: 'b', name: 'B', words: list, createdAt: '2026-09-06'),
      ];
      final set = setWeakReview(lists, listId: 'b', review: review);
      expect(set[0].weakReview, isNull);
      expect(set[1].weakReview, review);
      expect(setWeakReview(lists, listId: 'gone', review: review), lists);
      // 復習は一回の練習より多く持つ：練習した苦手な単語すべて。
      final many = [
        for (var i = 0; i < maxWeakReviewMissed; i++)
          MissedWord(word: 'w$i', count: 1),
      ];
      expect(isWeakReview(WeakReview(date: review.date, missed: many)), isTrue);
      expect(
        isWeakReview(
          WeakReview(
            date: review.date,
            missed: [
              ...many,
              const MissedWord(word: 'more', count: 1),
            ],
          ),
        ),
        isFalse,
      );
      expect(isWeakReview(const WeakReview(date: 'never')), isFalse);
    });

    test('testAListKeepsItsWeakReviewWhenSavedByTheEditor', () {
      const expected = WeakReview(
        date: '2026-09-07T00:00:00.000Z',
        missed: [MissedWord(word: 'one', count: 1)],
      );
      final list = WordList(
        id: 'l',
        name: 'L',
        words: words(['one']),
        createdAt: '2026-09-06',
        weakReview: expected,
      );
      expect(
        jsonEncode(list.copyWith(weakReview: null).toJson()),
        isNot(contains('weakReview')),
      );
      // エディタの手元のリストは持たないが、消さない。
      final edited = list.copyWith(name: 'Renamed', weakReview: null);
      final saved = saveList([list], edited, editing: true)[0];
      expect(saved.name, 'Renamed');
      expect(saved.weakReview, expected);
    });
  });

  group('weakWords', () {
    final words3 = [
      for (final a in ['a', 'b', 'c']) Word(display: a, input: a),
    ];

    StoredRecord run(int day, List<MissedWord> missed, {String? mode}) =>
        StoredRecord(
          id: 'r$day',
          time: 10,
          date: '2026-09-${day.toString().padLeft(2, '0')}T01:00:00Z',
          mistakes: 0,
          accuracy: 100,
          wordCount: 2,
          mode: mode,
          missed: missed,
        );

    WordList list(String id, List<StoredRecord> records, {List<Word>? w}) =>
        WordList(
          id: id,
          name: id,
          words: w ?? words(['a', 'b']),
          records: records,
          createdAt: '2026-09-01',
        );

    List<List<String>> summary(List<WeakWord> ws) => [
      for (final w in ws) [w.word.input, '${w.runs}', '${w.count}'],
    ];

    test('testWeakWordsCountTheLatestTenNormalAndRecallRuns', () {
      final old = [for (var i = 0; i < 10; i++) run(i + 10, const [])];
      final target = list('w', [
        run(1, const [MissedWord(word: 'c', count: 9)]), // 直近 10 回より古い
        ...old,
        run(21, const [
          MissedWord(word: 'b', count: 1),
          MissedWord(word: 'gone', count: 5),
        ]),
        run(22, const [MissedWord(word: 'b', count: 1)], mode: 'recall'),
        run(23, const [MissedWord(word: 'a', count: 4)]),
        run(24, const [MissedWord(word: 'c', count: 7)], mode: 'writing'),
      ], w: words3);
      expect(summary(weakWords(target)), [
        ['b', '2', '2'],
        ['a', '1', '4'],
      ]);
      final other = list('o', [
        run(25, const [MissedWord(word: 'a', count: 1)]),
      ], w: words3);
      expect(
        weakLists([
          other,
          list('none', [run(26, const [])]),
          target,
        ]).map((w) => w.list.id),
        ['w', 'o'],
      );
      expect(weakRuns, 10);
    });

    test('testAReviewOfTheWeakWordsStartsThemAgain', () {
      final records = [
        run(20, const [
          MissedWord(word: 'a', count: 2),
          MissedWord(word: 'b', count: 1),
        ]),
        run(21, const [MissedWord(word: 'a', count: 1)]),
      ];
      final base = list('w', records, w: words3);
      expect(weakWords(base).map((w) => w.word.input), ['a', 'b']);
      // a は復習でまた間違え、b は正しく打てた。
      final reviewed = base.copyWith(
        weakReview: const WeakReview(
          date: '2026-09-22T01:00:00Z',
          missed: [MissedWord(word: 'a', count: 1)],
        ),
      );
      expect(summary(weakWords(reviewed)), [
        ['a', '1', '1'],
      ]);
      final clean = base.copyWith(
        weakReview: const WeakReview(date: '2026-09-22T01:00:00Z'),
      );
      expect(weakWords(clean), isEmpty);
      // 復習のあとの練習はまた数える。c のほうが間違いが多いので先。
      final later = reviewed.copyWith(
        records: [
          ...records,
          run(23, const [MissedWord(word: 'c', count: 3)]),
        ],
      );
      expect(summary(weakWords(later)), [
        ['c', '1', '3'],
        ['a', '1', '1'],
      ]);
    });

    test('testAtMostThreeWeakLists', () {
      final lists = [
        for (var i = 0; i < 5; i++)
          list('l$i', [
            run(20, const [MissedWord(word: 'a', count: 1)]),
          ]),
      ];
      expect(weakLists(lists).map((w) => w.list.id), ['l0', 'l1', 'l2']);
    });
  });
}
