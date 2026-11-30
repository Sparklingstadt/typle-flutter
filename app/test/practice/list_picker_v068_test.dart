import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/practice/practice_controller.dart';
import 'package:typle_core/typle_core.dart';

import '../lists/harness.dart';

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
  List<String> words, {
  List<String>? levels,
  List<StoredRecord> records = const [],
}) => WordList(
  id: id,
  name: name,
  words: [for (final w in words) Word(display: w, input: w)],
  records: records,
  createdAt: '2026-01-01T00:00:00.000Z',
  packId: pack,
  levels: levels,
);

/// 語学のパック（レベルのある 2 リスト）と、プログラミングのパック（1 リスト。普通と思い出して打つの記録がある）。
Library get _own => Library(
  packs: [
    _pack('p1', 'English', category: '語学'),
    _pack('p2', 'Kotlin', category: 'プログラミング'),
  ],
  lists: [
    _list('e1', 'p1', 'Basics', ['hello', 'bye'], levels: ['初級']),
    _list('e2', 'p1', 'More', ['thanks'], levels: ['中級']),
    _list(
      'k1',
      'p2',
      'Keywords',
      ['fun', 'val'],
      records: const [
        StoredRecord(
          id: 'n1',
          time: 1.5,
          date: '2026-01-02T00:00:00.000Z',
          mistakes: 0,
          accuracy: 100,
          wordCount: 2,
        ),
        StoredRecord(
          id: 'r1',
          time: 3,
          date: '2026-01-03T00:00:00.000Z',
          mistakes: 0,
          accuracy: 100,
          wordCount: 2,
          mode: 'recall',
        ),
      ],
    ),
  ],
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openPicker(WidgetTester tester) =>
    _tap(tester, find.byKey(const Key('open-picker')));

/// 他の画面（ホーム・記録・ベスト記録・単語一覧）と同じく、練習を頼んでから練習の画面へ行く。
Future<void> _practice(WidgetTester tester, String id) async {
  container.read(practiceRequestProvider.notifier).request(id);
  router.go('/practice');
  await tester.pumpAndSettle();
}

String? get _listId => container.read(practiceProvider).listId;

void main() {
  group('練習のリスト選び（パックとレベル）', () {
    testWidgets('複数リストのパックは 1 つの選択肢で、選んだリストを含めば開いてレベルで選べる', (tester) async {
      // 何も頼まなければ、先頭のリスト（e1）で始まる。
      await pumpLists(tester, library: _own, path: '/practice');
      await _openPicker(tester);
      final option = find.byKey(const Key('pack-option-p1'));
      expect(option, findsOneWidget);
      expect(
        find.descendant(of: option, matching: find.text('English')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: option, matching: find.text('初級 · 2語 · 記録なし')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('option-e1')), findsNothing);
      expect(find.byKey(const Key('level-e1')), findsOneWidget);
      expect(find.byKey(const Key('option-k1')), findsOneWidget);

      await _tap(tester, find.byKey(const Key('level-e2')));
      expect(find.byKey(const Key('pack-option-p1')), findsNothing);
      expect(_listId, 'e2');
    });

    testWidgets('ほかの画面から頼んだリストで始まり、閉じたパックは開いてからレベルを選ぶ', (tester) async {
      await pumpLists(tester, library: _own, path: '/home');
      await _practice(tester, 'k1');
      expect(_listId, 'k1');
      await _openPicker(tester);
      expect(find.byKey(const Key('level-e1')), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('pack-option-p1')),
          matching: find.text('2リスト · 難易度を選ぶ'),
        ),
        findsOneWidget,
      );

      await _tap(tester, find.byKey(const Key('pack-option-p1')));
      expect(find.byKey(const Key('level-e1')), findsOneWidget);
      expect(find.text('難易度を選んでください。'), findsOneWidget);
      await _tap(tester, find.byKey(const Key('level-e1')));
      expect(_listId, 'e1');
    });

    testWidgets('カテゴリで絞れる', (tester) async {
      await pumpLists(tester, library: _own, path: '/practice');
      await _openPicker(tester);
      await _tap(tester, find.byKey(const Key('picker-category')));
      await tester.tap(find.byKey(const Key('category-プログラミング')).last);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pack-option-p1')), findsNothing);
      expect(find.byKey(const Key('option-k1')), findsOneWidget);
    });

    testWidgets('単語で探すと、見つけたリストのパックを開いて印を付ける', (tester) async {
      await pumpLists(tester, library: _own, path: '/home');
      await _practice(tester, 'k1');
      await _openPicker(tester);
      await tester.enterText(find.byKey(const Key('picker-filter')), 'thanks');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('option-k1')), findsNothing);
      expect(find.byKey(const Key('level-e2')), findsOneWidget);
      expect(
        tester
            .getSemantics(find.byKey(const Key('level-e2')))
            .getSemanticsData()
            .value,
        contains('検索に一致'),
      );
    });

    testWidgets('検索欄の案内は Web 版と同じ「リスト名・カテゴリ・タグで絞り込む」', (tester) async {
      await pumpLists(tester, library: _own, path: '/practice');
      await _openPicker(tester);
      final field = tester.widget<TextField>(
        find.byKey(const Key('picker-filter')),
      );
      expect(field.decoration?.hintText, 'リスト名・カテゴリ・タグで絞り込む');
    });

    testWidgets('英語の案内も Web 版の practice.picker.filter と同じ', (tester) async {
      await pumpLists(
        tester,
        library: _own,
        path: '/practice',
        prefs: const {'typle-r:language': 'en'},
      );
      await _openPicker(tester);
      final field = tester.widget<TextField>(
        find.byKey(const Key('picker-filter')),
      );
      expect(
        field.decoration?.hintText,
        'Filter by list name, category or tag',
      );
    });

    testWidgets('検索はリスト名・カテゴリ・タグ・グループに当たる（Web 版の matchesQuery）', (
      tester,
    ) async {
      final library = Library(
        packs: _own.packs,
        lists: [
          for (final list in _own.lists)
            list.id == 'k1'
                ? list.copyWith(tags: ['jvm'], group: 'Backend')
                : list,
        ],
      );
      await pumpLists(tester, library: library, path: '/practice');
      await _openPicker(tester);
      Future<void> search(String query) async {
        await tester.enterText(find.byKey(const Key('picker-filter')), query);
        await tester.pumpAndSettle();
      }

      await search('keyword');
      expect(find.byKey(const Key('option-k1')), findsOneWidget);
      expect(find.byKey(const Key('pack-option-p1')), findsNothing);
      await search('語学');
      expect(find.byKey(const Key('option-k1')), findsNothing);
      expect(find.byKey(const Key('pack-option-p1')), findsOneWidget);
      await search('JVM');
      expect(find.byKey(const Key('option-k1')), findsOneWidget);
      expect(find.byKey(const Key('pack-option-p1')), findsNothing);
      await search('backend');
      expect(find.byKey(const Key('option-k1')), findsOneWidget);
      expect(find.byKey(const Key('pack-option-p1')), findsNothing);
    });

    testWidgets('Handwriting を選んでいれば、複数リストのパックのレベルの行も Handwriting のベストを出す', (
      tester,
    ) async {
      final own = _own;
      final library = Library(
        packs: own.packs,
        lists: [
          own.lists[0].copyWith(
            writing: const WritingMark(language: WritingLanguage.en),
            records: const [
              StoredRecord(
                id: 'n1',
                time: 1,
                date: '2026-01-02T00:00:00.000Z',
                mistakes: 0,
                accuracy: 100,
                wordCount: 2,
              ),
              StoredRecord(
                id: 'w1',
                time: 4,
                date: '2026-01-03T00:00:00.000Z',
                mistakes: 0,
                accuracy: 100,
                wordCount: 2,
                mode: 'writing',
              ),
            ],
          ),
          ...own.lists.skip(1),
        ],
      );
      await pumpLists(
        tester,
        library: library,
        path: '/home',
        prefs: const {'typle-r:language': 'ja', 'writingMode': 'writing'},
      );
      await _practice(tester, 'e2');
      await _openPicker(tester);
      final level = find.byKey(const Key('level-e1'));
      expect(level, findsOneWidget);
      expect(
        find.descendant(of: level, matching: find.textContaining('4.00')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: level, matching: find.textContaining('1.00')),
        findsNothing,
      );
    });

    testWidgets('一致しなければ案内を出す', (tester) async {
      await pumpLists(tester, library: _own, path: '/practice');
      await _openPicker(tester);
      await tester.enterText(find.byKey(const Key('picker-filter')), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('一致するリストがありません。'), findsOneWidget);
    });

    testWidgets('思い出して打つを選んでいれば、思い出して打つのベストを出す', (tester) async {
      await pumpLists(
        tester,
        library: _own,
        path: '/practice',
        prefs: const {
          'typle-r:language': 'ja',
          'typle-r:practice-mode': 'recall',
        },
      );
      await _openPicker(tester);
      expect(
        find.descendant(
          of: find.byKey(const Key('option-k1')),
          matching: find.text('2語 · ベスト 3.00 秒'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('思い出して打つでなければ、普通の練習のベストを出す', (tester) async {
      await pumpLists(tester, library: _own, path: '/practice');
      await _openPicker(tester);
      expect(
        find.descendant(
          of: find.byKey(const Key('option-k1')),
          matching: find.text('2語 · ベスト 1.50 秒'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('キーボードが出ても、検索欄と候補はその上に出る（375×812）', (tester) async {
      await pumpLists(
        tester,
        library: _own,
        path: '/practice',
        width: 375,
        height: 812,
      );
      await _openPicker(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      const keyboardTop = 812.0 - 300;
      final filter = find.byKey(const Key('picker-filter'));
      await tester.enterText(filter, 'Kot');
      await tester.pumpAndSettle();
      expect(tester.getRect(filter).bottom, lessThanOrEqualTo(keyboardTop));
      expect(
        tester.getRect(find.byKey(const Key('option-k1'))).top,
        lessThan(keyboardTop),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('375×812 でもはみ出さない', (tester) async {
      await pumpLists(
        tester,
        library: _own,
        path: '/practice',
        width: 375,
        height: 812,
      );
      await _openPicker(tester);
      expect(find.byKey(const Key('pack-option-p1')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('練習の横の欄と、リストがないとき', () {
    testWidgets('横の欄の「パックを作成」はパックの作成へ行く', (tester) async {
      await pumpLists(tester, library: _own, path: '/practice');
      await _tap(tester, find.byKey(const Key('aside-create')));
      expect(location, '/packs/create');
    });

    testWidgets('リストがなければ、公式パックとパックの作成へのボタンを出す', (tester) async {
      await pumpLists(tester, path: '/practice');
      expect(
        find.text('まだパックがありません。公式パックをフォローするか、新しいパックを作りましょう'),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(const Key('empty-catalog')));
      expect(location, '/packs/catalog');
      router.go('/practice');
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('empty-create')));
      expect(location, '/packs/create');
    });
  });
}
