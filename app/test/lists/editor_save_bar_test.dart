import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/widgets/editor_save_bar.dart';
import 'package:typle/design/widgets/toast.dart';
import 'package:typle/lists/packs_page.dart';
import 'package:typle/state/providers.dart';
import 'package:typle_core/typle_core.dart';

import 'harness.dart';

/// 60 語のリスト（フォームが画面より長くなる）。
List<WordList> get _longList => [
  makeList('a', 'Alpha', [for (var i = 0; i < 60; i++) 'w$i']),
];

/// 30 のパック（作成の画面でリストの選択が画面より長くなる）。
Library get _manyPacks => Library(
  packs: [
    for (var i = 0; i < 30; i++)
      WordPack(
        id: 'p$i',
        name: 'Pack $i',
        createdAt: '2026-01-01T00:00:00.000Z',
      ),
  ],
  lists: [
    for (var i = 0; i < 30; i++)
      makeList('l$i', 'List $i', ['a', 'b']).copyWith(packId: 'p$i'),
  ],
);

Finder get _save => find.byKey(const Key('save'));
Finder get _bar => find.byType(EditorSaveBar);

/// 帯と保存のボタンが、画面（キーボードの上）に収まっている。
void _expectVisible(WidgetTester tester, {required double bottom}) {
  final bar = tester.getRect(_bar);
  final save = tester.getRect(_save);
  expect(bar.top, greaterThan(0));
  expect(bar.bottom, lessThanOrEqualTo(bottom));
  expect(save.top, greaterThanOrEqualTo(bar.top));
  expect(save.bottom, lessThanOrEqualTo(bottom));
}

/// トーストと強調の時計を進めて、テストの終わりに Timer を残さない。
Future<void> _finish(WidgetTester tester) async {
  await tester.pump(packHighlightDuration);
  await tester.pump(ToastNotifier.duration);
  await tester.pumpAndSettle();
}

Future<void> _scrollDown(WidgetTester tester, Key page) async {
  await tester.drag(
    find
        .descendant(of: find.byKey(page), matching: find.byType(Scrollable))
        .first,
    const Offset(0, -3000),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('リストの編集の保存の帯', () {
    testWidgets('長いフォームでも、スクロールしても画面の下に出たまま（375×812、はみ出さない）', (tester) async {
      await pumpLists(
        tester,
        lists: _longList,
        path: '/edit/list/a',
        width: 375,
        height: 812,
      );
      _expectVisible(tester, bottom: 812);
      final before = tester.getRect(_bar);
      await _scrollDown(tester, const Key('page-list-editor'));
      _expectVisible(tester, bottom: 812);
      expect(tester.getRect(_bar), before);
      expect(tester.takeException(), isNull);
    });

    testWidgets('広い幅でも、長いフォームの下に浮いた帯で出る', (tester) async {
      await pumpLists(
        tester,
        lists: _longList,
        path: '/edit/list/a',
        width: 1400,
        height: 900,
      );
      _expectVisible(tester, bottom: 900);
      // 浮いた帯：保存のボタンは画面の下から 16 より上にある。
      expect(tester.getRect(_save).bottom, lessThanOrEqualTo(900 - 16));
      await _scrollDown(tester, const Key('page-list-editor'));
      _expectVisible(tester, bottom: 900);
      expect(tester.takeException(), isNull);
    });

    testWidgets('キーボードが出ても帯はその上に出て、保存できる', (tester) async {
      await pumpLists(
        tester,
        lists: _longList,
        path: '/edit/list/a',
        width: 375,
        height: 812,
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.enterText(find.byKey(const Key('name-field')), 'Beta');
      await tester.pumpAndSettle();
      _expectVisible(tester, bottom: 812 - 300);
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(savedLists.single.name, 'Beta');
      expect(tester.takeException(), isNull);
      await _finish(tester);
    });

    testWidgets('下の安全域（ホームインジケーター）の上に出す', (tester) async {
      tester.view.padding = const FakeViewPadding(bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await pumpLists(
        tester,
        lists: _longList,
        path: '/edit/list/a',
        width: 375,
        height: 812,
      );
      _expectVisible(tester, bottom: 812 - 34);
      expect(tester.takeException(), isNull);
    });

    testWidgets('横向きのスマートフォン（812×375）でもはみ出さず、キーボードが出ても帯が見える', (
      tester,
    ) async {
      await pumpLists(
        tester,
        lists: _longList,
        path: '/edit/list/a',
        width: 812,
        height: 375,
      );
      _expectVisible(tester, bottom: 375);
      tester.view.viewInsets = const FakeViewPadding(bottom: 160);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      _expectVisible(tester, bottom: 375 - 160);
      expect(tester.takeException(), isNull);
    });

    testWidgets('件数の変わる注意（recount）も帯の中に出す', (tester) async {
      final list = makeList(
        'a',
        'Alpha',
        [for (var i = 0; i < 60; i++) 'w$i'],
        records: const [
          StoredRecord(
            time: 3,
            date: '2026-02-01T00:00:00.000Z',
            wordCount: 60,
          ),
        ],
      );
      await pumpLists(
        tester,
        lists: [list],
        path: '/edit/list/a',
        width: 375,
        height: 812,
      );
      await tester.ensureVisible(find.byKey(const Key('add-word')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add-word')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: _bar,
          matching: find.byKey(const Key('editor-recount')),
        ),
        findsOneWidget,
      );
      _expectVisible(tester, bottom: 812);
      expect(tester.takeException(), isNull);
    });
  });

  group('パックの編集の保存の帯', () {
    testWidgets('長いフォームでも、スクロールしても画面の下に出たまま（375×812、はみ出さない）', (tester) async {
      await pumpLists(
        tester,
        library: _manyPacks,
        path: '/packs/create',
        width: 375,
        height: 812,
      );
      _expectVisible(tester, bottom: 812);
      final before = tester.getRect(_bar);
      await _scrollDown(tester, const Key('page-pack-editor'));
      _expectVisible(tester, bottom: 812);
      expect(tester.getRect(_bar), before);
      expect(tester.takeException(), isNull);
    });

    testWidgets('キーボードが出ても帯はその上に出て、保存できる', (tester) async {
      await pumpLists(
        tester,
        library: _manyPacks,
        path: '/packs/create',
        width: 375,
        height: 812,
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.enterText(find.byKey(const Key('pack-name')), 'New');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('choose-l0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('choose-l0')));
      await tester.pumpAndSettle();
      _expectVisible(tester, bottom: 812 - 300);
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(
        container.read(workspaceProvider).value!.packs.map((p) => p.name),
        contains('New'),
      );
      expect(tester.takeException(), isNull);
      await _finish(tester);
    });
  });
}
