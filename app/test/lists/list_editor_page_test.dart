import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/widgets/toast.dart';
import 'package:typle/lists/editor_guard.dart';
import 'package:typle/lists/list_draft.dart';
import 'package:typle/lists/word_row.dart';
import 'package:typle/l10n/app_localizations.dart';
import 'package:typle_core/typle_core.dart';

import 'harness.dart';

WordList _base() => makeList('a', 'Alpha', ['one', 'two', 'three']);

Finder _display(int n) => find.byKey(Key('display-$n'));
Finder _input(int n) => find.byKey(Key('input-$n'));

Future<void> _openEditor(
  WidgetTester tester, {
  List<WordList>? lists,
  Object? failNextWriteWith,
}) async {
  await pumpLists(
    tester,
    lists: lists ?? [_base()],
    path: '/edit/list/a',
    failNextWriteWith: failNextWriteWith,
  );
}

/// 保存のトーストの 4 秒を進めて、時間の残りを片づける。
Future<void> _finishToast(WidgetTester tester) async {
  await tester.pump(ToastNotifier.duration);
  await tester.pumpAndSettle();
}

String _text(WidgetTester tester, Finder f) =>
    tester.widget<TextField>(f).controller!.text;

void main() {
  group('ListDraft', () {
    test('入力する文字が空欄なら保存では表示と同じになり、編集では空欄で出る', () {
      final original = WordList(
        id: 'a',
        name: 'A',
        words: const [
          Word(display: 'cat', input: 'cat', annotation: 'n'),
          Word(display: '猫', input: 'neko'),
        ],
        createdAt: '2026-01-01T00:00:00.000Z',
        category: 'c',
        tags: const ['t'],
      );
      final draft = ListDraft.fromList(original);
      expect(draft.rows[0].word.input, '');
      expect(draft.rows[1].word.input, 'neko');
      final saved = draft.toList(
        id: 'a',
        createdAt: original.createdAt,
        original: original,
      );
      expect(saved, original);
    });

    test('新しい行は空で、キーが行ごとに違う', () {
      final draft = ListDraft.empty();
      expect(draft.rows.length, 1);
      expect(draft.rows.single.word.display, '');
      final more = draft.addRow();
      expect(more.rows.length, 2);
      expect(more.rows[0].key == more.rows[1].key, isFalse);
    });

    test('toList は original の記録と持ち物を残し、手書きの印を変える', () {
      final original = makeList('a', 'A', ['x']).copyWith(
        records: const [StoredRecord(time: 1, date: 'd', wordCount: 1)],
        packId: 'pk',
      );
      final draft = ListDraft.fromList(original).copyWith(
        name: 'B',
        writing: const WritingMark(language: WritingLanguage.ja),
      );
      final saved = draft.toList(id: 'a', createdAt: 'x', original: original);
      expect(saved.name, 'B');
      expect(saved.records, original.records);
      expect(saved.packId, 'pk');
      expect(saved.createdAt, original.createdAt);
      expect(saved.writing?.language, WritingLanguage.ja);
    });

    test('内容が同じかを sameContent で比べる（行のキーは見ない）', () {
      final a = ListDraft.fromList(_base());
      final b = ListDraft.fromList(_base());
      expect(a.sameContent(b), isTrue);
      expect(a.copyWith(name: 'x').sameContent(b), isFalse);
      expect(a.moveRow(0, 2).sameContent(b), isFalse);
    });
  });

  testWidgets('編集では今の内容が入っていて、入力欄は表示と同じなら空', (tester) async {
    await _openEditor(tester);
    expect(find.text('単語リストを編集'), findsOneWidget);
    expect(_text(tester, find.byKey(const Key('name-field'))), 'Alpha');
    expect(_text(tester, _display(0)), 'one');
    expect(_text(tester, _input(0)), '');
    expect(find.text('変更はありません'), findsOneWidget);
    expect(find.text('・ 3語'), findsOneWidget);
  });

  testWidgets('行の追加と削除', (tester) async {
    await _openEditor(tester);
    await tester.tap(find.byKey(const Key('add-word')));
    await tester.pumpAndSettle();
    expect(_display(3), findsOneWidget);
    expect(find.text('4 / 1,000'), findsOneWidget);
    expect(find.text('未保存の変更があります'), findsOneWidget);

    await tester.tap(find.byKey(const Key('delete-1')));
    await tester.pumpAndSettle();
    expect(_display(3), findsNothing);
    expect(_text(tester, _display(1)), 'three');
  });

  testWidgets('最後の1行を消すと空の行が残る', (tester) async {
    await _openEditor(
      tester,
      lists: [
        makeList('a', 'Alpha', ['one']),
      ],
    );
    await tester.tap(find.byKey(const Key('delete-0')));
    await tester.pumpAndSettle();
    expect(_display(0), findsOneWidget);
    expect(_text(tester, _display(0)), '');
  });

  testWidgets('メニューで行を動かせる', (tester) async {
    await _openEditor(tester);
    await tester.tap(find.byKey(const Key('row-menu-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('末尾へ移動'));
    await tester.pumpAndSettle();
    expect(_text(tester, _display(0)), 'two');
    expect(_text(tester, _display(2)), 'one');
  });

  testWidgets('ドラッグで並べ替えられる', (tester) async {
    await _openEditor(tester);
    final handle = find.byKey(const Key('drag-0'));
    final gesture = await tester.startGesture(tester.getCenter(handle));
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(const Offset(0, 25));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(_text(tester, _display(0)), isNot('one'));
    expect(_text(tester, _display(2)), 'one');
  });

  testWidgets('空の名前と空の行は保存できず理由が出る', (tester) async {
    await _openEditor(tester);
    await tester.enterText(find.byKey(const Key('name-field')), '  ');
    await tester.tap(find.byKey(const Key('add-word')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.text('単語リスト名を入力してください。'), findsOneWidget);
    expect(find.textContaining('表示する単語を入力するか、この行を削除してください'), findsOneWidget);
    expect(find.text('2件のエラーがあります'), findsOneWidget);
    expect(location, '/edit/list/a');
    expect(savedLists.single.name, 'Alpha');
  });

  testWidgets('入力する文字が空白だけなら保存できず理由が出る', (tester) async {
    await _openEditor(tester);
    await tester.enterText(_input(1), '   ');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.textContaining('入力する文字が空白だけです'), findsOneWidget);
    expect(location, '/edit/list/a');
  });

  testWidgets('保存すると一覧に戻り、内容が変わる', (tester) async {
    await _openEditor(tester);
    await tester.enterText(find.byKey(const Key('name-field')), 'Alpha2');
    await tester.enterText(_display(0), 'uno');
    await tester.enterText(_input(1), 'dos');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    // v0.68：リストのパックを開いて、その行を強調する。
    expect(location, '/edit?pack=pack-a&list=a');
    expect(find.text('Alpha2'), findsOneWidget);
    final saved = savedLists.single;
    expect(saved.name, 'Alpha2');
    expect(saved.words[0], const Word(display: 'uno', input: 'uno'));
    expect(saved.words[1], const Word(display: 'two', input: 'dos'));
    expect(saved.words[2], const Word(display: 'three', input: 'three'));
    await _finishToast(tester);
  });

  testWidgets('新しいリストを作って保存する', (tester) async {
    await pumpLists(tester, lists: [_base()], path: '/create');
    expect(find.text('単語リストを作成'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('name-field')), 'Fresh');
    await tester.enterText(_display(0), 'hello');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    // v0.68：新しいリストは自分の名前のパックを作り、そのパックを開く。
    expect(location, '/edit?pack=${savedLists.last.packId}');
    expect(savedLists.length, 2);
    expect(savedLists.last.name, 'Fresh');
    expect(savedLists.last.words.single.input, 'hello');
    await _finishToast(tester);
  });

  testWidgets('手書きの印を入れて保存できる', (tester) async {
    await _openEditor(tester);
    await tester.tap(find.byKey(const Key('writing-toggle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('writing-language')), findsOneWidget);
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(savedLists.single.writing?.language, WritingLanguage.ja);
    await _finishToast(tester);
  });

  testWidgets('フォロー中の公式パックのリストは、編集の代わりに案内が出る', (tester) async {
    // v0.68：フォローしているパックのリストは編集の欄を出さない（保存ボタンもない）。
    final entry = officialPacks().first;
    final library = followPack(
      Library(packs: const [], lists: const []),
      catalogId: entry.catalogId,
      ids: followIds(entry, packId: 'f1'),
    );
    await pumpLists(
      tester,
      library: library,
      path: '/edit/list/${Uri.encodeComponent('f1:${entry.lists.first.id}')}',
    );
    expect(find.textContaining('公式パックは編集できません'), findsOneWidget);
    expect(find.byKey(const Key('save')), findsNothing);
  });

  testWidgets('見つからないリストはその旨を出す', (tester) async {
    await pumpLists(tester, lists: [_base()], path: '/edit/list/zzz');
    expect(find.textContaining('開こうとした単語リストは見つかりません'), findsOneWidget);
  });

  testWidgets('保存の失敗でエラーが出て、入力は残る', (tester) async {
    await _openEditor(
      tester,
      failNextWriteWith: const TypleError('localWriteFailed'),
    );
    await tester.enterText(find.byKey(const Key('name-field')), 'Edited');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(location, '/edit/list/a');
    expect(find.textContaining('このアプリに保存できません'), findsOneWidget);
    expect(_text(tester, find.byKey(const Key('name-field'))), 'Edited');
    expect(savedLists.single.name, 'Alpha');
    // 直したあとの再試行で保存できる。
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(location, '/edit?pack=pack-a&list=a');
    expect(savedLists.single.name, 'Edited');
    await _finishToast(tester);
  });

  testWidgets('単語数が変わると記録の数え直しを知らせる', (tester) async {
    final list = makeList(
      'a',
      'Alpha',
      ['one', 'two'],
      records: [
        const StoredRecord(
          time: 1,
          date: '2026-02-01T00:00:00.000Z',
          wordCount: 2,
        ),
      ],
    );
    await _openEditor(tester, lists: [list]);
    expect(find.textContaining('単語数が'), findsNothing);
    await tester.tap(find.byKey(const Key('add-word')));
    await tester.pumpAndSettle();
    expect(find.textContaining('単語数が2語から3語に変わります'), findsOneWidget);
  });

  group('保存していない変更', () {
    testWidgets('変更がなければ確認なしで戻る', (tester) async {
      await _openEditor(tester);
      await tester.tap(find.byKey(const Key('back')));
      await tester.pumpAndSettle();
      expect(location, '/edit');
      expect(find.text('保存していない変更があります'), findsNothing);
    });

    testWidgets('変更して戻るボタンを押すと確認が出て、続けるか破棄できる', (tester) async {
      await _openEditor(tester);
      await tester.enterText(find.byKey(const Key('name-field')), 'Changed');
      await tester.tap(find.byKey(const Key('back')));
      await tester.pumpAndSettle();
      expect(find.text('保存していない変更があります'), findsOneWidget);
      await tester.tap(find.text('編集を続ける'));
      await tester.pumpAndSettle();
      expect(location, '/edit/list/a');
      expect(_text(tester, find.byKey(const Key('name-field'))), 'Changed');

      await tester.tap(find.byKey(const Key('back')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('破棄して移動'));
      await tester.pumpAndSettle();
      expect(location, '/edit');
      expect(savedLists.single.name, 'Alpha');
    });

    testWidgets('変更して端末の戻る操作をすると確認が出る', (tester) async {
      await _openEditor(tester);
      await tester.enterText(find.byKey(const Key('name-field')), 'Changed');
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('保存していない変更があります'), findsOneWidget);
      expect(location, '/edit/list/a');
      await tester.tap(find.text('破棄して移動'));
      await tester.pumpAndSettle();
      expect(location, '/edit');
    });

    testWidgets('変更してサイドバーで移ろうとすると確認が出る', (tester) async {
      await _openEditor(tester);
      await tester.enterText(find.byKey(const Key('name-field')), 'Changed');
      await tester.pump();
      await tester.tap(find.byKey(const Key('nav-records')));
      await tester.pumpAndSettle();
      expect(find.text('保存していない変更があります'), findsOneWidget);
      expect(location, '/edit/list/a');
      await tester.tap(find.text('編集を続ける'));
      await tester.pumpAndSettle();
      expect(location, '/edit/list/a');

      await tester.tap(find.byKey(const Key('nav-records')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('破棄して移動'));
      await tester.pumpAndSettle();
      expect(location, '/records');

      await tester.tap(find.byKey(const Key('nav-packs')));
      await tester.pumpAndSettle();
      expect(location, '/edit');
      expect(find.byKey(const Key('name-field')), findsNothing);
      expect(container.read(editorGuardProvider).dirty, isFalse);
    });

    testWidgets('変更がなくても、編集の画面から移ったあと一覧に戻ると一覧が開く', (tester) async {
      await _openEditor(tester);
      await tester.tap(find.byKey(const Key('nav-records')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-packs')));
      await tester.pumpAndSettle();
      expect(location, '/edit');
      expect(find.byKey(const Key('name-field')), findsNothing);
    });

    testWidgets('変更がなければサイドバーでそのまま移れ、保存したあとも確認は出ない', (tester) async {
      await _openEditor(tester);
      await tester.tap(find.byKey(const Key('nav-records')));
      await tester.pumpAndSettle();
      expect(location, '/records');

      await pumpLists(tester, lists: [_base()], path: '/edit/list/a');
      await tester.enterText(find.byKey(const Key('name-field')), 'Saved');
      await tester.tap(find.byKey(const Key('save')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-records')));
      await tester.pumpAndSettle();
      expect(location, '/records');
      expect(find.text('保存していない変更があります'), findsNothing);
      await _finishToast(tester);
    });

    testWidgets('元に戻せば変更なしに戻る', (tester) async {
      await _openEditor(tester);
      await tester.enterText(find.byKey(const Key('name-field')), 'X');
      await tester.pump();
      expect(find.text('未保存の変更があります'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('name-field')), 'Alpha');
      await tester.pump();
      expect(find.text('変更はありません'), findsOneWidget);
    });

    testWidgets('幅 375 のドロワーで移ろうとしても確認が出る', (tester) async {
      await pumpLists(
        tester,
        lists: [_base()],
        path: '/edit/list/a',
        width: 375,
      );
      await tester.enterText(find.byKey(const Key('name-field')), 'Changed');
      await tester.pump();
      await tester.tap(find.byKey(const Key('menu-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-records')));
      await tester.pumpAndSettle();
      expect(find.text('保存していない変更があります'), findsOneWidget);
      expect(location, '/edit/list/a');
    });
  });

  group('「単語リスト」を押したとき', () {
    Future<void> tapLists(WidgetTester tester, {required bool drawer}) async {
      if (drawer) {
        await tester.tap(find.byKey(const Key('menu-button')));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byKey(const Key('nav-packs')));
      await tester.pumpAndSettle();
    }

    for (final drawer in [false, true]) {
      final where = drawer ? '幅 375 のドロワー' : 'サイドバー';
      testWidgets('$where：変更があれば確認が出て、続けるなら編集は残り、破棄なら一覧へ', (tester) async {
        await pumpLists(
          tester,
          lists: [_base()],
          path: '/edit/list/a',
          width: drawer ? 375 : 1400,
        );
        await tester.enterText(find.byKey(const Key('name-field')), 'Changed');
        await tester.pump();
        await tapLists(tester, drawer: drawer);
        expect(find.text('保存していない変更があります'), findsOneWidget);
        await tester.tap(find.text('編集を続ける'));
        await tester.pumpAndSettle();
        expect(location, '/edit/list/a');
        expect(_text(tester, find.byKey(const Key('name-field'))), 'Changed');

        await tapLists(tester, drawer: drawer);
        await tester.tap(find.text('破棄して移動'));
        await tester.pumpAndSettle();
        expect(location, '/edit');
        expect(find.byKey(const Key('name-field')), findsNothing);
        expect(container.read(editorGuardProvider).dirty, isFalse);
      });

      testWidgets('$where：変更がなければ確認なしで一覧へ', (tester) async {
        await pumpLists(
          tester,
          lists: [_base()],
          path: '/edit/list/a',
          width: drawer ? 375 : 1400,
        );
        await tapLists(tester, drawer: drawer);
        expect(find.text('保存していない変更があります'), findsNothing);
        expect(location, '/edit');
        expect(find.byKey(const Key('name-field')), findsNothing);
      });
    }
  });

  group('続けて打った文字を落とさない', () {
    Future<void> typeFast(
      WidgetTester tester,
      Finder field,
      List<String> steps, {
      required bool pumpBetween,
    }) async {
      await tester.tap(field);
      await tester.pump();
      for (final text in steps) {
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          ),
        );
        if (pumpBetween) {
          await tester.pump();
        }
      }
      await tester.pump();
    }

    for (final pumpBetween in [false, true]) {
      final how = pumpBetween ? '1 文字ごとに描き直す' : '描き直す前に続けて入る';
      testWidgets('リスト名：$how', (tester) async {
        await _openEditor(tester);
        final f = find.byKey(const Key('name-field'));
        await typeFast(tester, f, [
          '',
          's',
          'si',
          'sim',
          'sim ',
          'sim t',
          'sim te',
          'sim tes',
          'sim test',
        ], pumpBetween: pumpBetween);
        expect(_text(tester, f), 'sim test');
      });

      testWidgets('行の欄：$how', (tester) async {
        await _openEditor(tester);
        for (final f in [_display(0), _input(0)]) {
          await typeFast(tester, f, [
            '',
            'a',
            'ab',
            'abc',
          ], pumpBetween: pumpBetween);
          expect(_text(tester, f), 'abc');
        }
      });
    }

    testWidgets('入れ替えと削除のあとも、行ごとの文字が正しい', (tester) async {
      await _openEditor(tester);
      await tester.enterText(_display(0), 'x0');
      await tester.enterText(_display(2), 'x2');
      await tester.tap(find.byKey(const Key('row-menu-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(PopupMenuItem<VoidCallback>).at(1));
      await tester.pumpAndSettle();
      expect(
        [for (var i = 0; i < 3; i++) _text(tester, _display(i))],
        ['two', 'x0', 'x2'],
      );
      await tester.tap(find.byKey(const Key('row-menu-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(PopupMenuItem<VoidCallback>).last);
      await tester.pumpAndSettle();
      expect(
        [for (var i = 0; i < 2; i++) _text(tester, _display(i))],
        ['x0', 'x2'],
      );
    });
  });

  testWidgets('親が古い内容で渡し直しても、打っている欄を書き戻さない', (tester) async {
    Future<void> show(Word word) => tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ja'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ReorderableListView(
            onReorderItem: (_, _) {},
            children: [
              WordRow(
                key: const ValueKey('r'),
                index: 0,
                count: 1,
                word: word,
                onChanged: (_) {},
                onMove: (_, _) {},
                onRemove: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    await show(const Word(display: '', input: ''));
    await tester.enterText(_display(0), 'ab');
    // 親はまだ 'a' の時点の内容を持っている。
    await show(const Word(display: 'a', input: ''));
    expect(_text(tester, _display(0)), 'ab');
    // 追いついたあとに、親が別の理由で内容を替えたときは取り込む。
    await show(const Word(display: 'ab', input: ''));
    await show(const Word(display: 'zzz', input: 'y'));
    expect(_text(tester, _display(0)), 'zzz');
    expect(_text(tester, _input(0)), 'y');
  });

  testWidgets('打って 1 コマのうちに元へ戻しても、そのあとの外からの変更を取り込む', (tester) async {
    Future<void> show(Word word) => tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ja'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ReorderableListView(
            onReorderItem: (_, _) {},
            children: [
              WordRow(
                key: const ValueKey('r'),
                index: 0,
                count: 1,
                word: word,
                onChanged: (_) {},
                onMove: (_, _) {},
                onRemove: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    const empty = Word(display: '', input: '');
    await show(empty);
    await tester.enterText(_display(0), 'a');
    await tester.enterText(_display(0), '');
    await show(empty);
    await show(const Word(display: 'zzz', input: ''));
    expect(_text(tester, _display(0)), 'zzz');
  });

  testWidgets('欄からフォーカスが外れたら「待ち」を捨て、そのあとの外からの変更が出る', (tester) async {
    Future<void> show(Word word) => tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ja'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ReorderableListView(
            onReorderItem: (_, _) {},
            children: [
              WordRow(
                key: const ValueKey('r'),
                index: 0,
                count: 1,
                word: word,
                onChanged: (_) {},
                onMove: (_, _) {},
                onRemove: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    await show(const Word(display: '', input: ''));
    await tester.tap(_display(0));
    await tester.enterText(_display(0), 'ab');
    // 親は追いつかないまま、行の欄からフォーカスが外れる。
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await show(const Word(display: 'zzz', input: 'y'));
    expect(_text(tester, _display(0)), 'zzz');
  });

  testWidgets('幅 375 でもはみ出さない', (tester) async {
    await pumpLists(tester, lists: [_base()], path: '/edit/list/a', width: 375);
    expect(tester.takeException(), isNull);
    expect(_display(0), findsOneWidget);
  });
}
