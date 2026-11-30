import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/lists/list_draft.dart';
import 'package:typle/platform/file_open.dart';
import 'package:typle_core/typle_core.dart';

import 'harness.dart';

class _FakeOpener implements FileOpener {
  _FakeOpener(this.file);

  final ({String name, Uint8List bytes})? file;
  Object? error;
  int calls = 0;

  @override
  Future<({String name, Uint8List bytes})?> pickWordFile() async {
    calls++;
    final e = error;
    if (e != null) {
      throw e;
    }
    return file;
  }

  @override
  Future<PickedFile?> pickFile({required List<String> extensions}) =>
      throw UnimplementedError();
}

({String name, Uint8List bytes}) _file(String name, String text) =>
    (name: name, bytes: Uint8List.fromList(utf8.encode(text)));

const _csv = 'input,display\ncat,猫\ndog,犬\n';

Future<void> _open(
  WidgetTester tester,
  _FakeOpener opener, {
  String path = '/create',
  List<WordList>? lists,
}) => pumpLists(
  tester,
  lists:
      lists ??
      [
        makeList('a', 'Alpha', ['one', 'two']),
      ],
  path: path,
  overrides: [fileOpenerProvider.overrideWithValue(opener)],
);

Future<void> _import(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('import-words')));
  await tester.pumpAndSettle();
}

List<String> _displays(WidgetTester tester) {
  final out = <String>[];
  for (var i = 0; find.byKey(Key('display-$i')).evaluate().isNotEmpty; i++) {
    out.add(
      tester.widget<TextField>(find.byKey(Key('display-$i'))).controller!.text,
    );
  }
  return out;
}

String _name(WidgetTester tester) => tester
    .widget<TextField>(find.byKey(const Key('name-field')))
    .controller!
    .text;

