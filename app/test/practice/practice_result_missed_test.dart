import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/l10n/app_localizations.dart';
import 'package:typle/practice/practice_controller.dart';
import 'package:typle/practice/widgets/practice_result.dart';
import 'package:typle/state/providers.dart';
import 'package:typle_core/typle_core.dart' hide settle;

import 'recall_test.dart'
    show container, list, pumpPractice, settle, state, typeWord, unmount, word;

/// 1 行に並ぶ広い幅（560〜650 ほど）で、間違えた単語の表だけを出す。
Future<void> pumpMissed(
  WidgetTester tester, {
  required double width,
  required List<Word> words,
  required List<WordMistake> mistakes,
  bool writing = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1200, 800);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('ja'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: MissedWordsView(
              words: words,
              mistakes: mistakes,
              writing: writing,
            ),
          ),
        ),
      ),
    ),
  );
}

final missedTile = find.byKey(const Key('result-missed'));
final reviewButton = find.byKey(const Key('result-review'));
final banner = find.byKey(const Key('practice-reviewing'));

List<StoredRecord> savedRecords() =>
    container.read(workspaceProvider).value!.lists.first.records;

/// 間違えた単語の表の 1 行目の単語（RichText）の中で、赤い下線を引いた部分。
List<String> underlined(WidgetTester tester) {
  final rich = tester.widget<RichText>(
    find.descendant(
      of: find.byKey(const Key('missed-word-0')),
      matching: find.byType(RichText),
    ),
  );
  final found = <String>[];
  rich.text.visitChildren((span) {
    if (span is TextSpan &&
        span.style?.decoration == TextDecoration.underline &&
        span.text != null) {
      found.add(span.text!);
    }
    return true;
  });
  return found;
}

