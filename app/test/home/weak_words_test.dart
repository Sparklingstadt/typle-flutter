import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/practice/practice_controller.dart';
import 'package:typle/state/providers.dart';
import 'package:typle_core/typle_core.dart';

import '../helpers/semantics.dart';
import '../lists/harness.dart';

/// 2026-11-26（木）12:00 から。練習の画面で打つたびに進める。
var _nowMs = DateTime(2026, 11, 26, 12).millisecondsSinceEpoch;

StoredRecord _rec(String id, DateTime at, List<String> missed) => StoredRecord(
  id: id,
  time: 4,
  date: isoString(at.toUtc()),
  accuracy: 90,
  mistakes: missed.length,
  wordCount: 8,
  missed: [for (final w in missed) MissedWord(word: w, count: 1)],
);

WordList _list(
  String id,
  List<String> words, {
  List<List<String>> missed = const [],
  List<Word>? wordObjects,
}) => WordList(
  id: id,
  name: 'List $id',
  words: wordObjects ?? [for (final w in words) Word(display: w, input: w)],
  records: [
    for (final (i, m) in missed.indexed)
      _rec('$id$i', DateTime(2026, 11, 25 - i, 10), m),
  ],
  createdAt: '2026-01-01T00:00:00.000Z',
);

Future<void> _open(
  WidgetTester tester,
  List<WordList> lists, {
  double width = 1400,
  double height = 2400,
  Object? failNextWriteWith,
}) async {
  _nowMs = DateTime(2026, 11, 26, 12).millisecondsSinceEpoch;
  await pumpLists(
    tester,
    lists: lists,
    path: '/home',
    width: width,
    height: height,
    failNextWriteWith: failNextWriteWith,
    overrides: [
      clockProvider.overrideWithValue(
        () => DateTime.fromMillisecondsSinceEpoch(_nowMs),
      ),
    ],
  );
}

Finder _card(String id) => find.byKey(Key('home-weak-list-$id'));

Finder _in(String id, String text) =>
    find.descendant(of: _card(id), matching: find.text(text));

/// 練習の欄に [text] を 1 文字ずつ打つ。
Future<void> _type(WidgetTester tester, String text) async {
  for (final ch in text.split('')) {
    _nowMs += 200;
    final field = find.byType(TextField);
    final typed = tester.widget<TextField>(field).controller!.text;
    await tester.enterText(field, typed + ch);
    await tester.pump();
  }
}