void main() {
  group('ListDraft.importWords', () {
    final words = [
      const Word(display: '猫', input: 'cat'),
      const Word(display: '犬', input: 'dog'),
    ];
    ListDraft draft(List<String> displays) => ListDraft(
      rows: [
        for (final d in displays)
          (key: Object(), word: Word(display: d, input: '')),
      ],
    );

    test('replacing は行を入れ替える', () {
      final next = draft(['a', 'b']).importWords(words, replacing: true);
      expect(next.rows.map((r) => r.word.display), ['猫', '犬']);
    });

    test('replacing でなければ中身のある行の後ろに足し、空の行は捨てる', () {
      final next = draft(['a', '', 'b', ''])
          .importWords(words, replacing: false);
      expect(next.rows.map((r) => r.word.display), ['a', 'b', '猫', '犬']);
    });

    test('合わせて maxWords を超えるなら importTooManyRows', () {
      final many = draft([for (var i = 0; i < maxWords - 1; i++) 'w$i']);
      expect(
        () => many.importWords(words, replacing: false),
        throwsA(
          isA<TypleError>().having((e) => e.key, 'key', 'importTooManyRows'),
        ),
      );
      expect(many.importWords(words, replacing: true).rows.length, 2);
    });

    test('名前などは残る', () {
      final next = const ListDraft(
        name: 'N',
        rows: [],
      ).importWords(words, replacing: true);
      expect(next.name, 'N');
    });
  });

  group('取り込みの画面', () {
    testWidgets('空の画面で取り込むと行が入れ替わり、名前が空ならファイル名が入る', (tester) async {
      final opener = _FakeOpener(_file('fruit.csv', _csv));
      await _open(tester, opener);
      await _import(tester);
      expect(_displays(tester), ['猫', '犬']);
      expect(_name(tester), 'fruit');
      expect(find.byKey(const Key('import-replace')), findsNothing);
    });

    testWidgets('名前があるときは名前を変えない', (tester) async {
      final opener = _FakeOpener(_file('fruit.csv', _csv));
      await _open(tester, opener);
      await tester.enterText(find.byKey(const Key('name-field')), 'Mine');
      await _import(tester);
      expect(_name(tester), 'Mine');
    });

    testWidgets('取り消したら何も変えない', (tester) async {
      final opener = _FakeOpener(null);
      await _open(tester, opener);
      await _import(tester);
      expect(opener.calls, 1);
      expect(_displays(tester), ['']);
      expect(_name(tester), '');
    });

    testWidgets('名前が空でも、置き換えか足すかを取り消したら名前を変えない', (tester) async {
      final opener = _FakeOpener(_file('fruit.csv', _csv));
      await _open(tester, opener, path: '/edit/list/a');
      await tester.enterText(find.byKey(const Key('name-field')), '');
      await _import(tester);
      await tester.tap(find.byKey(const Key('import-cancel')));
      await tester.pumpAndSettle();
      expect(_name(tester), '');
      expect(_displays(tester), ['one', 'two']);
    });

    testWidgets('名前が空でも、1000 語を超えて取り込めなければ名前を変えない', (tester) async {
      final big = StringBuffer('input,display\n');
      for (var i = 0; i < maxWords - 1; i++) {
        big.writeln('w$i,w$i');
      }
      final opener = _FakeOpener(_file('fruit.csv', big.toString()));
      await _open(tester, opener, path: '/edit/list/a');
      await tester.enterText(find.byKey(const Key('name-field')), '');
      await _import(tester);
      await tester.tap(find.byKey(const Key('import-append')));
      await tester.pumpAndSettle();
      expect(find.text('単語は1リストにつき1,000件までです。'), findsOneWidget);
      expect(_name(tester), '');
    });

    testWidgets('名前が空なら、取り込めたときにファイル名を入れる（足す）', (tester) async {
      final opener = _FakeOpener(_file('fruit.csv', _csv));
      await _open(tester, opener, path: '/edit/list/a');
      await tester.enterText(find.byKey(const Key('name-field')), '');
      await _import(tester);
      await tester.tap(find.byKey(const Key('import-append')));
      await tester.pumpAndSettle();
      expect(_name(tester), 'fruit');
    });

    testWidgets('長いファイル名はリスト名の上限（200 字）で切る', (tester) async {
      final long = 'あ' * (maxListName + 50);
      final opener = _FakeOpener(_file('$long.csv', _csv));
      await _open(tester, opener);
      await _import(tester);
      expect(_name(tester), 'あ' * maxListName);
    });

    testWidgets('行があるときは置き換えか足すかを選ぶ（足す）', (tester) async {
      final opener = _FakeOpener(_file('x.csv', _csv));
      await _open(tester, opener, path: '/edit/list/a');
      await _import(tester);
      expect(find.byKey(const Key('import-replace')), findsOneWidget);
      expect(find.byKey(const Key('import-append')), findsOneWidget);
      expect(_displays(tester), ['one', 'two']);
      await tester.tap(find.byKey(const Key('import-append')));
      await tester.pumpAndSettle();
      expect(_displays(tester), ['one', 'two', '猫', '犬']);
    });

    testWidgets('行があるときは置き換えか足すかを選ぶ（置き換える）', (tester) async {
      final opener = _FakeOpener(_file('x.csv', _csv));
      await _open(tester, opener, path: '/edit/list/a');
      await _import(tester);
      await tester.tap(find.byKey(const Key('import-replace')));
      await tester.pumpAndSettle();
      expect(_displays(tester), ['猫', '犬']);
    });

    testWidgets('キャンセルなら変えない', (tester) async {
      final opener = _FakeOpener(_file('x.csv', _csv));
      await _open(tester, opener, path: '/edit/list/a');
      await _import(tester);
      await tester.tap(find.byKey(const Key('import-cancel')));
      await tester.pumpAndSettle();
      expect(_displays(tester), ['one', 'two']);
      expect(find.byKey(const Key('import-replace')), findsNothing);
    });

    testWidgets('確認のあいだに画面が閉じても、落ちずに何もしない', (tester) async {
      final opener = _FakeOpener(_file('x.csv', _csv));
      await _open(tester, opener, path: '/edit/list/a');
      await _import(tester);
      expect(find.byKey(const Key('import-replace')), findsOneWidget);
      // 確認を出したまま、別の画面へ移る（編集の画面ごと閉じる）。
      router.go('/edit');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('name-field')), findsNothing);
      // 確認は上に残る。答えても、閉じた画面には触らない。
      await tester.tap(find.byKey(const Key('import-append')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(savedLists.single.words.map((w) => w.display), ['one', 'two']);
    });

    Future<void> expectReason(
      WidgetTester tester,
      _FakeOpener opener,
      String reason,
    ) async {
      await _open(tester, opener, path: '/edit/list/a');
      await _import(tester);
      expect(find.textContaining(reason), findsOneWidget);
      expect(_displays(tester), ['one', 'two']);
      expect(find.byKey(const Key('import-replace')), findsNothing);
    }

    testWidgets('引用符の誤りは理由を出して行を変えない', (tester) async {
      await expectReason(
        tester,
        _FakeOpener(_file('x.csv', 'input,display\n"cat,猫\n')),
        '行目の引用符の形式が正しくありません。',
      );
    });

    testWidgets('1 MiB を超えるファイルは理由を出して行を変えない', (tester) async {
      await expectReason(
        tester,
        _FakeOpener((name: 'x.csv', bytes: Uint8List(maxImportBytes + 1))),
        'ファイルは1 MiB以内にしてください。',
      );
    });

    testWidgets('選ぶ側が大きさで断ったときも理由を出す', (tester) async {
      final opener = _FakeOpener(null)
        ..error = const TypleError('importTooLarge');
      await expectReason(tester, opener, 'ファイルは1 MiB以内にしてください。');
    });

    testWidgets('選ぶ画面や読み込みが TypleError 以外で失敗しても理由を出して行と名前を変えない', (
      tester,
    ) async {
      final opener = _FakeOpener(null)
        ..error = PlatformException(code: 'read_failed');
      await _open(tester, opener, path: '/edit/list/a');
      await _import(tester);
      expect(find.textContaining('データを取得・保存できませんでした。'), findsOneWidget);
      expect(_displays(tester), ['one', 'two']);
      expect(_name(tester), 'Alpha');
    });

    testWidgets('ファイルの読み込みで FileSystemException が出ても理由を出す', (tester) async {
      final opener = _FakeOpener(null)
        ..error = const FileSystemException('cannot read');
      await expectReason(tester, opener, 'データを取得・保存できませんでした。');
    });

    testWidgets('知らない拡張子は理由を出して行を変えない', (tester) async {
      await expectReason(
        tester,
        _FakeOpener(_file('x.txt', _csv)),
        'CSVまたはTSVファイルを選択してください。',
      );
    });

    testWidgets('合わせて 1000 語を超えるときは足さずに理由を出す', (tester) async {
      final big = StringBuffer('input,display\n');
      for (var i = 0; i < maxWords - 1; i++) {
        big.writeln('w$i,w$i');
      }
      final opener = _FakeOpener(_file('x.csv', big.toString()));
      await _open(tester, opener, path: '/edit/list/a');
      await _import(tester);
      await tester.tap(find.byKey(const Key('import-append')));
      await tester.pumpAndSettle();
      expect(find.text('単語は1リストにつき1,000件までです。'), findsOneWidget);
      expect(_displays(tester), ['one', 'two']);
    });
  });
}
