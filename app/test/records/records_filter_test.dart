import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/records/records_page.dart';
import 'package:typle_core/typle_core.dart';

import '../lists/harness.dart';

StoredRecord _rec(String id, DateTime at) => StoredRecord(
  id: id,
  time: 10,
  date: isoString(at.toUtc()),
  accuracy: 100,
  mistakes: 0,
  wordCount: 2,
);

List<WordList> _lists() {
  final now = DateTime.now();
  return [
    makeList(
      'a',
      'Alpha',
      ['one', 'two'],
      records: [
        _rec('a1', now.subtract(const Duration(minutes: 1))),
        _rec('a2', now.subtract(const Duration(days: 1))),
      ],
    ),
    makeList(
      'b',
      'Bravo',
      ['p'],
      records: [_rec('b1', now.subtract(const Duration(minutes: 2)))],
    ),
  ];
}

/// 単語パックの画面でリストのパックを開き（`?list=`）、リストのメニューから「練習記録を見る」を押す。
Future<void> _showRecordsFromMenu(WidgetTester tester, String id) async {
  router.go('/edit?list=$id');
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('menu-$id')));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining('練習記録を見る').last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('単語リストの「練習記録を見る」で、記録の画面がそのリストで絞られて開く', (tester) async {
    await pumpLists(tester, lists: _lists());
    await _showRecordsFromMenu(tester, 'a');
    expect(location, '/records');
    expect(find.byKey(const Key('page-records')), findsOneWidget);
    expect(find.text('2件 / 全3件'), findsOneWidget);
    expect(find.byKey(const Key('records-filter-clear')), findsOneWidget);
    expect(container.read(recordsListRequestProvider), isNull);
  });

  testWidgets('絞り込みを解除したあとでも、もう一度開けばまた絞られる', (tester) async {
    await pumpLists(tester, lists: _lists());
    await _showRecordsFromMenu(tester, 'b');
    expect(find.text('1件 / 全3件'), findsOneWidget);

    await tester.tap(find.byKey(const Key('records-filter-clear')));
    await tester.pumpAndSettle();
    expect(find.text('3件'), findsOneWidget);

    await _showRecordsFromMenu(tester, 'b');
    expect(location, '/records');
    expect(find.text('1件 / 全3件'), findsOneWidget);

    await _showRecordsFromMenu(tester, 'a');
    expect(find.text('2件 / 全3件'), findsOneWidget);
  });

  testWidgets('サイドバーなどから開けば絞り込まない', (tester) async {
    await pumpLists(tester, lists: _lists(), path: '/records');
    expect(find.text('3件'), findsOneWidget);
    expect(find.byKey(const Key('records-filter-clear')), findsNothing);
  });
}
