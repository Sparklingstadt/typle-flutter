import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/widgets/editor_save_bar.dart';
import 'package:typle/design/widgets/toast.dart';
import 'package:typle/lists/packs_page.dart';
import 'package:typle/storage/workspace_repository.dart';
import 'package:typle_core/typle_core.dart';

import 'harness.dart';

/// 保存を [gate] が開くまで待たせる。
class _SlowSave implements WorkspaceRepository {
  _SlowSave(this.inner);

  final WorkspaceRepository inner;
  Completer<void>? gate;

  @override
  int? get revision => inner.revision;

  @override
  Future<WorkspaceDocument> load() => inner.load();

  @override
  Future<WorkspaceDocument> change(
    WorkspaceDocument Function(WorkspaceDocument current) transform,
  ) async {
    await gate?.future;
    return inner.change(transform);
  }
}

List<WordList> get _longList => [
  makeList('a', 'Alpha', [for (var i = 0; i < 60; i++) 'w$i']),
];

Finder get _bar => find.byType(EditorSaveBar);

bool _focused(WidgetTester tester, String key) =>
    tester.widget<TextField>(find.byKey(Key(key))).focusNode!.hasFocus;

/// 欄が画面の中（帯より上）に見えている。
void _expectOnScreen(WidgetTester tester, String key) {
  final field = tester.getRect(find.byKey(Key(key)));
  expect(field.top, greaterThanOrEqualTo(0));
  expect(field.bottom, lessThanOrEqualTo(tester.getRect(_bar).top));
}

Future<void> _scrollToTop(WidgetTester tester) async {
  tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const Key('page-list-editor')),
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .position
      .jumpTo(0);
  await tester.pumpAndSettle();
}

Future<void> _tapSave(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('save')));
  await tester.pumpAndSettle();
}

