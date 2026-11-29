import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

const words = [Word(display: 'a', input: 'a'), Word(display: 'b', input: 'b')];

StoredRecord rec(
  String id,
  double time,
  String date, {
  double? accuracy = 100,
  int? wordCount = 2,
}) => StoredRecord(
  id: id,
  time: time,
  date: date,
  accuracy: accuracy,
  wordCount: wordCount,
);

void main() {
  test('改善：直近の7日にベストが出て、それより前の記録がある', () {
    final list = WordList(
      id: 'l',
      name: 'L',
      words: words,
      createdAt: 'x',
      records: [
        rec('old', 9, '2026-01-01T00:00:00.000Z'),
        rec('new', 5, '2026-01-10T00:00:00.000Z'),
      ],
    );
    final inside = listRanking(list, now: DateTime.utc(2026, 1, 16));
    expect(inside.improved, isTrue);
    expect(inside.best?.id, 'new');
    expect(inside.lastPracticed, DateTime.utc(2026, 1, 10));
    expect(listRanking(list, now: DateTime.utc(2026, 1, 18)).improved, isFalse);
  });

  test('ほかの語数の記録だけのときは fallback で、語数ごとに数える', () {
    final list = WordList(
      id: 'l',
      name: 'L',
      words: words,
      createdAt: 'x',
      records: [
        rec('a', 1, '2026-01-01T00:00:00.000Z', wordCount: 1),
        rec('b', 1, '2026-01-02T00:00:00.000Z', wordCount: 3),
        rec('c', 1, '2026-01-03T00:00:00.000Z', wordCount: 3),
        rec('d', 1, '2026-01-04T00:00:00.000Z', wordCount: null),
      ],
    );
    final ranking = listRanking(list);
    expect(ranking.fallback, isTrue);
    expect(ranking.ranked.length, 4);
    expect(ranking.otherCounts, [
      (wordCount: 3, count: 2),
      (wordCount: 1, count: 1),
      (wordCount: null, count: 1),
    ]);
  });

  test('sortRankings', () {
    WordList l(String id, String name, List<StoredRecord> records) => WordList(
      id: id,
      name: name,
      words: words,
      createdAt: 'x',
      records: records,
    );
    final a = listRanking(
      l('a', 'b', [rec('1', 1, '2026-01-01T00:00:00.000Z')]),
    );
    final b = listRanking(
      l('b', 'a', [
        rec('2', 1, '2026-01-03T00:00:00.000Z'),
        rec('3', 1, '2026-01-04T00:00:00.000Z'),
      ]),
    );
    final c = listRanking(
      l('c', 'c', [rec('4', 1, '2026-01-02T00:00:00.000Z')]),
    );
    expect(sortRankings([a, b, c], sort: ListSort.name).map((r) => r.id), [
      'b',
      'a',
      'c',
    ]);
    expect(sortRankings([a, b, c], sort: ListSort.count).map((r) => r.id), [
      'b',
      'c',
      'a',
    ]);
    expect(sortRankings([a, b, c], sort: ListSort.recent).map((r) => r.id), [
      'b',
      'c',
      'a',
    ]);
  });

  test('rankingStats', () {
    final records = [
      for (var i = 0; i < 25; i++)
        rec(
          'r$i',
          i + 1.0,
          '2026-01-${(i + 1).toString().padLeft(2, '0')}T00:00:00.000Z',
          accuracy: i.isEven ? 100 : null,
        ),
    ].reversed.toList();
    final stats = rankingStats(records);
    expect(stats.recentCount, 5);
    expect(stats.recentTime, 23);
    expect(stats.recentAccuracy, 100);
    expect(stats.points.length, 20);
    expect(stats.points.first.value, 6);
    expect(stats.points.last.value, 25);
    final empty = rankingStats([]);
    expect(empty.recentCount, 0);
    expect(empty.recentTime, isNull);
    expect(empty.recentAccuracy, isNull);
  });
}
