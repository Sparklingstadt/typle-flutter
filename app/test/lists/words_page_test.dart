import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/practice/practice_controller.dart';
import 'package:typle_core/typle_core.dart';
import 'package:typle/design/widgets/dashed_box.dart';

import 'harness.dart';

WordPack _pack(String id, String name, {String? category}) => WordPack(
  id: id,
  name: name,
  category: category,
  createdAt: '2026-01-01T00:00:00.000Z',
);

WordList _list(
  String id,
  String pack,
  String name,
  List<Word> words, {
  List<String>? levels,
}) => WordList(
  id: id,
  name: name,
  words: words,
  createdAt: '2026-01-01T00:00:00.000Z',
  packId: pack,
  levels: levels,
);

/// 語学のパック（レベルのある 2 リスト）と、プログラミングのパック（1 リスト）。
Library get _own => Library(
  packs: [
    _pack('p1', 'English', category: '語学'),
    _pack('p2', 'Kotlin', category: 'プログラミング'),
  ],
  lists: [
    _list(
      'e1',
      'p1',
      'Basics',
      const [
        Word(display: 'こんにちは', input: 'konnichiwa', annotation: 'あいさつ'),
        Word(display: 'hello', input: 'hello'),
      ],
      levels: ['初級'],
    ),
    _list(
      'e2',
      'p1',
      'More',
      const [Word(display: 'thanks', input: 'thanks')],
      levels: ['中級'],
    ),
    _list('k1', 'p2', 'Keywords', const [
      Word(display: 'fun', input: 'fun'),
      Word(display: 'val', input: 'val'),
    ]),
  ],
);

/// [_own] に公式パックを 1 つフォローして足す（パックの id は f1）。
Library get _withFollowed {
  final entry = officialPacks().first;
  return followPack(
    _own,
    catalogId: entry.catalogId,
    ids: followIds(entry, packId: 'f1'),
  );
}

String get _followedListId => 'f1:${officialPacks().first.lists.first.id}';

Finder _rich(String text) => find.text(text, findRichText: true);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _resize(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 1600);
  await tester.pumpAndSettle();
}

Future<void> _chooseCategory(
  WidgetTester tester,
  String menuKey,
  String itemKey,
) async {
  await _tap(tester, find.byKey(Key(menuKey)));
  await tester.tap(find.byKey(Key(itemKey)).last);
  await tester.pumpAndSettle();
}

