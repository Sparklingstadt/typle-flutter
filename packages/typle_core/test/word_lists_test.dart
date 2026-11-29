import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

import 'support/account.dart';

const _words = [Word(display: 'a', input: 'a')];

WordList _list(
  String id,
  String name, {
  List<Word> words = _words,
  List<StoredRecord> records = const [],
  String createdAt = '2026-01-01',
}) => WordList(
  id: id,
  name: name,
  words: words,
  records: records,
  createdAt: createdAt,
);

Matcher _error(String key, [Map<String, String> values = const {}]) =>
    throwsA(TypleError(key, values));

void main() {
  test('testValidationAndSave', () {
    final list = _list('1', ' A ');
    final saved = saveList([], list, editing: false);
    expect(saved[0].name, 'A');
    expect(
      () => saveList(saved, _list('2', 'a'), editing: false),
      _error('listNameDuplicate'),
    );
    expect(
      () => saveList(saved, _list('2', 'B', words: []), editing: false),
      throwsA(anything),
    );
    expect(
      () => saveList(
        saved,
        _list(
          '2',
          'B',
          words: [const Word(display: ' ', input: 'x')],
        ),
        editing: false,
      ),
      throwsA(anything),
    );
    expect(() => saveList([], list, editing: true), _error('listDeleted'));
    // 直すときは保存された記録を残す。
    final withRecord = [
      saved[0].copyWith(
        records: [const StoredRecord(time: 1, date: '2026-01-01')],
      ),
    ];
    final edited = saved[0].copyWith(name: 'C');
    expect(saveList(withRecord, edited, editing: true)[0].records.length, 1);
  });

  test('testCopyNames', () {
    final lists = [_list('1', 'A'), _list('2', 'A（コピー）')];
    String suffix(int n) => n == 1 ? '（コピー）' : '（コピー$n）';
    final result = duplicateList(lists, id: '1', copyId: '3', suffix: suffix);
    expect(result.copy.name, 'A（コピー2）');
    expect(result.lists.length, 3);
  });

  test('コピーの名前は上限に収まり、2 単位の文字を割ると U+FFFD にする（Swift の String(decoding:)）', () {
    final name = '${'a' * 198}😀';
    final copy = copyName([], name, suffix: (_) => '（コピー）');
    expect(copy, '${'a' * 195}（コピー）');
    final cut = copyName([], '${'a' * 195}😀', suffix: (_) => '（コピー）');
    expect(cut, '${'a' * 195}（コピー）');
    final split = copyName([], '${'a' * 194}😀', suffix: (_) => '（コピー）');
    expect(split, '${'a' * 194}\u{FFFD}（コピー）');
  });

  test('duplicateList は上限と元のリストを見る', () {
    expect(
      () => duplicateList(
        [_list('1', 'A')],
        id: 'x',
        copyId: 'c',
        suffix: (_) => '（コピー）',
      ),
      _error('listDeleted'),
    );
    final many = [for (var i = 0; i < maxLists; i++) _list('$i', 'L$i')];
    expect(
      () => duplicateList(many, id: '0', copyId: 'c', suffix: (_) => '（コピー）'),
      _error('listLimit', {'max': '150'}),
    );
    expect(
      () => saveList(many, _list('new', 'N'), editing: false),
      _error('listLimit', {'max': '150'}),
    );
    final copy = duplicateList(
      [_list('1', 'A')],
      id: '1',
      copyId: 'c',
      suffix: (_) => '（コピー）',
      now: DateTime.utc(2026, 1, 2),
    ).copy;
    expect(copy.createdAt, '2026-01-02T00:00:00.000Z');
    expect(copy.records, isEmpty);
  });

  test('testCategoryAndTags', () {
    const answer =
        '{"lists":[{"id":"x","name":"X","category":"プログラミング","tags":["Go","CLI"],"createdAt":"2026-01-01","words":[{"display":"a","input":"a","annotation":""}],"records":[]},'
        '{"id":"y","name":"Y","createdAt":"2026-01-01","words":[{"display":"a","input":"a","annotation":""}],"records":[]}],"devices":[],"revision":1,"accountId":"github:1"}';
    final decoded = decodeAccountWorkspace(answer);
    expect(decoded.lists[0].category, 'プログラミング');
    expect(decoded.lists[0].tags, ['Go', 'CLI']);
    final body = encodeAccountWorkspace(decoded).toString();
    expect(body.contains('tags: [Go, CLI]'), isTrue, reason: body);
    expect('category'.allMatches(body).length, 1, reason: body);
    final edited = decoded.lists[0].copyWith(
      category: ' 語学 ',
      tags: [' Go', 'go', ''],
    );
    final saved = saveList(decoded.lists, edited, editing: true);
    expect(saved[0].category, '語学');
    expect(saved[0].tags, ['Go']);
    final copy = duplicateList(
      saved,
      id: 'x',
      copyId: 'z',
      suffix: (_) => '（コピー）',
    ).copy;
    expect(copy.tags, ['Go']);
    expect(matchesQuery(saved[0], '語学'), isTrue);
    // 公式のリストは、公式パックのラベルを持つ（typle-r v0.101.1 から）。
    expect(
      officialLists()
          .where((l) => l.category != null && (l.tags ?? []).isNotEmpty)
          .length,
      320,
    );
    expect(
      () => validateLists([
        WordList(
          id: 'a',
          name: 'A',
          words: _words,
          createdAt: 'x',
          tags: ['t' * 51],
        ),
      ]),
      throwsA(anything),
    );
  });

  test('testGroupAndLevels', () {
    const answer =
        '{"lists":[{"id":"x","name":"X","group":"Linuxコマンド","levels":["基本","初級"],"createdAt":"2026-01-01","words":[{"display":"a","input":"a","annotation":""}],"records":[]}],"devices":[],"revision":1,"accountId":"github:1"}';
    final decoded = decodeAccountWorkspace(answer);
    expect(decoded.lists[0].group, 'Linuxコマンド');
    expect(decoded.lists[0].levels, ['基本', '初級']);
    expect(decoded.lists[0].toJson()['levels'], ['基本', '初級']);
    expect(
      duplicateList(
        decoded.lists,
        id: 'x',
        copyId: 'z',
        suffix: (_) => '（コピー）',
      ).copy.group,
      isNull,
    );
    // 公式のリストは公式パックから来るので group は持たず、レベルはリストに残る。
    expect(officialLists().where((l) => l.group != null).length, 0);
    expect(officialLists().where((l) => l.levels != null).length, 302);
  });

  group('ListSearchTests（matchesName）', () {
    final list = WordList(
      id: 'a',
      name: 'macOS ターミナル',
      words: const [Word(display: 'ls', input: 'ls')],
      createdAt: '2026-11-01T00:00:00.000Z',
    );

    test('testABlankQueryMatchesEveryList', () {
      expect(matchesName(list, ''), isTrue);
      expect(matchesName(list, '   '), isTrue);
    });

    test('testMatchesPartOfTheNameIgnoringCaseAndSurroundingSpaces', () {
      expect(matchesName(list, 'MACOS'), isTrue);
      expect(matchesName(list, '  ターミナル '), isTrue);
      expect(matchesName(list, 'linux'), isFalse);
    });

    test('testLooksAtTheNameOnlyUnlikeMatchesQuery', () {
      expect(matchesName(list, 'ls'), isFalse);
      expect(matchesQuery(list, 'ls'), isTrue);
    });
  });

  test('testCurrentRecordCountIsNormalOnly', () {
    final list = WordList(
      id: 'l',
      name: 'L',
      words: const [
        Word(display: 'a', input: 'a'),
        Word(display: 'b', input: 'b'),
      ],
      records: const [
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
        StoredRecord(
          id: 'old',
          time: 6,
          date: '2026-11-01T03:00:00.000Z',
          accuracy: 100,
          wordCount: 1,
        ),
      ],
      createdAt: 'x',
    );
    expect(currentRecordCount(list), 1);
  });

  test(
    'listOverviews と sortOverviews（added は新しい順、practiced は未練習が最後、name は数を数として）',
    () {
      StoredRecord rec(String date) => StoredRecord(time: 1, date: date);
      final lists = [
        _list('a', 'List 10', records: [rec('2026-01-02T00:00:00.000Z')]),
        _list(
          'b',
          'list 2',
          words: [
            const Word(display: 'a', input: 'a'),
            const Word(display: 'b', input: 'b'),
          ],
        ),
        _list(
          'c',
          'List 3',
          records: [
            rec('2026-01-05T00:00:00.000Z'),
            rec('2026-01-03T00:00:00.000Z'),
          ],
        ),
        _list('d', 'List 3'),
      ];
      final overviews = listOverviews(lists);
      expect(overviews.map((o) => o.practiceCount), [1, 0, 2, 0]);
      expect(
        overviews[2].lastPracticed,
        DateTime.utc(2026, 1, 5).millisecondsSinceEpoch.toDouble(),
      );
      expect(overviews[1].lastPracticed, isNull);
      List<String> ids(ListOrder order) =>
          sortOverviews(overviews, order: order).map((o) => o.id).toList();
      expect(ids(ListOrder.added), ['d', 'c', 'b', 'a']);
      expect(ids(ListOrder.practiced), ['c', 'a', 'd', 'b']);
      expect(ids(ListOrder.words), ['b', 'd', 'c', 'a']);
      expect(ids(ListOrder.name), ['b', 'd', 'c', 'a']);
    },
  );

  test('validateLists は壊れた記録・重なった id・上限超えを断る', () {
    expect(
      () => validateLists([_list('a', 'A'), _list('a', 'B')]),
      _error('savedDataCorrupted'),
    );
    expect(() => validateLists([_list('', 'A')]), _error('savedDataCorrupted'));
    expect(
      () => validateLists([
        _list(
          'a',
          'A',
          records: [const StoredRecord(time: -1, date: '2026-01-01')],
        ),
      ]),
      _error('savedDataCorrupted'),
    );
    expect(
      () => validateLists([
        _list('a', 'A', records: [const StoredRecord(time: 1, date: 'nope')]),
      ]),
      _error('savedDataCorrupted'),
    );
    expect(
      () => validateLists([
        _list(
          'a',
          'A',
          records: [const StoredRecord(time: 1, date: '2026-01-01', mode: 'x')],
        ),
      ]),
      _error('savedDataCorrupted'),
    );
    expect(
      () => validateLists([
        _list(
          'a',
          'A',
          records: [
            const StoredRecord(time: 1, date: '2026-01-01', wordCount: 0),
          ],
        ),
      ]),
      _error('savedDataCorrupted'),
    );
    expect(
      () => validateLists([
        _list(
          'a',
          'A',
          records: [
            const StoredRecord(time: 1, date: '2026-01-01', accuracy: 101),
          ],
        ),
      ]),
      _error('savedDataCorrupted'),
    );
    expect(
      () => validateLists([_list('a', 'A' * 201)]),
      _error('invalidWorkspace'),
    );
    expect(
      () => validateLists([
        _list(
          'a',
          'A',
          words: [Word(display: 'a' * 1001, input: 'a')],
        ),
      ]),
      _error('invalidWorkspace'),
    );
    validateLists([
      _list(
        'a',
        'A',
        records: [
          const StoredRecord(time: 1, date: '2026-01-01', mode: 'recall'),
        ],
      ),
    ]);
  });

  test('deleteList は記録ごと消す', () {
    final lists = [_list('a', 'A'), _list('b', 'B')];
    expect(deleteList(lists, id: 'a').map((l) => l.id), ['b']);
  });

  test('normalizeLabels', () {
    final labels = normalizeLabels(category: ' ', tags: [' ', 'A', 'a']);
    expect(labels.category, isNull);
    expect(labels.tags, ['A']);
    final none = normalizeLabels(category: null, tags: null);
    expect(none.category, isNull);
    expect(none.tags, isNull);
  });
}
