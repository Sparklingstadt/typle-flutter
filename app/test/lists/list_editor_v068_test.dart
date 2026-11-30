import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/widgets/toast.dart';
import 'package:typle/platform/file_open.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/workspace_repository.dart';
import 'package:typle_core/typle_core.dart';

import 'harness.dart';

// リストの編集の v0.68 の形（Swift 版の ListEditorView）：パックの選び・レベル 1 つ・欄に出るエラー・保存のトースト・
// フォロー中のリストの案内・`/create?pack=`・1 リストだけのパックからの移動・CSV の取り込み。

WordPack _pack(String id, String name) =>
    WordPack(id: id, name: name, createdAt: '2026-01-01T00:00:00.000Z');

WordList _list(
  String id,
  String pack,
  String name,
  List<String> words, {
  List<String>? levels,
}) => makeList(id, name, words).copyWith(packId: pack, levels: levels);

/// 自作の 2 パック：p1 は 2 リスト（l1 は難易度「初級」）、p2 は l3 だけ。
Library get _own => Library(
  packs: [_pack('p1', 'English Basics'), _pack('p2', 'Kotlin')],
  lists: [
    _list('l1', 'p1', 'Greetings', ['hello'], levels: ['初級']),
    _list('l2', 'p1', 'Numbers', ['one', 'two']),
    _list('l3', 'p2', 'Keywords', ['fun', 'val']),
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

Library get _library => container.read(workspaceProvider).value!.library;

WordList _saved(String id) => _library.lists.firstWhere((l) => l.id == id);

final _basics = find.byKey(const Key('list-basics'));

Finder _inBasics(Finder f) => find.descendant(of: _basics, matching: f);

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _choosePack(WidgetTester tester, String label) async {
  await _tap(tester, find.byKey(const Key('pack-field')));
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester) =>
    _tap(tester, find.byKey(const Key('save')));

/// トーストの 4 秒を進めて、時間の残りを片づける。
Future<void> _finishToast(WidgetTester tester) async {
  await tester.pump(ToastNotifier.duration);
  await tester.pumpAndSettle();
}

class _FakeOpener implements FileOpener {
  _FakeOpener(this.file);

  final ({String name, Uint8List bytes}) file;

  @override
  Future<({String name, Uint8List bytes})?> pickWordFile() async => file;

  @override
  Future<PickedFile?> pickFile({required List<String> extensions}) =>
      throw UnimplementedError();
}

/// 保存を [gate] が終わるまで待たせる。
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

void main() {
  group('パックの選び', () {
    testWidgets('編集では自作のパックと新しいパックから選べ、フォロー中のパックは出ない', (tester) async {
      await pumpLists(tester, library: _withFollowed, path: '/edit/list/l2');
      expect(_inBasics(find.text('English Basics')), findsOneWidget);
      await _tap(tester, find.byKey(const Key('pack-field')));
      expect(find.text('Kotlin'), findsOneWidget);
      expect(find.text('新しいパック（リスト名で作成）'), findsOneWidget);
      expect(find.text(officialPacks().first.pack.name), findsNothing);
    });

    testWidgets('ほかの自作パックを選んで保存すると、そのパックに移ってそのパックを開く', (tester) async {
      await pumpLists(tester, library: _own, path: '/edit/list/l2');
      await _choosePack(tester, 'Kotlin');
      await _save(tester);
      expect(_saved('l2').packId, 'p2');
      expect(location, '/edit?pack=p2&list=l2');
      await _finishToast(tester);
    });

    testWidgets('新しいパックを選ぶと、リスト名のパックができる', (tester) async {
      await pumpLists(tester, library: _own, path: '/edit/list/l2');
      await _choosePack(tester, '新しいパック（リスト名で作成）');
      await _save(tester);
      final packId = _saved('l2').packId!;
      expect(packId, isNot(anyOf('p1', 'p2')));
      expect(_library.packs.firstWhere((p) => p.id == packId).name, 'Numbers');
      expect(_library.packs.map((p) => p.id), contains('p1'));
      expect(
        location,
        '/edit?pack=${Uri.encodeQueryComponent(packId)}&list=l2',
      );
      await _finishToast(tester);
    });

    testWidgets('新しいリストにはパックの欄がない', (tester) async {
      await pumpLists(tester, library: _own, path: '/create');
      expect(find.byKey(const Key('pack-field')), findsNothing);
      expect(find.textContaining('に追加します'), findsNothing);
    });
  });

  group('レベル', () {
    testWidgets('レベルは 1 つで、手書きの印と同じカードに並ぶ', (tester) async {
      await pumpLists(tester, library: _own, path: '/edit/list/l1');
      expect(_inBasics(find.byKey(const Key('level-field'))), findsOneWidget);
      expect(
        _inBasics(find.byKey(const Key('writing-toggle'))),
        findsOneWidget,
      );
      expect(_inBasics(find.byKey(const Key('name-field'))), findsOneWidget);
      expect(find.byKey(const Key('level-field')), findsOneWidget);
      final field = tester.widget<TextField>(
        find.byKey(const Key('level-field')),
      );
      expect(field.controller!.text, '初級');
    });

    testWidgets('レベルを入れて保存すると、そのレベルで保存される', (tester) async {
      await pumpLists(tester, library: _own, path: '/edit/list/l2');
      await tester.enterText(find.byKey(const Key('level-field')), ' 中級 ');
      await _save(tester);
      expect(_saved('l2').levels, ['中級']);
      await _finishToast(tester);
    });

    testWidgets('レベルを空にして保存すると、レベルなしになる', (tester) async {
      await pumpLists(tester, library: _own, path: '/edit/list/l1');
      await tester.enterText(find.byKey(const Key('level-field')), '');
      await _save(tester);
      expect(_saved('l1').levels, isNull);
      await _finishToast(tester);
    });
  });

  group('欄に出るエラー', () {
    testWidgets('同じパックに同じ名前があれば、名前の欄に出て、名前を変えると消える', (tester) async {
      await pumpLists(tester, library: _own, path: '/create?pack=p1');
      await tester.enterText(find.byKey(const Key('name-field')), 'Numbers');
      await tester.enterText(find.byKey(const Key('display-0')), 'x');
      await _save(tester);
      expect(location, '/create?pack=p1');
      expect(
        _inBasics(find.text('同じ名前の単語リストがあります。別の名前を指定してください。')),
        findsOneWidget,
      );
      // 画面の上のエラーには出さない。
      expect(find.byKey(const Key('editor-error')), findsNothing);
      await tester.enterText(find.byKey(const Key('name-field')), 'Numbers2');
      await tester.pump();
      expect(find.textContaining('同じ名前の単語リストがあります'), findsNothing);
    });

    testWidgets('レベルがぶつかれば、レベルの欄に出て、レベルを変えると消える', (tester) async {
      await pumpLists(tester, library: _own, path: '/create?pack=p1');
      await tester.enterText(find.byKey(const Key('name-field')), 'Fresh');
      await tester.enterText(find.byKey(const Key('level-field')), '初級');
      await tester.enterText(find.byKey(const Key('display-0')), 'x');
      await _save(tester);
      expect(location, '/create?pack=p1');
      const conflict = '同じパックに、難易度（難易度がないリストは名前）が同じリストがあります';
      expect(_inBasics(find.text(conflict)), findsOneWidget);
      expect(find.byKey(const Key('editor-error')), findsNothing);
      expect(_library.lists.length, 3);
      await tester.enterText(find.byKey(const Key('level-field')), '上級');
      await tester.pump();
      expect(find.text(conflict), findsNothing);
      await _save(tester);
      expect(_library.lists.last.levels, ['上級']);
      expect(_library.lists.last.packId, 'p1');
      await _finishToast(tester);
    });
  });

  group('保存のトースト', () {
    testWidgets('作成したらトーストが出て、4 秒で消える', (tester) async {
      await pumpLists(tester, library: _own, path: '/create');
      await tester.enterText(find.byKey(const Key('name-field')), ' Fresh ');
      await tester.enterText(find.byKey(const Key('display-0')), 'x');
      await _save(tester);
      expect(find.text('「Fresh」を作成しました。'), findsOneWidget);
      final packId = _library.lists.last.packId!;
      expect(location, '/edit?pack=${Uri.encodeQueryComponent(packId)}');
      await _finishToast(tester);
      expect(find.text('「Fresh」を作成しました。'), findsNothing);
    });

    testWidgets('更新したらトーストが出る', (tester) async {
      await pumpLists(tester, library: _own, path: '/edit/list/l2');
      await tester.enterText(find.byKey(const Key('name-field')), 'Numbers!');
      await _save(tester);
      expect(find.text('「Numbers!」を更新しました。'), findsOneWidget);
      expect(location, '/edit?pack=p1&list=l2');
      await _finishToast(tester);
    });
  });

  group('フォロー中のリスト', () {
    testWidgets('開くと編集の欄は出ず、案内とパックへのリンクが出る', (tester) async {
      await pumpLists(
        tester,
        library: _withFollowed,
        path: '/edit/list/${Uri.encodeComponent(_followedListId)}',
      );
      expect(find.textContaining('公式パックは編集できません'), findsOneWidget);
      expect(find.byKey(const Key('name-field')), findsNothing);
      expect(find.byKey(const Key('save')), findsNothing);
      await _tap(tester, find.text('単語パック').last);
      expect(location, '/edit?pack=f1');
    });
  });

  group('/create?pack=<id>', () {
    testWidgets('そのパックが選ばれていて、保存するとそのパックに入る', (tester) async {
      await pumpLists(tester, library: _own, path: '/create?pack=p2');
      expect(find.text('パック「Kotlin」に追加します。'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('name-field')), 'Types');
      await tester.enterText(find.byKey(const Key('display-0')), 'Int');
      await _save(tester);
      final saved = _library.lists.firstWhere((l) => l.name == 'Types');
      expect(saved.packId, 'p2');
      expect(_library.packs.length, 2);
      expect(location, '/edit?pack=p2');
      await _finishToast(tester);
    });

    testWidgets('フォロー中のパックは選ばない', (tester) async {
      await pumpLists(tester, library: _withFollowed, path: '/create?pack=f1');
      expect(find.textContaining('に追加します'), findsNothing);
    });

    testWidgets('ないパックなら選ばず、新しいパックになる', (tester) async {
      await pumpLists(tester, library: _own, path: '/create?pack=gone');
      expect(find.textContaining('に追加します'), findsNothing);
      await tester.enterText(find.byKey(const Key('name-field')), 'Solo');
      await tester.enterText(find.byKey(const Key('display-0')), 'x');
      await _save(tester);
      final saved = _library.lists.firstWhere((l) => l.name == 'Solo');
      expect(saved.packId, isNot(anyOf('p1', 'p2', 'gone')));
      expect(_library.packs.length, 3);
      await _finishToast(tester);
    });
  });

  group('1 リストだけのパック', () {
    testWidgets('ほかのパックへ動かすと案内が出て、保存すると元のパックが消える', (tester) async {
      await pumpLists(tester, library: _own, path: '/edit/list/l3');
      expect(find.textContaining('は削除されます'), findsNothing);
      await _choosePack(tester, 'English Basics');
      expect(find.text('パック「Kotlin」は削除されます。'), findsOneWidget);
      await _save(tester);
      expect(_saved('l3').packId, 'p1');
      expect(_library.packs.map((p) => p.id), ['p1']);
      await _finishToast(tester);
    });

    testWidgets('2 リストのパックから動かしても案内は出ない', (tester) async {
      await pumpLists(tester, library: _own, path: '/edit/list/l2');
      await _choosePack(tester, 'Kotlin');
      expect(find.textContaining('は削除されます'), findsNothing);
    });
  });

  testWidgets('CSV の取り込みは今までどおり動く', (tester) async {
    final opener = _FakeOpener((
      name: 'animals.csv',
      bytes: Uint8List.fromList(utf8.encode('input,display\ncat,猫\ndog,犬\n')),
    ));
    await pumpLists(
      tester,
      library: _own,
      path: '/create?pack=p2',
      overrides: [fileOpenerProvider.overrideWithValue(opener)],
    );
    await _tap(tester, find.byKey(const Key('import-words')));
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('name-field')))
          .controller!
          .text,
      'animals',
    );
    await _save(tester);
    final saved = _library.lists.firstWhere((l) => l.name == 'animals');
    expect(saved.packId, 'p2');
    expect(saved.words, const [
      Word(display: '猫', input: 'cat'),
      Word(display: '犬', input: 'dog'),
    ]);
    await _finishToast(tester);
  });

  testWidgets('幅 375×812 でも、パックの欄と案内があってもはみ出さない', (tester) async {
    await pumpLists(
      tester,
      library: _own,
      path: '/edit/list/l3',
      width: 375,
      height: 812,
    );
    await _choosePack(tester, 'English Basics');
    await tester.ensureVisible(find.byKey(const Key('level-field')));
    await tester.enterText(find.byKey(const Key('level-field')), '初級');
    // 欄がフォーカスで見える位置へ動き終えてから、保存を押す。
    await tester.pumpAndSettle();
    await _save(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('同じパックに、難易度（難易度がないリストは名前）が同じリストがあります'), findsOneWidget);
  });

  group('保存していない変更（パックとレベル）', () {
    testWidgets('パックだけを変えても変更ありになり、戻ると確かめる', (tester) async {
      await pumpLists(tester, library: _own, path: '/edit/list/l2');
      await _choosePack(tester, 'Kotlin');
      await _tap(tester, find.byKey(const Key('back')));
      expect(find.text('保存していない変更があります'), findsOneWidget);
      await _tap(tester, find.text('編集を続ける'));
      expect(location, '/edit/list/l2');
    });

    testWidgets('レベルだけを変えても変更ありになり、戻ると確かめる', (tester) async {
      await pumpLists(tester, library: _own, path: '/edit/list/l2');
      await tester.enterText(find.byKey(const Key('level-field')), '上級');
      await tester.pump();
      await _tap(tester, find.byKey(const Key('back')));
      expect(find.text('保存していない変更があります'), findsOneWidget);
    });
  });

  testWidgets('自作のリストが上限なら、作成の保存は画面の上に理由を出す（欄ではなく）', (tester) async {
    final lists = [
      for (var i = 0; i < maxLists; i++) _list('m$i', 'p1', 'List $i', ['w']),
    ];
    await pumpLists(
      tester,
      library: Library(packs: [_pack('p1', 'Many')], lists: lists),
      path: '/create?pack=p1',
    );
    await tester.enterText(find.byKey(const Key('name-field')), 'One more');
    await tester.enterText(find.byKey(const Key('display-0')), 'x');
    await _save(tester);
    expect(location, '/create?pack=p1');
    expect(find.byKey(const Key('editor-error')), findsOneWidget);
    expect(find.text('単語リストは$maxLists件まで保存できます。'), findsWidgets);
    expect(_library.lists.length, maxLists);
  });

  testWidgets('手書きの印の言語の行は、英語・中文（繁體）・幅 375 でもはみ出さない', (tester) async {
    await pumpLists(
      tester,
      library: Library(
        packs: [_pack('p1', 'English Basics')],
        lists: [
          _list('l1', 'p1', 'Greetings', ['hello']).copyWith(
            writing: const WritingMark(language: WritingLanguage.zhHant),
          ),
        ],
      ),
      path: '/edit/list/l1',
      width: 375,
      height: 812,
      prefs: const {'typle-r:language': 'en'},
    );
    await tester.ensureVisible(find.byKey(const Key('writing-language')));
    await tester.pumpAndSettle();
    expect(find.text('Recognition language'), findsOneWidget);
    expect(find.text('中文（繁體）'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('編集中のリストがほかで消されたら、「見つかりません」の案内に替わる', (tester) async {
    await pumpLists(tester, library: _own, path: '/edit/list/l2');
    await tester.enterText(find.byKey(const Key('name-field')), 'Changed');
    await tester.pump();
    await container.read(workspaceProvider.notifier).deleteList('l2');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('name-field')), findsNothing);
    expect(find.text('開こうとした単語リストは見つかりません。削除された可能性があります。'), findsOneWidget);
  });

  // 計画7 最終レビュー（lists）M1・M2。
  group('保存のあいだと失敗', () {
    testWidgets('保存のあいだにサイドバーで破棄して移っても、Swift と同じくリストはでき、知らせてそのパックを開く', (
      tester,
    ) async {
      late _SlowSave slow;
      await pumpLists(
        tester,
        library: _own,
        path: '/create?pack=p2',
        wrapRepository: (repo) => slow = _SlowSave(repo),
      );
      await tester.enterText(find.byKey(const Key('name-field')), 'In flight');
      await tester.enterText(find.byKey(const Key('display-0')), 'x');
      await tester.pumpAndSettle();
      slow.gate = Completer<void>();
      await tester.ensureVisible(find.byKey(const Key('save')));
      await tester.tap(find.byKey(const Key('save')));
      await tester.pump();
      await _tap(tester, find.byKey(const Key('nav-records')));
      await _tap(tester, find.text('破棄して移動'));
      expect(location, '/records');
      slow.gate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_library.lists.where((l) => l.name == 'In flight'), hasLength(1));
      expect(container.read(toastProvider)?.text, '「In flight」を作成しました。');
      expect(location, '/edit?pack=p2');
      await _finishToast(tester);
    });

    testWidgets('TypleError でない失敗でも、保存ボタンを戻して理由を出す', (tester) async {
      await pumpLists(
        tester,
        library: _own,
        path: '/edit/list/l2',
        failNextWriteWith: StateError('broken'),
      );
      await tester.enterText(find.byKey(const Key('name-field')), 'Numbers!');
      await _save(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('保存に失敗しました。もう一度お試しください。'), findsOneWidget);
      expect(location, '/edit/list/l2');
      expect(_saved('l2').name, 'Numbers');
      // もう一度保存できる。
      await _save(tester);
      expect(_saved('l2').name, 'Numbers!');
      await _finishToast(tester);
    });
  });
}
