import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle_core/typle_core.dart';

import '../lists/harness.dart';

String _iso(DateTime utc) => isoString(utc);

StoredRecord _rec(
  String id,
  DateTime date, {
  double time = 10,
  double? accuracy = 100,
  int? mistakes = 0,
  int? wordCount = 2,
  PracticeDevice? device,
  String? mode,
}) => StoredRecord(
  id: id,
  time: time,
  date: _iso(date),
  accuracy: accuracy,
  mistakes: mistakes,
  wordCount: wordCount,
  device: device,
  mode: mode,
);

const _mac = PracticeDevice(id: 'd1', name: 'Mac', layout: 'JIS');
const _pad = PracticeDevice(id: 'd2', name: 'Pad', layout: '');

late List<WordList> _lists;

void _setup() {
  final now = DateTime.now().toUtc();
  _lists = [
    makeList(
      'a',
      'Alpha',
      ['one', 'two'],
      records: [
        _rec('a1', now.subtract(const Duration(minutes: 1)), device: _mac),
        _rec(
          'a2',
          now.subtract(const Duration(days: 3)),
          time: 12.5,
          accuracy: 90,
          mistakes: 2,
          device: _pad,
        ),
      ],
    ),
    makeList(
      'b',
      'Bravo',
      ['p'],
      records: [
        _rec(
          'b1',
          now.subtract(const Duration(days: 3, hours: 1)),
          wordCount: 1,
          mode: 'recall',
        ),
      ],
    ),
  ];
}

Future<void> _open(WidgetTester tester, {double width = 1400}) async {
  _setup();
  await pumpLists(tester, lists: _lists, path: '/records', width: width);
}

void main() {
  testWidgets('日ごとの見出しの下に新しい順で並ぶ', (tester) async {
    await _open(tester);
    expect(find.byKey(const Key('page-records')), findsOneWidget);
    expect(find.textContaining('今日・'), findsOneWidget);
    expect(find.text('3件 / 3件'), findsNothing);
    expect(find.text('3件'), findsOneWidget);
    expect(find.byKey(const Key('row-a-a1')), findsOneWidget);
    // 今日の行は 3 日前の行より上。
    final today = tester.getTopLeft(find.byKey(const Key('row-a-a1'))).dy;
    final old = tester.getTopLeft(find.byKey(const Key('row-a-a2'))).dy;
    expect(today, lessThan(old));
    expect(find.text('思い出す'), findsOneWidget);
    expect(find.text('ベスト'), findsWidgets);
  });

  testWidgets('リストと端末で絞り込め、解除できる', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('records-filter-list')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('list-opt-b')).last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('row-b-b1')), findsOneWidget);
    expect(find.byKey(const Key('row-a-a1')), findsNothing);
    expect(find.text('1件 / 全3件'), findsOneWidget);

    await tester.tap(find.byKey(const Key('records-filter-clear')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('row-a-a1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('records-filter-device')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('device-opt-d2')).last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('row-a-a2')), findsOneWidget);
    expect(find.byKey(const Key('row-a-a1')), findsNothing);
  });

  testWidgets('条件に合う記録がなければその旨が出る', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('records-filter-list')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('list-opt-b')).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('records-filter-device')));
    await tester.pumpAndSettle();
    // Bravo の記録は端末なしだけ。
    await tester.tap(find.byKey(const Key('device-opt-none')).last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('row-b-b1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('records-filter-list')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('list-opt-a')).last);
    await tester.pumpAndSettle();
    expect(find.text('条件に合う記録はありません'), findsOneWidget);
  });

  testWidgets('削除は確認のあとで消える', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('delete-a-a1')));
    await tester.pumpAndSettle();
    expect(find.text('この練習記録を削除しますか？'), findsOneWidget);
    await tester.tap(find.text('キャンセル'));
    await tester.pumpAndSettle();
    expect(savedLists.first.records.length, 2);

    await tester.tap(find.byKey(const Key('delete-a-a1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('削除する'));
    await tester.pumpAndSettle();
    expect(savedLists.first.records.map((r) => r.id), ['a2']);
    expect(find.byKey(const Key('row-a-a1')), findsNothing);
    expect(find.textContaining('練習記録（'), findsOneWidget);
  });

  testWidgets('保存に失敗した削除はエラーを出し、記録は残る', (tester) async {
    _setup();
    await pumpLists(
      tester,
      lists: _lists,
      path: '/records',
      failNextWriteWith: const TypleError('workspaceRequestFailed'),
    );
    await tester.tap(find.byKey(const Key('delete-a-a1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('削除する'));
    await tester.pumpAndSettle();
    expect(savedLists.first.records.length, 2);
    expect(find.byKey(const Key('row-a-a1')), findsOneWidget);
    expect(find.text('データを取得・保存できませんでした。'), findsOneWidget);
  });

  testWidgets('記録がないときは案内が出て、練習へ移れる', (tester) async {
    await pumpLists(
      tester,
      lists: [
        makeList('a', 'Alpha', ['one']),
      ],
      path: '/records',
    );
    expect(find.text('まだ練習記録がありません'), findsOneWidget);
    await tester.tap(find.byKey(const Key('records-empty-practice')));
    await tester.pumpAndSettle();
    expect(location, '/practice');
  });

  testWidgets('375 幅でもあふれない', (tester) async {
    await _open(tester, width: 375);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('row-a-a1')), findsOneWidget);
  });
}