void main() {
  final words = [
    word('cat', annotation: 'cat / 猫'),
    word('dog', annotation: '犬'),
    word('owl'),
  ];

  testWidgets('間違えた単語のタイルと表：単語・意味・どう間違えたか・回数、最初の誤打に赤い下線', (tester) async {
    await pumpPractice(tester, lists: [list('a', words)]);
    await typeWord(tester, 'cxxat');
    await typeWord(tester, 'dog');
    await typeWord(tester, 'owl');
    expect(state().finished, isTrue);
    await settle(tester);

    // 「単語数」のタイルは「間違えた単語」（n / 全体）になる。
    expect(
      find.descendant(of: missedTile, matching: find.text('間違えた単語')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: missedTile, matching: find.text('1')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: missedTile, matching: find.text('/ 3 語')),
      findsOneWidget,
    );

    final row = find.byKey(const Key('missed-row-0'));
    expect(row, findsOneWidget);
    expect(find.byKey(const Key('missed-row-1')), findsNothing);
    expect(find.descendant(of: row, matching: find.text('猫')), findsOneWidget);
    expect(
      find.descendant(of: row, matching: find.text('2文字目で x と打った')),
      findsOneWidget,
    );
    expect(find.descendant(of: row, matching: find.text('2回')), findsOneWidget);
    expect(underlined(tester), ['a']);
    expect(find.text('間違えた 1 語だけ練習する'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('間違えた単語がなければ 1 行の案内だけで、復習のボタンはない', (tester) async {
    await pumpPractice(tester, lists: [list('a', words)]);
    for (final w in ['cat', 'dog', 'owl']) {
      await typeWord(tester, w);
    }
    await settle(tester);
    expect(find.text('間違えた単語はありません。'), findsOneWidget);
    expect(find.byKey(const Key('missed-row-0')), findsNothing);
    expect(reviewButton, findsNothing);
    expect(
      find.descendant(of: missedTile, matching: find.text('0')),
      findsOneWidget,
    );
    await unmount(tester);
  });

  testWidgets('空白を打ち間違えたら「スペース」と書く', (tester) async {
    await pumpPractice(
      tester,
      lists: [
        list('a', [word('ab')]),
      ],
    );
    await typeWord(tester, 'a ');
    await typeWord(tester, 'b');
    await settle(tester);
    expect(find.text('2文字目で スペース と打った'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('間違えた語だけもう一度：帯が出て、記録せずベストとも比べない', (tester) async {
    await pumpPractice(tester, lists: [list('a', words)]);
    await typeWord(tester, 'cxat');
    await typeWord(tester, 'dog');
    await typeWord(tester, 'oxwl');
    await settle(tester);
    expect(savedRecords(), hasLength(1));
    expect(find.text('間違えた 2 語だけ練習する'), findsOneWidget);

    await tester.tap(reviewButton);
    await settle(tester);
    expect(state().review, ReviewKind.missed);
    expect(state().reviewWords!.map((w) => w.input), ['cat', 'owl']);
    expect(state().finished, isFalse);
    expect(banner, findsOneWidget);
    expect(find.text('間違えた 2 語のおさらい（記録しません）'), findsOneWidget);

    // 今度はミスなく速く打つ：記録すれば新しいベストになるが、復習は記録しない。
    await typeWord(tester, 'cat');
    await typeWord(tester, 'owl');
    expect(state().finished, isTrue);
    await settle(tester);
    expect(state().record, isNull);
    expect(state().saveState, SaveState.idle);
    expect(savedRecords(), hasLength(1));
    expect(find.text('間違えた単語のおさらいは記録しません。'), findsOneWidget);
    expect(find.text('自己ベスト更新'), findsNothing);
    expect(find.textContaining('記録を保存'), findsNothing);
    expect(find.textContaining('練習記録を保存しました'), findsNothing);
    expect(
      find.descendant(of: missedTile, matching: find.text('/ 2 語')),
      findsOneWidget,
    );
    expect(find.text('間違えた単語はありません。'), findsOneWidget);
    expect(banner, findsOneWidget);
    await unmount(tester);
  });

  testWidgets('復習の結果でもう一度（Enter・Esc）は、リスト全体に戻る', (tester) async {
    await pumpPractice(tester, lists: [list('a', words)]);
    await typeWord(tester, 'cxat');
    await typeWord(tester, 'dog');
    await typeWord(tester, 'owl');
    await settle(tester);
    await tester.tap(reviewButton);
    await settle(tester);
    expect(state().review, ReviewKind.missed);
    await typeWord(tester, 'cat');
    await settle(tester);
    expect(state().finished, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);
    expect(state().review, isNull);
    expect(state().reviewWords, isNull);
    expect(banner, findsNothing);
    await typeWord(tester, 'cat');
    await typeWord(tester, 'dog');
    await typeWord(tester, 'owl');
    await settle(tester);
    expect(state().finished, isTrue);
    expect(savedRecords(), hasLength(2));
    await unmount(tester);
  });

  testWidgets('復習の途中の Esc もリスト全体に戻る', (tester) async {
    await pumpPractice(tester, lists: [list('a', words)]);
    await typeWord(tester, 'cxat');
    await typeWord(tester, 'dog');
    await typeWord(tester, 'owl');
    await settle(tester);
    await tester.tap(reviewButton);
    await settle(tester);
    await typeWord(tester, 'c');
    expect(state().running, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);
    expect(state().review, isNull);
    expect(state().running, isFalse);
    expect(banner, findsNothing);
    await unmount(tester);
  });

  test('startReview に語がなければリスト全体の練習になる', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(practiceProvider.notifier).select('a');
    c.read(practiceProvider.notifier).startReview(ReviewKind.missed, const []);
    expect(c.read(practiceProvider).review, isNull);
    expect(c.read(practiceProvider).reviewWords, isNull);
    c.read(practiceProvider.notifier).startReview(ReviewKind.weak, [
      word('cat'),
    ]);
    expect(c.read(practiceProvider).review, ReviewKind.weak);
    final full = list('a', words);
    expect(c.read(practiceProvider).practised(full).words.map((w) => w.input), [
      'cat',
    ]);
    expect(
      c.read(practiceProvider).practised(list('b', words)).words,
      hasLength(3),
    );
  });

  testWidgets('広い幅で読めた文字が長くても、どう間違えたかは折り返してはみ出さない', (tester) async {
    for (final width in [560.0, 600.0, 650.0]) {
      await pumpMissed(
        tester,
        width: width,
        words: const [Word(display: '漢字', input: 'かんじ', annotation: 'kanji')],
        mistakes: [
          WordMistake(index: 0, count: 1, typed: 'これはとても長い読み取りの結果です' * 3),
        ],
        writing: true,
      );
      expect(tester.takeException(), isNull, reason: 'width $width');
      final row = tester.getRect(find.byKey(const Key('missed-row-0')));
      expect(row.right, lessThanOrEqualTo(width));
    }
  });

  testWidgets('復習の途中で切り替えるときの確認は、復習の語数を出す', (tester) async {
    await pumpPractice(
      tester,
      lists: [
        list('a', words),
        list('b', [word('bee')]),
      ],
    );
    await typeWord(tester, 'cxat');
    await typeWord(tester, 'dog');
    await typeWord(tester, 'oxwl');
    await settle(tester);
    await tester.tap(reviewButton);
    await settle(tester);
    expect(state().review, ReviewKind.missed);
    await typeWord(tester, 'cat');
    expect(state().running, isTrue);

    await tester.tap(find.byKey(const ValueKey('aside-b')));
    await settle(tester);
    expect(
      find.text('「List a」の進捗（1 / 2 語）は記録されません。「List b」に切り替えます。'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('switch-continue')));
    await settle(tester);
    await unmount(tester);
  });

  testWidgets('広い幅では意味の欄が残りの幅を取り、回数は行の右端にある', (tester) async {
    await pumpMissed(
      tester,
      width: 900,
      words: const [Word(display: 'cat', input: 'cat', annotation: 'cat / 猫')],
      mistakes: const [
        WordMistake(index: 0, count: 2, position: 1, typed: 'x'),
      ],
    );
    final row = tester.getRect(find.byKey(const Key('missed-row-0')));
    final count = tester.getRect(find.text('2回'));
    expect(count.right, closeTo(row.right, 2));
    final how = tester.getRect(find.text('2文字目で x と打った'));
    // 意味の欄（単語の欄のあと）が、間違え方の文の手前まで広がる。
    final meaning = tester.getRect(find.text('猫'));
    expect(how.left - meaning.left, greaterThan(400));
  });
}