void main() {
  group('単語一覧（/words）', () {
    testWidgets('1 つのリストの単語を表で見る：番号・打つ文字、違えば表示、補足', (tester) async {
      await pumpLists(tester, library: _own, path: '/words?list=e1');
      expect(find.byKey(const Key('page-words')), findsOneWidget);
      expect(find.text('単語一覧'), findsWidgets);
      final table = find.byKey(const Key('words-table'));
      expect(table, findsOneWidget);
      Finder inTable(String text) =>
          find.descendant(of: table, matching: find.text(text));
      expect(inTable('#'), findsOneWidget);
      expect(inTable('入力する文字'), findsOneWidget);
      expect(inTable('1'), findsOneWidget);
      expect(inTable('2'), findsOneWidget);
      expect(inTable('konnichiwa'), findsOneWidget);
      expect(inTable('こんにちは'), findsOneWidget);
      expect(inTable('あいさつ'), findsOneWidget);
      // 表示が打つ文字と同じなら、下に重ねて出さない。
      expect(inTable('hello'), findsOneWidget);
      // 見出しはパック › レベルで、語数を添える。
      expect(_rich('English › 初級'), findsWidgets);
      expect(find.text('2語'), findsOneWidget);
    });

    testWidgets('幅 900 以上では左にリストの選択を置き、シートのボタンは出さない', (tester) async {
      await pumpLists(tester, library: _own, path: '/words?list=e1');
      expect(find.byKey(const Key('words-aside')), findsOneWidget);
      expect(find.byKey(const Key('words-switch')), findsNothing);
      // 複数リストのパックは 1 つの選択肢で、選んだリストを含むので開いている。
      expect(find.byKey(const Key('pack-option-p1')), findsOneWidget);
      expect(find.byKey(const Key('level-e2')), findsOneWidget);
      expect(find.byKey(const Key('option-k1')), findsOneWidget);

      await _tap(tester, find.byKey(const Key('level-e2')));
      expect(location, '/words?list=e2');
      expect(find.text('thanks'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('900 未満ではリストの選択を下のシートにする（375×812）', (tester) async {
      await pumpLists(
        tester,
        library: _own,
        path: '/words?list=e1',
        width: 375,
        height: 812,
      );
      expect(find.byKey(const Key('words-aside')), findsNothing);
      expect(tester.takeException(), isNull);

      await _tap(tester, find.byKey(const Key('words-switch')));
      expect(find.byKey(const Key('words-picker')), findsOneWidget);
      expect(find.text('選んだリストの単語を一覧で表示します。'), findsOneWidget);

      await _tap(tester, find.byKey(const Key('option-k1')));
      expect(find.byKey(const Key('words-picker')), findsNothing);
      expect(location, '/words?list=k1');
      expect(find.text('val'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('カテゴリは側の欄とシートで共有し、検索はそれぞれで持つ', (tester) async {
      await pumpLists(tester, library: _own, path: '/words?list=e1');
      final asideFilter = find.byKey(const Key('words-filter'));
      await tester.enterText(asideFilter, 'Eng');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('option-k1')), findsNothing);
      await _chooseCategory(tester, 'words-category', 'category-語学');
      expect(find.byKey(const Key('pack-option-p1')), findsOneWidget);

      // 狭くすると、シートは同じカテゴリで開き、検索は空から始まる。
      await _resize(tester, 375);
      await _tap(tester, find.byKey(const Key('words-switch')));
      expect(
        find.descendant(
          of: find.byKey(const Key('picker-category')),
          matching: find.text('語学'),
        ),
        findsOneWidget,
      );
      final pickerFilter = find.byKey(const Key('picker-filter'));
      expect(tester.widget<TextField>(pickerFilter).controller!.text, '');
      expect(find.byKey(const Key('pack-option-p1')), findsOneWidget);
      expect(find.byKey(const Key('option-k1')), findsNothing);

      // シートでカテゴリを外すと、側の欄も外れる。シートの検索は側の欄に移らない。
      await _chooseCategory(tester, 'picker-category', 'category-all');
      expect(find.byKey(const Key('option-k1')), findsOneWidget);
      await tester.enterText(pickerFilter, 'Kot');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pack-option-p1')), findsNothing);
      await _tap(tester, find.byKey(const Key('picker-close')));

      await _resize(tester, 1400);
      expect(tester.widget<TextField>(asideFilter).controller!.text, 'Eng');
      expect(find.byKey(const Key('pack-option-p1')), findsOneWidget);
      expect(find.byKey(const Key('option-k1')), findsNothing);
      await tester.enterText(asideFilter, '');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('option-k1')), findsOneWidget);
    });

    testWidgets('シートを閉じると、シートの検索は空に戻る', (tester) async {
      await pumpLists(
        tester,
        library: _own,
        path: '/words?list=e1',
        width: 375,
        height: 812,
      );
      await _tap(tester, find.byKey(const Key('words-switch')));
      await tester.enterText(find.byKey(const Key('picker-filter')), 'Kot');
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('picker-close')));
      await _tap(tester, find.byKey(const Key('words-switch')));
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('picker-filter')))
            .controller!
            .text,
        '',
      );
      expect(find.byKey(const Key('pack-option-p1')), findsOneWidget);
    });

    testWidgets('キーボードが出ても、シートの検索欄と候補はその上に出る（375×812）', (tester) async {
      await pumpLists(
        tester,
        library: _own,
        path: '/words?list=e1',
        width: 375,
        height: 812,
      );
      await _tap(tester, find.byKey(const Key('words-switch')));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      const keyboardTop = 812.0 - 300;
      final filter = find.byKey(const Key('picker-filter'));
      await tester.enterText(filter, 'zzz');
      await tester.pumpAndSettle();
      expect(tester.getRect(filter).bottom, lessThanOrEqualTo(keyboardTop));
      expect(
        tester.getRect(find.text('一致するリストがありません。')).bottom,
        lessThanOrEqualTo(keyboardTop),
      );
      await tester.enterText(filter, '');
      await tester.pumpAndSettle();
      expect(tester.getRect(filter).bottom, lessThanOrEqualTo(keyboardTop));
      expect(
        tester.getRect(find.byKey(const Key('pack-option-p1'))).top,
        lessThan(keyboardTop),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('キーボードが出ているあいだは、シートの下にホームバーの余白を足さない', (tester) async {
      await pumpLists(
        tester,
        library: _own,
        path: '/words?list=e1',
        width: 375,
        height: 812,
      );
      tester.view.padding = const FakeViewPadding(bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await _tap(tester, find.byKey(const Key('words-switch')));
      SafeArea safeArea() => tester.widget<SafeArea>(
        find.descendant(
          of: find.byKey(const Key('words-picker')),
          matching: find.byType(SafeArea),
        ),
      );
      expect(safeArea().bottom, isTrue);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(safeArea().bottom, isFalse);
      // 検索欄はキーボードのすぐ上の近くまで下りる（34 の余白を足さない）。
      final filter = tester.getRect(find.byKey(const Key('picker-filter')));
      expect(filter.bottom, lessThanOrEqualTo(812.0 - 300));
    });

    testWidgets('リストの指定がなければ先頭のリストを出す', (tester) async {
      await pumpLists(tester, library: _own, path: '/words');
      expect(
        find.descendant(
          of: find.byKey(const Key('words-table')),
          matching: find.text('konnichiwa'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('words-not-found')), findsNothing);
    });

    testWidgets('指定したリストが消えていれば、案内を出して先頭のリストを出す', (tester) async {
      await pumpLists(tester, library: _own, path: '/words?list=gone');
      expect(find.byKey(const Key('words-not-found')), findsOneWidget);
      expect(find.text('開こうとした単語リストは見つかりません。削除された可能性があります。'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('words-table')),
          matching: find.text('konnichiwa'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('「練習」はそのリストを練習に頼んで練習の画面へ行く', (tester) async {
      await pumpLists(tester, library: _own, path: '/words?list=k1');
      await _tap(tester, find.byKey(const Key('words-practice')));
      expect(location, '/practice');
      expect(container.read(practiceProvider).listId, 'k1');
      expect(container.read(practiceRequestProvider), isNull);
    });

    testWidgets('「編集」はリストの編集へ行く', (tester) async {
      await pumpLists(tester, library: _own, path: '/words?list=e2');
      await _tap(tester, find.byKey(const Key('words-edit')));
      expect(location, '/edit/list/e2');
    });

    testWidgets('フォロー中のリストにも「編集」を出し、エディタは公式パックの注意を出す（Web 版と同じ）', (
      tester,
    ) async {
      await pumpLists(
        tester,
        library: _withFollowed,
        path: Uri(
          path: '/words',
          queryParameters: {'list': _followedListId},
        ).toString(),
      );
      expect(find.byKey(const Key('words-practice')), findsOneWidget);
      await _tap(tester, find.byKey(const Key('words-edit')));
      expect(location, '/edit/list/${Uri.encodeComponent(_followedListId)}');
      expect(find.textContaining('公式パック'), findsWidgets);
      expect(find.byKey(const Key('name-field')), findsNothing);
    });

    testWidgets('リストがなければ、パックを作る案内を出す', (tester) async {
      await pumpLists(tester, path: '/words');
      expect(find.text('単語リストはまだありません'), findsOneWidget);
      expect(
        tester.widget(find.byKey(const Key('words-empty'))),
        isA<DashedBox>(),
      );
      expect(find.byKey(const Key('words-table')), findsNothing);
      await _tap(tester, find.byKey(const Key('words-create')));
      expect(location, '/packs/create');
    });

    testWidgets('英語表示でも 375 幅ではみ出さない', (tester) async {
      await pumpLists(
        tester,
        library: _withFollowed,
        path: '/words?list=e1',
        width: 375,
        height: 812,
        prefs: const {'typle-r:language': 'en'},
      );
      expect(find.byKey(const Key('words-switch')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _tap(tester, find.byKey(const Key('words-switch')));
      expect(tester.takeException(), isNull);
    });
  });
}
