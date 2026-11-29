import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/platform/file_share.dart';
import 'package:typle_core/typle_core.dart';

import 'harness.dart';

class _FakeSharer implements FileSharer {
  final calls = <({String fileName, String text, Rect origin})>[];
  Object? error;

  @override
  Future<void> shareText({
    required String fileName,
    required String text,
    required Rect origin,
  }) async {
    calls.add((fileName: fileName, text: text, origin: origin));
    final e = error;
    if (e != null) {
      throw e;
    }
  }
}

Future<void> _export(WidgetTester tester, String id) async {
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
}