void main() {
  group('リストの編集の帯の「最初のエラーへ移動」（Web 版の WordListSaveBar）', () {
    testWidgets('件数と移動のリンクを帯に出し、押すと最初の悪い行の欄へ移ってフォーカスする', (tester) async {
      await pumpLists(
        tester,
        lists: _longList,
        path: '/edit/list/a',
        width: 375,
        height: 812,
      );
      await tester.ensureVisible(find.byKey(const Key('display-50')));
      await tester.enterText(find.byKey(const Key('display-50')), '');
      await tester.pumpAndSettle();
      await _scrollToTop(tester);
      await _tapSave(tester);
      expect(
        find.descendant(of: _bar, matching: find.text('1件のエラーがあります')),
        findsOneWidget,
      );
      final link = find.descendant(
        of: _bar,
        matching: find.byKey(const Key('first-error')),
      );
      expect(link, findsOneWidget);
      expect(find.text('最初のエラーへ移動'), findsOneWidget);

      // 上へ戻って名前の欄へ移り、リンクで悪い行へ移る。
      await _scrollToTop(tester);
      await tester.tap(find.byKey(const Key('name-field')));
      await tester.pumpAndSettle();
      expect(_focused(tester, 'display-50'), isFalse);
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(_focused(tester, 'display-50'), isTrue);
      _expectOnScreen(tester, 'display-50');
      expect(tester.takeException(), isNull);
    });

    testWidgets('保存したときも最初のエラーの欄へ移る（Web 版の submit と同じ）', (tester) async {
      await pumpLists(
        tester,
        lists: _longList,
        path: '/edit/list/a',
        width: 375,
        height: 812,
      );
      await tester.ensureVisible(find.byKey(const Key('display-40')));
      await tester.enterText(find.byKey(const Key('display-40')), '');
      await tester.pumpAndSettle();
      await _scrollToTop(tester);
      await _tapSave(tester);
      expect(_focused(tester, 'display-40'), isTrue);
      _expectOnScreen(tester, 'display-40');
    });

    testWidgets('名前が空なら名前の欄が最初', (tester) async {
      await pumpLists(
        tester,
        lists: _longList,
        path: '/edit/list/a',
        width: 375,
        height: 812,
      );
      await tester.enterText(find.byKey(const Key('name-field')), '');
      await tester.ensureVisible(find.byKey(const Key('display-55')));
      await tester.enterText(find.byKey(const Key('display-55')), '');
      await tester.pumpAndSettle();
      await _tapSave(tester);
      expect(find.text('2件のエラーがあります'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('display-55')));
      await tester.tap(find.byKey(const Key('display-55')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('first-error')));
      await tester.pumpAndSettle();
      expect(_focused(tester, 'name-field'), isTrue);
      _expectOnScreen(tester, 'name-field');
    });

    testWidgets('2 つのうち 1 つを直すと件数が 1 になり、リンクは残った行へ移る（Web 版と同じく直すたびに数え直す）', (
      tester,
    ) async {
      await pumpLists(
        tester,
        lists: _longList,
        path: '/edit/list/a',
        width: 375,
        height: 812,
      );
      for (final key in ['display-10', 'display-50']) {
        await tester.ensureVisible(find.byKey(Key(key)));
        await tester.enterText(find.byKey(Key(key)), '');
        await tester.pumpAndSettle();
      }
      await _tapSave(tester);
      expect(find.text('2件のエラーがあります'), findsOneWidget);
      expect(_focused(tester, 'display-10'), isTrue);
      // 最初のエラーを直す。
      await tester.enterText(find.byKey(const Key('display-10')), 'fixed');
      await tester.pumpAndSettle();
      expect(find.text('1件のエラーがあります'), findsOneWidget);
      await _scrollToTop(tester);
      await tester.tap(find.byKey(const Key('name-field')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('first-error')));
      await tester.pumpAndSettle();
      expect(_focused(tester, 'display-50'), isTrue);
      _expectOnScreen(tester, 'display-50');
    });

    testWidgets('全部直すと帯からエラーが消える', (tester) async {
      await pumpLists(
        tester,
        lists: _longList,
        path: '/edit/list/a',
        width: 375,
        height: 812,
      );
      await tester.enterText(find.byKey(const Key('name-field')), '');
      await tester.ensureVisible(find.byKey(const Key('display-30')));
      await tester.enterText(find.byKey(const Key('display-30')), '');
      await tester.pumpAndSettle();
      await _tapSave(tester);
      expect(find.text('2件のエラーがあります'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('display-30')));
      await tester.enterText(find.byKey(const Key('display-30')), 'back');
      await tester.pumpAndSettle();
      await _scrollToTop(tester);
      await tester.enterText(find.byKey(const Key('name-field')), 'Alpha 2');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('first-error')), findsNothing);
      expect(find.textContaining('件のエラーがあります'), findsNothing);
      expect(
        find.descendant(of: _bar, matching: find.text('未保存の変更があります')),
        findsOneWidget,
      );
    });

    testWidgets('英語でも出す', (tester) async {
      await pumpLists(
        tester,
        lists: _longList,
        path: '/edit/list/a',
        prefs: const {'typle-r:language': 'en'},
      );
      await tester.enterText(find.byKey(const Key('name-field')), '');
      await tester.pumpAndSettle();
      await _tapSave(tester);
      expect(find.text('Go to first error'), findsOneWidget);
    });
  });

  testWidgets('リストの保存中は保存のボタンが「保存中…」（Web 版と同じ）', (tester) async {
    late _SlowSave slow;
    await pumpLists(
      tester,
      lists: _longList,
      path: '/edit/list/a',
      wrapRepository: (repo) => slow = _SlowSave(repo),
    );
    await tester.enterText(find.byKey(const Key('name-field')), 'Beta');
    await tester.pumpAndSettle();
    slow.gate = Completer<void>();
    await tester.tap(find.byKey(const Key('save')));
    await tester.pump();
    expect(
      find.descendant(
        of: find.byKey(const Key('save')),
        matching: find.text('保存中…'),
      ),
      findsOneWidget,
    );
    slow.gate!.complete();
    await tester.pumpAndSettle();
    await tester.pump(packHighlightDuration);
    await tester.pump(ToastNotifier.duration);
    await tester.pumpAndSettle();
  });

  testWidgets('広い幅のリストの保存のボタンに Ctrl+Enter の案内を出し、狭い幅では出さない（Web 版と同じ）', (
    tester,
  ) async {
    await pumpLists(tester, lists: _longList, path: '/edit/list/a');
    expect(
      find.descendant(
        of: find.byKey(const Key('save')),
        matching: find.byKey(const Key('save-shortcut')),
      ),
      findsOneWidget,
    );
    expect(find.text('Ctrl+Enter'), findsOneWidget);
    await pumpLists(
      tester,
      lists: _longList,
      path: '/edit/list/a',
      width: 375,
      height: 812,
    );
    expect(find.byKey(const Key('save-shortcut')), findsNothing);
  });
}
