import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/widgets/trend_chart.dart';
import 'package:typle/platform/links.dart';
import 'package:typle/practice/practice_controller.dart';
import 'package:typle/state/providers.dart';
import 'package:typle_core/typle_core.dart';

import '../lists/harness.dart';

/// 2026-11-26（木）12:00。週の始まりは 11-23（月）。
final _now = DateTime(2026, 11, 26, 12);

StoredRecord _rec(
  String id,
  DateTime at, {
  double time = 4,
  double? accuracy = 100,
  int words = 2,
  String? mode,
}) => StoredRecord(
  id: id,
  time: time,
  date: isoString(at.toUtc()),
  accuracy: accuracy,
  mistakes: 0,
  wordCount: words,
  mode: mode,
);

List<Uri> _opened = [];

Future<void> _open(
  WidgetTester tester,
  List<WordList> lists, {
  double width = 1400,
  double height = 1600,
}) async {
  _opened = [];
  await pumpLists(
    tester,
    lists: lists,
    path: '/home',
    width: width,
    height: height,
    overrides: [
      clockProvider.overrideWithValue(() => _now),
      linkOpenerProvider.overrideWithValue((uri) async => _opened.add(uri)),
    ],
  );
}

List<WordList> _withRecords() => [
  makeList(
    'a',
    'Alpha',
    ['one', 'two'],
    records: [
      _rec('a1', DateTime(2026, 11, 26, 10), accuracy: 100, time: 4),
      _rec('a2', DateTime(2026, 11, 25, 10), accuracy: 90, time: 6),
      _rec('a3', DateTime(2026, 11, 24, 10), accuracy: 80, time: 8),
      _rec('a0', DateTime(2026, 11, 19, 10), accuracy: 100, time: 5),
    ],
  ),
  makeList('b', 'Bravo', ['p']),
];

void main() {
  testWidgets('記録があるとき：今週のまとめ・次に練習するリスト・推移が出る', (tester) async {
    await _open(tester, _withRecords());
    expect(find.byKey(const Key('page-home')), findsOneWidget);
    expect(find.text('練習の状況'), findsOneWidget);
    // 今週 3 回・先週 1 回。
    expect(find.byKey(const Key('home-stat-count')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('home-stat-count')),
        matching: find.text('3'),
      ),
      findsOneWidget,
    );
    expect(find.text('先週より 2回多い'), findsOneWidget);
    expect(find.text('3'), findsWidgets);
    expect(find.text('今日も練習済み'), findsOneWidget);
    // 直近 4 回の平均 92.5%。
    expect(find.text('92.5'), findsOneWidget);
    // 時間：先週の同じ時点までは 11-19 の 5 秒。今週は 18 秒。
    expect(find.text('18'), findsOneWidget);
    // 次に練習するリスト：記録のない Bravo。
    expect(find.text('Bravo'), findsOneWidget);
    expect(find.text('まだ練習していません'), findsOneWidget);
    // 推移：Alpha の速さと正確率。
    expect(find.byType(TrendChart), findsNWidgets(2));
    expect(find.text('はじめての方へ'), findsNothing);
    expect(find.text('見本'), findsNothing);
  });

  testWidgets('次に練習するリストの「練習する」で練習の依頼を出して /practice へ', (tester) async {
    await _open(tester, _withRecords());
    final seen = <String?>[];
    container.listen(practiceRequestProvider, (_, v) => seen.add(v?.listId));
    await tester.tap(find.byKey(const Key('home-next-practice-b')));
    await tester.pumpAndSettle();
    expect(location, '/practice');
    expect(seen, contains('b'));
  });

  testWidgets('記録がないとき：はじめての方へのカードと見本のダッシュボード', (tester) async {
    await _open(tester, [
      makeList('a', 'Alpha', ['one']),
    ]);
    expect(find.byKey(const Key('page-home')), findsOneWidget);
    expect(find.text('はじめての方へ'), findsOneWidget);
    expect(find.text('見本'), findsOneWidget);
    expect(find.byType(TrendChart), findsWidgets);

    await tester.tap(find.byKey(const Key('home-help-guide')));
    await tester.tap(find.byKey(const Key('home-help-about')));
    expect(_opened, [Uri.parse(guideUrl), Uri.parse(aboutUrl)]);

    // 見本は押しても何も起きない。
    final preview = find.byKey(const Key('home-preview'));
    expect(tester.widget<IgnorePointer>(preview).ignoring, isTrue);
    await tester.ensureVisible(preview);
    await tester.tapAt(tester.getCenter(preview));
    await tester.pumpAndSettle();
    expect(location, '/home');
    expect(container.read(practiceRequestProvider), isNull);

    // 見本に苦手な単語の節が増えて長くなったので、始めるボタンまで戻す。
    await tester.ensureVisible(find.byKey(const Key('home-start-practice')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-start-practice')));
    await tester.pumpAndSettle();
    expect(location, '/practice');
  });

  testWidgets('「リストを作成」で /lists/new へ', (tester) async {
    await _open(tester, _withRecords());
    await tester.tap(find.byKey(const Key('home-create')));
    await tester.pumpAndSettle();
    expect(location, '/lists/new');
  });

  testWidgets('思い出すの記録だけ：正確率の欄は空の表示で例外にならない', (tester) async {
    await _open(tester, [
      makeList(
        'a',
        'Alpha',
        ['one'],
        records: [_rec('r', DateTime(2026, 11, 26, 9), mode: 'recall')],
      ),
    ]);
    expect(tester.takeException(), isNull);
    expect(find.text('—'), findsOneWidget);
    expect(find.text('正確率のある記録がありません'), findsOneWidget);
    expect(find.text('見本'), findsNothing);
  });

  testWidgets('通常の記録が 1 件だけ：比べる記録がなく、推移は 2 回から', (tester) async {
    await _open(tester, [
      makeList(
        'a',
        'Alpha',
        ['one'],
        records: [_rec('r', DateTime(2026, 11, 26, 9), accuracy: 95)],
      ),
    ]);
    expect(tester.takeException(), isNull);
    expect(find.text('95.0'), findsOneWidget);
    expect(find.text('比べる記録がまだありません'), findsOneWidget);
    expect(find.text('記録が2回以上になると推移を表示します。'), findsOneWidget);
    expect(find.byType(TrendChart), findsNothing);
  });

  testWidgets('正確率のない記録だけでも例外にならない', (tester) async {
    await _open(tester, [
      makeList(
        'a',
        'Alpha',
        ['one'],
        records: [
          _rec('r1', DateTime(2026, 11, 26, 9), accuracy: null),
          _rec('r2', DateTime(2026, 11, 25, 9), accuracy: null),
        ],
      ),
    ]);
    expect(tester.takeException(), isNull);
    expect(find.text('—'), findsOneWidget);
    expect(find.text('この項目のある記録が2回以上になると表示します。'), findsOneWidget);
  });

  testWidgets('375×812 ではみ出さない（記録あり）', (tester) async {
    await _open(tester, _withRecords(), width: 375, height: 812);
    expect(tester.takeException(), isNull);
  });

  testWidgets('375×812 ではみ出さない（見本）', (tester) async {
    await _open(
      tester,
      [
        makeList('a', 'Alpha', ['one']),
      ],
      width: 375,
      height: 812,
    );
    expect(tester.takeException(), isNull);
  });
}
