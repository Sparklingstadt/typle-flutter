import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/platform/file_share.dart';
import 'package:typle_core/typle_core.dart';

import 'harness.dart';

class _FakeSharer implements FileSharer {
  final calls = <({String fileName, String text, Rect origin})>[];
  Object? error;

  /// 渡せば、共有シートが閉じるまで（complete するまで）待つ。
  Completer<void>? sheet;

  @override
  Future<void> shareText({
    required String fileName,
    required String text,
    required Rect origin,
  }) async {
    calls.add((fileName: fileName, text: text, origin: origin));
    await sheet?.future;
    final e = error;
    if (e != null) {
      throw e;
    }
  }
}

/// 単語パックの画面でリストのパックを開き（`?list=`）、リストのメニューから「CSVエクスポート」を押す。
Future<void> _export(WidgetTester tester, String id) async {
  router.go('/edit?list=$id');
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('menu-$id')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('CSVエクスポート'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('メニューの「CSVエクスポート」で、リストの単語を CSV にして共有に渡す', (tester) async {
    final sharer = _FakeSharer();
    final list = makeList('a', 'Alpha', ['one', 'two']);
    await pumpLists(
      tester,
      lists: [list],
      overrides: [fileSharerProvider.overrideWithValue(sharer)],
    );
    router.go('/edit?list=a');
    await tester.pumpAndSettle();
    final button = tester.getRect(find.byKey(const Key('menu-a')));

    await _export(tester, 'a');

    expect(sharer.calls, hasLength(1));
    final call = sharer.calls.single;
    expect(call.fileName, wordFilename('Alpha', format: WordFileFormat.csv));
    expect(call.text, encodeWordCsv(list.words));
    expect(call.origin, button);
    expect(call.origin.isEmpty, isFalse);
  });

  testWidgets('名前に / や : を含むリストでも、安全なファイル名になる', (tester) async {
    final sharer = _FakeSharer();
    await pumpLists(
      tester,
      lists: [
        makeList('a', 'a/b:c', ['one']),
      ],
      overrides: [fileSharerProvider.overrideWithValue(sharer)],
    );

    await _export(tester, 'a');

    final name = sharer.calls.single.fileName;
    expect(name, 'a_b_c.csv');
    expect(name, isNot(contains('/')));
    expect(name, isNot(contains(':')));
  });

  testWidgets('共有に失敗したら、エラーの文言を出す', (tester) async {
    final sharer = _FakeSharer()..error = const TypleError('saveFailed');
    await pumpLists(
      tester,
      lists: [
        makeList('a', 'Alpha', ['one']),
      ],
      overrides: [fileSharerProvider.overrideWithValue(sharer)],
    );

    await _export(tester, 'a');

    expect(find.text('保存に失敗しました。もう一度お試しください。'), findsOneWidget);
  });

  testWidgets('TypleError でない例外も、保存の失敗として出す', (tester) async {
    final sharer = _FakeSharer()..error = Exception('boom');
    await pumpLists(
      tester,
      lists: [
        makeList('a', 'Alpha', ['one']),
      ],
      overrides: [fileSharerProvider.overrideWithValue(sharer)],
    );

    await _export(tester, 'a');

    expect(find.text('保存に失敗しました。もう一度お試しください。'), findsOneWidget);
  });

  testWidgets('共有に成功しても、エラーは出ない', (tester) async {
    final sharer = _FakeSharer();
    await pumpLists(
      tester,
      lists: [
        makeList('a', 'Alpha', ['one']),
      ],
      overrides: [fileSharerProvider.overrideWithValue(sharer)],
    );

    await _export(tester, 'a');

    expect(find.text('保存に失敗しました。もう一度お試しください。'), findsNothing);
  });

  testWidgets('Error（Exception でないもの）も、保存の失敗として出す', (tester) async {
    final sharer = _FakeSharer()..error = StateError('boom');
    await pumpLists(
      tester,
      lists: [
        makeList('a', 'Alpha', ['one']),
      ],
      overrides: [fileSharerProvider.overrideWithValue(sharer)],
    );

    await _export(tester, 'a');

    expect(tester.takeException(), isNull);
    expect(find.text('保存に失敗しました。もう一度お試しください。'), findsOneWidget);
  });

  testWidgets('共有シートが出るまでにもう一度押しても、共有は 1 回', (tester) async {
    final sharer = _FakeSharer()..sheet = Completer<void>();
    await pumpLists(
      tester,
      lists: [
        makeList('a', 'Alpha', ['one']),
      ],
      overrides: [fileSharerProvider.overrideWithValue(sharer)],
    );

    await _export(tester, 'a');
    await _export(tester, 'a');
    expect(sharer.calls, hasLength(1));

    sharer.sheet!.complete();
    await tester.pumpAndSettle();
    await _export(tester, 'a');
    expect(sharer.calls, hasLength(2));
  });
}
