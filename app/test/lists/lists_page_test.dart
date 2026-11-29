import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/widgets/typle_button.dart';
import 'package:typle/practice/practice_controller.dart';
import 'package:typle_core/typle_core.dart';

import 'harness.dart';

final _lists = [
  makeList('a', 'Alpha', ['one', 'two']),
  makeList('c', 'Charlie', ['x', 'y', 'z', 'w']),
  makeList('b', 'Bravo', ['p']),
];

double _top(WidgetTester tester, String text) =>
    tester.getTopLeft(find.text(text)).dy;

Future<void> _openMenu(WidgetTester tester, String id) async {
  await tester.tap(find.byKey(Key('menu-$id')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('リストの名前と語数と件数が出る', (tester) async {
    await pumpLists(tester, lists: _lists);
    expect(find.text('単語リスト'), findsWidgets);
    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('2語'), findsOneWidget);
    expect(find.text('3件'), findsOneWidget);
    expect(find.text('3 / 150'), findsOneWidget);
    expect(find.text('まだ練習していません'), findsNWidgets(3));
  });

  testWidgets('検索で絞られ、一致しなければその旨が出る', (tester) async {
    await pumpLists(tester, lists: _lists);
    await tester.enterText(find.byKey(const Key('lists-search')), 'bra');
    await tester.pumpAndSettle();
    expect(find.text('Bravo'), findsOneWidget);
    expect(find.text('Alpha'), findsNothing);
    expect(find.text('1件 / 全3件'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('lists-search')), 'zzz');
    await tester.pumpAndSettle();
    expect(find.textContaining('「zzz」に一致するリストはありません'), findsOneWidget);
  });

  testWidgets('並び替えが ListOrder の各値で効く', (tester) async {
    await pumpLists(tester, lists: _lists);
    // 追加した順は新しいものが上。
    expect(_top(tester, 'Bravo'), lessThan(_top(tester, 'Charlie')));
    expect(_top(tester, 'Charlie'), lessThan(_top(tester, 'Alpha')));

    Future<void> choose(ListOrder order, String label) async {
      await tester.tap(find.byKey(const Key('lists-order')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('order-${order.value}')).last);
      await tester.pumpAndSettle();
      expect(find.text(label), findsWidgets);
    }

    await choose(ListOrder.name, '名前順');
    expect(_top(tester, 'Alpha'), lessThan(_top(tester, 'Bravo')));
    expect(_top(tester, 'Bravo'), lessThan(_top(tester, 'Charlie')));

    await choose(ListOrder.words, '単語が多い順');
    expect(_top(tester, 'Charlie'), lessThan(_top(tester, 'Alpha')));
    expect(_top(tester, 'Alpha'), lessThan(_top(tester, 'Bravo')));

    await choose(ListOrder.added, '追加した順');
    expect(_top(tester, 'Bravo'), lessThan(_top(tester, 'Alpha')));

    await choose(ListOrder.practiced, '最近練習した順');
    expect(find.text('Alpha'), findsOneWidget);
  });

  testWidgets('練習するで練習に移り、そのリストが選ばれる', (tester) async {
    await pumpLists(tester, lists: _lists);
    await tester.tap(find.byKey(const Key('practice-c')));
    await tester.pumpAndSettle();
    expect(location, '/practice');
    expect(container.read(practiceProvider).listId, 'c');
  });

  testWidgets('複製で（コピー）付きのリストが増える', (tester) async {
    await pumpLists(tester, lists: _lists);
    await _openMenu(tester, 'a');
    await tester.tap(find.text('複製'));
    await tester.pumpAndSettle();
    expect(savedLists.length, 4);
    expect(savedLists.last.name, 'Alpha（コピー）');
    expect(find.text('Alpha（コピー）'), findsOneWidget);
    expect(find.textContaining('を作成しました'), findsOneWidget);
    expect(find.text('4件'), findsOneWidget);
  });

  testWidgets('削除は確認のあとに消え、やめれば残る', (tester) async {
    await pumpLists(tester, lists: _lists);
    await _openMenu(tester, 'a');
    await tester.tap(find.text('削除'));
    await tester.pumpAndSettle();
    expect(find.text('「Alpha」を削除しますか？'), findsOneWidget);
    expect(find.text('単語リストを削除します。'), findsOneWidget);
    await tester.tap(find.text('キャンセル'));
    await tester.pumpAndSettle();
    expect(savedLists.length, 3);

    await _openMenu(tester, 'a');
    await tester.tap(find.text('削除'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('削除する'));
    await tester.pumpAndSettle();
    expect(savedLists.map((l) => l.id), ['c', 'b']);
    expect(find.text('Alpha'), findsNothing);
    expect(find.text('「Alpha」を削除しました。'), findsOneWidget);
  });

  testWidgets('記録のあるリストの削除は記録も消える旨を出す', (tester) async {
    final list = makeList(
      'r',
      'Rec',
      ['a'],
      records: [
        const StoredRecord(
          time: 1.5,
          date: '2026-02-01T00:00:00.000Z',
          wordCount: 1,
        ),
      ],
    );
    await pumpLists(tester, lists: [list]);
    await _openMenu(tester, 'r');
    await tester.tap(find.text('削除'));
    await tester.pumpAndSettle();
    expect(find.text('単語リストと、このリストの練習記録をすべて削除します。'), findsOneWidget);
  });

  testWidgets('削除に失敗したら文言を出してリストは残る', (tester) async {
    await pumpLists(
      tester,
      lists: _lists,
      failNextWriteWith: const TypleError('localWriteFailed'),
    );
    await _openMenu(tester, 'a');
    await tester.tap(find.text('削除'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('削除する'));
    await tester.pumpAndSettle();
    expect(savedLists.length, 3);
    expect(find.text('Alpha'), findsOneWidget);
    expect(find.textContaining('保存'), findsWidgets);
    expect(find.text('「Alpha」を削除しました。'), findsNothing);
  });

  testWidgets('公式パックのリストは編集も削除もできない', (tester) async {
    final official = makeList('o', 'Official', [
      'a',
    ], origin: const ListOrigin(listId: 'cat'));
    await pumpLists(tester, lists: [official, _lists.first]);
    expect(find.text('公式'), findsOneWidget);
    expect(find.byKey(const Key('edit-o')), findsNothing);
    expect(find.byKey(const Key('edit-a')), findsOneWidget);
    await _openMenu(tester, 'o');
    expect(find.text('複製'), findsOneWidget);
    expect(find.text('削除'), findsNothing);
  });

  testWidgets('新しいリストを作成と編集で編集の画面に移る', (tester) async {
    await pumpLists(tester, lists: _lists);
    await tester.tap(find.byKey(const Key('lists-create')));
    await tester.pumpAndSettle();
    expect(location, '/lists/new');
    router.go('/lists');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('edit-a')));
    await tester.pumpAndSettle();
    expect(location, '/lists/a/edit');
  });

  testWidgets('リストがないとき空の表示が出る', (tester) async {
    await pumpLists(tester, lists: const []);
    expect(find.text('単語リストはまだありません'), findsOneWidget);
  });

  testWidgets('幅 375 でもはみ出さない', (tester) async {
    await pumpLists(tester, lists: _lists, width: 375);
    expect(tester.takeException(), isNull);
    expect(find.text('Alpha'), findsOneWidget);
  });

  // 上限（maxLists）が数えるのは自作のリストだけ（core の ownListCount と Swift の画面と同じ）。
  testWidgets('フォローしているリストは上限に数えない：作成とコピーができ、件数は自作の数', (tester) async {
    var library = Library.empty;
    var n = 0;
    for (final entry in officialPacks()) {
      if (library.lists.length >= maxLists) {
        break;
      }
      library = followPack(
        library,
        catalogId: entry.catalogId,
        newId: () => 'f${n++}',
      );
    }
    expect(library.lists.length, greaterThanOrEqualTo(maxLists));
    expect(ownListCount(library), 0);
    library = saveViewList(library, _lists.first, editing: false);
    await pumpLists(tester, library: library, height: 4000);
    expect(savedLists.length, greaterThan(maxLists));
    expect(find.text('1 / $maxLists'), findsOneWidget);
    final create = tester.widget<TypleButton>(
      find.byKey(const Key('lists-create')),
    );
    expect(create.onPressed, isNotNull);
    await tester.ensureVisible(find.byKey(const Key('menu-a')));
    await _openMenu(tester, 'a');
    final copy = tester.widget<PopupMenuItem<String>>(
      find.ancestor(
        of: find.text('複製'),
        matching: find.byType(PopupMenuItem<String>),
      ),
    );
    expect(copy.enabled, isTrue);
  });
}