void main() {
  testWidgets('苦手な単語：最大 3 リスト・各 6 語、残りは「ほか n 語」、語ごとに「n 回」', (tester) async {
    final eight = ['w1', 'w2', 'w3', 'w4', 'w5', 'w6', 'w7', 'w8'];
    await _open(tester, [
      // 8 語が苦手。w1 は 2 回間違えた。
      _list('a', eight, missed: [eight, eight.take(1).toList()]),
      _list(
        'b',
        ['b1', 'b2', 'b3'],
        missed: [
          ['b1', 'b2', 'b3'],
        ],
      ),
      _list(
        'c',
        ['c1', 'c2'],
        missed: [
          ['c1', 'c2'],
        ],
      ),
      // 苦手な単語が一番少ないので出ない。
      _list(
        'd',
        ['d1'],
        missed: [
          ['d1'],
        ],
      ),
    ]);
    expect(find.text('苦手な単語'), findsOneWidget);
    expect(_card('a'), findsOneWidget);
    expect(_card('b'), findsOneWidget);
    expect(_card('c'), findsOneWidget);
    expect(_card('d'), findsNothing);

    for (final w in eight.take(6)) {
      expect(_in('a', w), findsOneWidget);
    }
    expect(_in('a', 'w7'), findsNothing);
    expect(_in('a', 'w8'), findsNothing);
    expect(_in('a', 'ほか 2 語'), findsOneWidget);
    expect(_in('a', '2回'), findsOneWidget);
    expect(_in('a', '1回'), findsNWidgets(5));
    expect(_in('a', '苦手な 8 語だけ練習する'), findsOneWidget);
    expect(
      find.descendant(of: _card('b'), matching: find.textContaining('ほか')),
      findsNothing,
    );
    expect(_in('b', '苦手な 3 語だけ練習する'), findsOneWidget);
  });

  testWidgets('苦手な単語がなければ 1 行の案内', (tester) async {
    await _open(tester, [
      _list('a', ['one'], missed: [<String>[]]),
    ]);
    expect(find.byKey(const Key('home-weak-none')), findsOneWidget);
    expect(find.text('まだ苦手な単語はありません。練習で間違えた単語がここに出ます。'), findsOneWidget);
  });

  testWidgets('表示と打つ文字が違えば両方、注釈があれば意味も出る', (tester) async {
    await _open(tester, [
      _list(
        'a',
        const [],
        wordObjects: const [
          Word(display: '猫', input: 'neko', annotation: '猫 / cat'),
        ],
        missed: [
          ['neko'],
        ],
      ),
    ]);
    expect(_in('a', '猫 neko'), findsOneWidget);
    expect(_in('a', 'cat'), findsOneWidget);
  });

  testWidgets('記録がない人の見本にも苦手な単語が出る', (tester) async {
    await _open(tester, [
      _list('a', ['one']),
    ]);
    final preview = find.byKey(const Key('home-preview'));
    expect(preview, findsOneWidget);
    expect(
      find.descendant(of: preview, matching: find.text('苦手な単語')),
      findsOneWidget,
    );
    for (final w in [
      'git rebase -i',
      'git add -p',
      'git commit --amend',
      'idempotent',
      'deprecate',
      'throughput',
    ]) {
      expect(
        find.descendant(of: preview, matching: find.text(w)),
        findsOneWidget,
        reason: w,
      );
    }
  });

  Finder cell(String id, int i) => find.byKey(Key('home-weak-word-$id-$i'));

  WordList sixWords() => _list(
    'a',
    const [],
    wordObjects: [
      for (var i = 0; i < 6; i++)
        Word(
          display: 'w$i',
          input: 'w$i',
          // 1 語目だけ意味を持つ。同じ段のほかの語も同じ高さになる。
          annotation: i == 0 ? 'meaning' : '',
        ),
    ],
    missed: [
      [for (var i = 0; i < 6; i++) 'w$i'],
    ],
  );

  testWidgets('iPad の幅（744 の縦向きでも）では Swift 版と同じく 3 列', (tester) async {
    for (final width in [744.0, 700.0, 1024.0]) {
      await _open(tester, [sixWords()], width: width);
      final tops = [
        for (var i = 0; i < 6; i++) tester.getTopLeft(cell('a', i)).dy,
      ];
      expect(tops[1], tops[0], reason: 'width $width');
      expect(tops[2], tops[0], reason: 'width $width');
      expect(tops[3], greaterThan(tops[0]), reason: 'width $width');
      expect(tops[4], tops[3], reason: 'width $width');
      expect(tops[5], tops[3], reason: 'width $width');
    }
  });

  testWidgets('同じ段の語は同じ高さ（意味のない語も意味のある語にそろう）', (tester) async {
    await _open(tester, [sixWords()]);
    final heights = [
      for (var i = 0; i < 3; i++) tester.getSize(cell('a', i)).height,
    ];
    expect(heights[1], heights[0]);
    expect(heights[2], heights[0]);
  });

  testWidgets('語・意味・回数を 1 つの読み上げにまとめる', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester, [sixWords()]);
    expect(
      tester.getSemantics(
        find.descendant(of: cell('a', 0), matching: find.text('w0')),
      ),
      isSemantics(label: 'w0\nmeaning\n1回'),
    );
    semantics.dispose();
  });

  testWidgets('375×812 でもはみ出さない', (tester) async {
    await _open(
      tester,
      [
        _list(
          'a',
          const [],
          wordObjects: [
            for (var i = 0; i < 8; i++)
              Word(
                display: 'a-very-long-word-number-$i-that-does-not-fit',
                input: 'a-very-long-word-number-$i-that-does-not-fit',
                annotation: 'とても長い意味の説明がここに入ります $i',
              ),
          ],
          missed: [
            [
              for (var i = 0; i < 8; i++)
                'a-very-long-word-number-$i-that-does-not-fit',
            ],
          ],
        ),
      ],
      width: 375,
      height: 812,
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('home-weak-practice-a')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('「苦手な単語だけ練習」：その語だけを記録なしで練習し、終わるとリストに weakReview が残る。'
      '正しく打てた語はホームから消える', (tester) async {
    await _open(tester, [
      _list(
        'a',
        ['cat', 'dog', 'owl'],
        missed: [
          ['cat', 'owl'],
        ],
      ),
    ]);
    expect(_in('a', 'cat'), findsOneWidget);
    expect(_in('a', 'owl'), findsOneWidget);
    expect(_in('a', 'dog'), findsNothing);

    await tester.tap(find.byKey(const Key('home-weak-practice-a')));
    await tester.pumpAndSettle();
    expect(location, '/practice');
    final s = container.read(practiceProvider);
    expect(s.listId, 'a');
    expect(s.review, ReviewKind.weak);
    expect([for (final w in s.reviewWords!) w.input], ['cat', 'owl']);
    expect(find.text('苦手な 2 語のおさらい（記録しません）'), findsOneWidget);

    // cat は正しく、owl は間違えて打つ。
    await _type(tester, 'cat');
    await _type(tester, 'oxwl');
    await tester.pumpAndSettle();
    expect(container.read(practiceProvider).finished, isTrue);
    expect(container.read(practiceProvider).saveState, SaveState.saved);
    expect(find.byKey(const Key('result-review-note')), findsOneWidget);

    final saved = savedLists.single;
    expect(saved.records, hasLength(1), reason: '復習は記録しない');
    expect(saved.weakReview, isNotNull);
    expect([for (final m in saved.weakReview!.missed!) m.word], ['owl']);

    router.go('/home');
    await tester.pumpAndSettle();
    expect(_in('a', 'cat'), findsNothing);
    expect(_in('a', 'owl'), findsOneWidget);
  });

  testWidgets('weakReview の保存に失敗したら「もう一度保存」で保存し直す', (tester) async {
    await _open(tester, [
      _list(
        'a',
        ['cat', 'dog'],
        missed: [
          ['cat'],
        ],
      ),
    ], failNextWriteWith: const TypleError('localWriteFailed'));
    await tester.tap(find.byKey(const Key('home-weak-practice-a')));
    await tester.pumpAndSettle();
    await _type(tester, 'cat');
    await tester.pumpAndSettle();
    expect(container.read(practiceProvider).saveState, SaveState.failed);
    expect(savedLists.single.weakReview, isNull);

    await tester.tap(find.byKey(const Key('result-retry')));
    await tester.pumpAndSettle();
    expect(container.read(practiceProvider).saveState, SaveState.saved);
    expect(savedLists.single.weakReview, isNotNull);
    expect(savedLists.single.weakReview!.missed, isNull);
    expect(savedLists.single.records, hasLength(1));
  });

  testWidgets('練習中に「苦手な単語だけ練習」を頼むと、確認してから切り替える', (tester) async {
    await _open(tester, [
      _list(
        'a',
        ['cat', 'dog', 'owl'],
        missed: [
          ['owl'],
        ],
      ),
    ]);
    router.go('/practice');
    await tester.pumpAndSettle();
    await _type(tester, 'c');
    expect(container.read(practiceProvider).running, isTrue);

    container
        .read(practiceRequestProvider.notifier)
        .request('a', review: ReviewKind.weak);
    await tester.pumpAndSettle();
    expect(find.text('練習を中断しますか？'), findsOneWidget);
    await tester.tap(find.byKey(const Key('switch-confirm')));
    await tester.pumpAndSettle();
    final s = container.read(practiceProvider);
    expect(s.review, ReviewKind.weak);
    expect([for (final w in s.reviewWords!) w.input], ['owl']);
  });

  testWidgets('「苦手な単語だけ練習」は読み上げのダブルタップでも始まる', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester, [
      _list(
        'a',
        ['cat', 'dog', 'owl'],
        missed: [
          ['cat', 'owl'],
        ],
      ),
    ]);
    await semanticTap(tester, find.byKey(const Key('home-weak-practice-a')));
    await tester.pumpAndSettle();
    expect(location, '/practice');
    expect(container.read(practiceProvider).review, ReviewKind.weak);
    semantics.dispose();
  });
}
