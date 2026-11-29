import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/practice/practice_controller.dart';
import 'package:typle/state/providers.dart';
import 'package:typle_core/typle_core.dart';

import '../lists/harness.dart';

StoredRecord _rec(
  String id,
  int daysAgo, {
  required double time,
  double? accuracy = 100,
  int words = 2,
  String? mode,
  PracticeDevice? device,
}) => StoredRecord(
  id: id,
  time: time,
  date: isoString(DateTime.now().toUtc().subtract(Duration(days: daysAgo))),
  accuracy: accuracy,
  mistakes: 0,
  wordCount: words,
  mode: mode,
  device: device,
);

const _pad = PracticeDevice(id: 'd2', name: 'Pad', layout: '');

late List<WordList> _lists;

Future<void> _open(
  WidgetTester tester, {
  String path = '/rankings',
  double width = 1400,
}) async {
  _lists = [
    makeList(
      'a',
      'Alpha',
      ['one', 'two'],
      records: [
        _rec('a1', 10, time: 9, accuracy: 100),
        _rec('a2', 9, time: 8, accuracy: 90),
        _rec('a3', 8, time: 7, accuracy: 95),
        _rec('a4', 7, time: 6, accuracy: 100),
        _rec('a5', 6, time: 5, accuracy: 100),
        _rec('a6', 5, time: 4, accuracy: 80),
        _rec('a7', 4, time: 20, accuracy: 100, mode: 'recall'),
      ],
    ),
    makeList('b', 'Bravo', ['p']),
    makeList(
      'c',
      'Charlie',
      ['x', 'y'],
      records: [_rec('c1', 1, time: 3, device: _pad)],
    ),
  ];
  await pumpLists(tester, lists: _lists, path: path, width: width);
}

void main() {
  testWidgets('リストごとの順位が出て、記録のないリストはまとまる', (tester) async {
    await _open(tester);
    expect(find.byKey(const Key('page-rankings')), findsOneWidget);
    expect(find.byKey(const Key('ranking-a')), findsOneWidget);
    expect(find.byKey(const Key('ranking-c')), findsOneWidget);
    expect(find.byKey(const Key('ranking-b')), findsNothing);
    expect(find.text('まだ記録のないリスト（1）'), findsOneWidget);
    expect(find.text('Bravo'), findsOneWidget);
  });

  testWidgets('リストを開くと直近5回の平均が出る', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('ranking-a')));
    await tester.pumpAndSettle();
    expect(location, startsWith('/rankings'));
    expect(find.text('直近5回の平均'), findsOneWidget);
    // a2..a6 の平均時間 (8+7+6+5+4)/5 = 6.00 と正確率 (90+95+100+100+80)/5 = 93.0。
    expect(find.text('6.00'), findsWidgets);
    expect(find.text('93.0'), findsOneWidget);
    expect(find.text('自己ベスト'), findsOneWidget);
    expect(find.text('上位の記録'), findsOneWidget);
    expect(find.text('5 / 6件'), findsOneWidget);
  });

  testWidgets('/rankings?list=<id> で開くとそのリストが開いている', (tester) async {
    await _open(tester, path: '/rankings?list=c');
    expect(find.text('自己ベスト'), findsOneWidget);
    expect(find.text('Charlie'), findsWidgets);
    expect(find.byKey(const Key('ranking-a')), findsNothing);
    await tester.tap(find.byKey(const Key('rankings-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ranking-a')), findsOneWidget);
    expect(location, '/rankings');
  });

  testWidgets('正確率順と速さ順で1位が入れ替わる', (tester) async {
    await _open(tester, path: '/rankings?list=a');
    String best() =>
        tester.widget<Text>(find.byKey(const Key('rank-1-time'))).data!;
    // 正確率が同じ 100 のうち速い a5 (5.00 秒)。
    expect(best(), '5.00');
    await tester.tap(find.byKey(const Key('rankings-order-speed')));
    await tester.pumpAndSettle();
    expect(best(), '4.00');
  });

  testWidgets('モードを切り替えると別のモードの記録だけが出る', (tester) async {
    await _open(tester, path: '/rankings?list=a');
    await tester.tap(find.byKey(const Key('rankings-mode-recall')));
    await tester.pumpAndSettle();
    expect(find.text('20.00'), findsWidgets);
    expect(find.text('5 / 6件'), findsNothing);
    await tester.tap(find.byKey(const Key('rankings-mode-writing')));
    await tester.pumpAndSettle();
    expect(find.text('まだ練習していません'), findsOneWidget);
  });

  testWidgets('並び替えと検索ができる', (tester) async {
    await _open(tester);
    await tester.enterText(find.byKey(const Key('rankings-search')), 'zzz');
    await tester.pumpAndSettle();
    expect(find.textContaining('「zzz」に一致するリストはありません'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('rankings-search')), 'char');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ranking-c')), findsOneWidget);
    expect(find.byKey(const Key('ranking-a')), findsNothing);
    await tester.tap(find.byKey(const Key('rankings-sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sort-name')).last);
    await tester.pumpAndSettle();
    expect(find.text('名前順'), findsWidgets);
  });

  testWidgets('詳細から練習へ移れる', (tester) async {
    await _open(tester, path: '/rankings?list=a');
    await tester.tap(find.byKey(const Key('rankings-practice')));
    await tester.pumpAndSettle();
    expect(location, '/practice');
    expect(container.read(practiceProvider).listId, 'a');
  });

  testWidgets('375 幅でも一覧と詳細があふれない', (tester) async {
    await _open(tester, width: 375);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('ranking-a')));
    await tester.pumpAndSettle();
    expect(find.text('直近5回の平均'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('端末の記録がなくなると、端末の絞り込みは外れる', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('rankings-filter-device')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('device-opt-d2')).last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ranking-a')), findsNothing);
    await container
        .read(workspaceProvider.notifier)
        .deleteRecord(_lists[2].records.first, listId: 'c');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ranking-a')), findsOneWidget);
  });

  testWidgets('mode や list が不正でも描ける', (tester) async {
    await _open(tester, path: '/rankings?mode=bogus');
    expect(find.byKey(const Key('ranking-a')), findsOneWidget);
    await _open(tester, path: '/rankings?list=missing');
    expect(find.byKey(const Key('ranking-a')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
