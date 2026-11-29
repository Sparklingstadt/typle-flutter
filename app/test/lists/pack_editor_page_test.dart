import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/widgets/toast.dart';
import 'package:typle/lists/pack_rows.dart';
import 'package:typle/lists/packs_page.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/workspace_repository.dart';
import 'package:typle_core/typle_core.dart';

import 'harness.dart';

const _record = StoredRecord(
  time: 3.5,
  date: '2026-02-01T00:00:00.000Z',
  wordCount: 2,
);

WordPack _pack(
  String id,
  String name, {
  String? description,
  String? category,
  List<String>? tags,
}) => WordPack(
  id: id,
  name: name,
  description: description,
  category: category,
  tags: tags,
  createdAt: '2026-01-01T00:00:00.000Z',
);

WordList _list(
  String id,
  String pack,
  String name,
  List<String> words, {
  List<StoredRecord> records = const [],
  List<String>? levels,
}) => makeList(
  id,
  name,
  words,
  records: records,
).copyWith(packId: pack, levels: levels);

/// 自作の 3 パック：p1（l1・l2）、p2（l3 だけ）、p3（l4 だけ）。l1 だけに記録がある。
Library get _own => Library(
  packs: [
    _pack('p1', 'English Basics', category: '語学', tags: ['英語']),
    _pack('p2', 'Kotlin', category: 'プログラミング', tags: ['Kotlin']),
    _pack('p3', 'Misc'),
  ],
  lists: [
    _list('l1', 'p1', 'Greetings', ['hello', 'thanks'], records: [_record]),
    _list('l2', 'p1', 'Numbers', ['one', 'two', 'three'], levels: ['初級']),
    _list('l3', 'p2', 'Keywords', ['fun', 'val']),
    _list('l4', 'p3', 'Mixed', ['apple']),
  ],
);

const _followedId = 'f1';

/// [_own] に公式パックを 1 つフォローして足す（パックの id は f1）。先頭のリストには記録がある。
Library get _withFollowed {
  final entry = officialPacks().first;
  final followed = followPack(
    _own,
    catalogId: entry.catalogId,
    ids: followIds(entry, packId: _followedId),
  );
  final first = followed.lists.firstWhere((l) => l.packId == _followedId);
  return addRecordInLibrary(followed, listId: first.id, record: _record);
}

String get _followedName => officialPacks().first.pack.name;

Library get _saved => container.read(workspaceProvider).value!.library;

List<String> _listIdsOf(String packId) => [
  for (final l in _saved.lists)
    if (l.packId == packId) l.id,
];

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, String key, String text) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.enterText(find.byKey(Key(key)), text);
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester) =>
    _tap(tester, find.byKey(const Key('save')));

/// トーストと強調の時計を進めて、テストの終わりに Timer を残さない。
Future<void> _finish(WidgetTester tester) async {
  await tester.pump(packHighlightDuration);
  await tester.pump(ToastNotifier.duration);
  await tester.pumpAndSettle();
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
  testWidgets('/packs/create と /packs/edit/<id> は page-pack-editor', (
    tester,
  ) async {
    await pumpLists(tester, library: _own, path: '/packs/create');
    expect(find.byKey(const Key('page-pack-editor')), findsOneWidget);
    expect(find.text('パックを作成'), findsWidgets);
    router.go('/packs/edit/p1');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('page-pack-editor')), findsOneWidget);
    expect(find.text('パックを編集'), findsOneWidget);
  });

  group('作る', () {
    testWidgets('選んだリストでパックを作る。元のパックは残りがあれば残り、空になれば消える', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/create');
      await _enter(tester, 'pack-name', '  Mixed bag  ');
      await _tap(tester, find.byKey(const Key('choose-l3')));
      await _tap(tester, find.byKey(const Key('choose-l1')));
      expect(find.text('2件を選択中'), findsOneWidget);
      await _save(tester);

      final made = _saved.packs.singleWhere((p) => p.name == 'Mixed bag');
      // 選んだ順ではなく、画面に並んだ順で入る。
      expect(_listIdsOf(made.id), ['l1', 'l3']);
      expect(_listIdsOf('p1'), ['l2']);
      expect(_saved.packs.map((p) => p.id), isNot(contains('p2')));
      expect(_saved.lists.firstWhere((l) => l.id == 'l1').records, [_record]);
      expect(find.text('パック「Mixed bag」を作成しました。'), findsOneWidget);
      expect(location, '/edit?pack=${made.id}');
      expect(
        tester.widget<RowHighlight>(find.byKey(Key('pack-${made.id}'))).on,
        isTrue,
      );
      await _finish(tester);
    });

    testWidgets('ほかのリストもあるパックのリストには、そのパック名が出る', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/create');
      final l1 = find.byKey(const Key('choose-l1'));
      expect(
        find.descendant(
          of: l1,
          matching: find.textContaining('パック「English Basics」'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('choose-l2')),
          matching: find.textContaining('難易度: 初級'),
        ),
        findsOneWidget,
      );
      // 1 リストだけのパックの名前は出さない。
      expect(
        find.descendant(
          of: find.byKey(const Key('choose-l3')),
          matching: find.textContaining('Kotlin'),
        ),
        findsNothing,
      );
    });

    testWidgets('名前とパック名で絞り込み、なければその旨', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/create');
      await _enter(tester, 'choose-search', 'kotlin');
      expect(find.byKey(const Key('choose-l3')), findsOneWidget);
      expect(find.byKey(const Key('choose-l1')), findsNothing);
      await _enter(tester, 'choose-search', 'zzz');
      expect(find.text('一致する単語リストはありません。'), findsOneWidget);
    });

    testWidgets('フォロー中のパックのリストは選べない', (tester) async {
      await pumpLists(tester, library: _withFollowed, path: '/packs/create');
      final followedList = _saved.lists.firstWhere(
        (l) => l.packId == _followedId,
      );
      expect(find.byKey(Key('choose-${followedList.id}')), findsNothing);
      expect(find.byKey(const Key('choose-l1')), findsOneWidget);
    });

    testWidgets('名前がない・重なるときは名前の欄に出し、何も保存しない', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/create');
      await _tap(tester, find.byKey(const Key('choose-l4')));
      await _save(tester);
      expect(find.text('パック名を入力してください'), findsOneWidget);
      await _enter(tester, 'pack-name', 'kotlin');
      expect(find.text('パック名を入力してください'), findsNothing);
      await _save(tester);
      expect(find.text('同じ名前のパックがあります'), findsOneWidget);
      expect(_saved, _own);
      await _enter(tester, 'pack-name', 'Kotlin 2');
      expect(find.text('同じ名前のパックがあります'), findsNothing);
    });

    testWidgets('リストを選ばずに保存すると理由が出る', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/create');
      await _enter(tester, 'pack-name', 'Nothing');
      await _save(tester);
      expect(find.text('パックにまとめる単語リストを1つ以上選んでください。'), findsOneWidget);
      expect(_saved, _own);
    });

    testWidgets('自作のリストがなければ案内と、単語リストの作成へのリンク', (tester) async {
      final entry = officialPacks().first;
      await pumpLists(
        tester,
        library: followPack(
          Library.empty,
          catalogId: entry.catalogId,
          ids: followIds(entry, packId: _followedId),
        ),
        path: '/packs/create',
      );
      expect(
        find.text('パックにまとめられる単語リストがありません。先に単語リストを作成してください。'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('pack-name')), findsNothing);
      await _tap(tester, find.byKey(const Key('screen-notice-link')));
      expect(location, '/create');
    });

    testWidgets('変更があれば保存していない旨が出て、キャンセルで確かめる', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/create');
      expect(find.text('変更はありません'), findsOneWidget);
      await _tap(tester, find.byKey(const Key('choose-l4')));
      expect(find.text('未保存の変更があります'), findsOneWidget);
      await _tap(tester, find.byKey(const Key('cancel')));
      expect(find.text('破棄して移動'), findsOneWidget);
      await _tap(tester, find.text('破棄して移動'));
      expect(location, '/edit');
    });
  });

  group('編集', () {
    testWidgets('今の名前・説明・カテゴリ・タグが入っている', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/edit/p1');
      TextField field(String key) =>
          tester.widget<TextField>(find.byKey(Key(key)));
      expect(field('pack-name').controller!.text, 'English Basics');
      expect(field('pack-description').controller!.text, '');
      expect(field('pack-category').controller!.text, '語学');
      expect(find.text('#英語'), findsOneWidget);
      expect(find.byKey(const Key('choose-l1')), findsNothing);
    });

    testWidgets('名前・説明・カテゴリ・タグを変えて保存する', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/edit/p1');
      await _enter(tester, 'pack-name', 'English  ');
      await _enter(tester, 'pack-description', '  毎日の英語  ');
      await _tap(tester, find.byKey(const Key('pack-category-clear')));
      await _enter(tester, 'pack-category', 'Language');
      await _tap(tester, find.byKey(const Key('tag-remove-英語')));
      await _enter(tester, 'pack-tag', 'daily, basics、daily');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('#daily'), findsOneWidget);
      expect(find.text('#basics'), findsOneWidget);
      await _save(tester);

      final pack = _saved.packs.firstWhere((p) => p.id == 'p1');
      expect(pack.name, 'English');
      expect(pack.description, '毎日の英語');
      expect(pack.category, 'Language');
      expect(pack.tags, ['daily', 'basics']);
      expect(find.text('パック「English」を更新しました。'), findsOneWidget);
      expect(location, '/edit?pack=p1');
      await _finish(tester);
    });

    testWidgets('使っているカテゴリとタグから選べる', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/edit/p3');
      await _tap(tester, find.byKey(const Key('pack-category-menu')));
      await _tap(tester, find.text('プログラミング').last);
      await _tap(tester, find.byKey(const Key('pack-tag-menu')));
      await _tap(tester, find.text('Kotlin').last);
      await _save(tester);
      final pack = _saved.packs.firstWhere((p) => p.id == 'p3');
      expect(pack.category, 'プログラミング');
      expect(pack.tags, ['Kotlin']);
      await _finish(tester);
    });

    testWidgets('メニューでリストを並べ替えて保存する', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/edit/p1');
      expect(
        tester.getTopLeft(find.text('Greetings')).dy,
        lessThan(tester.getTopLeft(find.text('Numbers')).dy),
      );
      await _tap(tester, find.byKey(const Key('order-menu-l1')));
      await _tap(tester, find.text('下へ移動'));
      expect(
        tester.getTopLeft(find.text('Numbers')).dy,
        lessThan(tester.getTopLeft(find.text('Greetings')).dy),
      );
      expect(find.text('未保存の変更があります'), findsOneWidget);
      await _save(tester);
      expect(_listIdsOf('p1'), ['l2', 'l1']);
      expect(location, '/edit?pack=p1');
      await _finish(tester);
    });

    testWidgets('つまみをドラッグしても並べ替えられる', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/edit/p1');
      final handle = find.byKey(const Key('order-drag-l2'));
      await tester.ensureVisible(handle);
      await tester.pumpAndSettle();
      final gesture = await tester.startGesture(tester.getCenter(handle));
      await tester.pump(const Duration(milliseconds: 100));
      for (var i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(0, -20));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      await _save(tester);
      expect(_listIdsOf('p1'), ['l2', 'l1']);
      await _finish(tester);
    });

    testWidgets('ほかのパックと同じ名前は名前の欄に出す', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/edit/p1');
      await _enter(tester, 'pack-name', 'MISC');
      await _save(tester);
      expect(find.text('同じ名前のパックがあります'), findsOneWidget);
      expect(_saved, _own);
    });

    testWidgets('保存に失敗したら下に理由を出し、入力は残る', (tester) async {
      await pumpLists(
        tester,
        library: _own,
        path: '/packs/edit/p1',
        failNextWriteWith: const TypleError('saveFailed'),
      );
      await _enter(tester, 'pack-name', 'English 2');
      await _save(tester);
      expect(find.byKey(const Key('pack-editor-error')), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('pack-name')))
            .controller!
            .text,
        'English 2',
      );
      expect(location, '/packs/edit/p1');
    });

    testWidgets('変更がなければ戻るでそのままパックの一覧へ', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/edit/p2');
      await _tap(tester, find.byKey(const Key('back')));
      expect(location, '/edit?pack=p2');
    });

    testWidgets('ないパックは削除された旨と一覧へのリンク', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/edit/nope');
      expect(find.text('このパックは削除されています'), findsOneWidget);
      await _tap(tester, find.byKey(const Key('screen-notice-link')));
      expect(location, '/edit');
    });
  });

  group('フォロー中', () {
    testWidgets('編集の欄は出さず、案内と戻る・複製・フォロー解除', (tester) async {
      await pumpLists(
        tester,
        library: _withFollowed,
        path: '/packs/edit/$_followedId',
      );
      expect(find.byKey(const Key('page-pack-editor')), findsOneWidget);
      expect(find.byKey(const Key('pack-name')), findsNothing);
      expect(find.byKey(const Key('save')), findsNothing);
      expect(find.text(_followedName), findsOneWidget);
      expect(find.text('公式パックは編集できません。複製すると自分のパックとして編集できます'), findsOneWidget);
      await _tap(tester, find.byKey(const Key('followed-back')));
      expect(location, '/edit?pack=$_followedId');
    });

    testWidgets('フォロー解除は確かめてから、記録ごと消す', (tester) async {
      await pumpLists(
        tester,
        library: _withFollowed,
        path: '/packs/edit/$_followedId',
      );
      await _tap(tester, find.byKey(const Key('followed-unfollow')));
      await _tap(tester, find.byKey(const Key('delete-confirm-button')));
      expect(_saved.packs.map((p) => p.id), isNot(contains(_followedId)));
      expect(location, '/edit');
      await _finish(tester);
    });
  });

  group('コピー', () {
    testWidgets('フォロー中のパックを（コピー）（コピー2）と複製し、記録は付かない', (tester) async {
      await pumpLists(
        tester,
        library: _withFollowed,
        path: '/packs/edit/$_followedId',
      );
      await _tap(tester, find.byKey(const Key('followed-copy')));
      final first = _saved.packs.singleWhere(
        (p) => p.name == '$_followedName（コピー）',
      );
      expect(first.isFollowed, isFalse);
      expect(find.text('「$_followedName（コピー）」を作成しました。'), findsOneWidget);
      expect(location, '/edit?pack=${first.id}');
      await _finish(tester);

      router.go('/packs/edit/$_followedId');
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('followed-copy')));
      final second = _saved.packs.singleWhere(
        (p) => p.name == '$_followedName（コピー2）',
      );
      final originals = _listIdsOf(_followedId).toSet();
      for (final pack in [first, second]) {
        final lists = _saved.lists.where((l) => l.packId == pack.id);
        expect(lists, isNotEmpty);
        expect(lists.every((l) => l.records.isEmpty), isTrue);
        expect(pack.id, isNot(_followedId));
        expect(lists.map((l) => l.id).toSet().intersection(originals), isEmpty);
      }
      expect(first.id, isNot(second.id));
      await _finish(tester);
    });

    testWidgets('自作のパックの複製も記録なし', (tester) async {
      await pumpLists(tester, library: _own);
      await _tap(tester, find.byKey(const Key('pack-menu-p1')));
      await _tap(tester, find.byKey(const Key('pack-copy')));
      final copy = _saved.packs.singleWhere(
        (p) => p.name == 'English Basics（コピー）',
      );
      final lists = _saved.lists.where((l) => l.packId == copy.id).toList();
      expect(lists.map((l) => l.name), ['Greetings', 'Numbers']);
      expect(lists.every((l) => l.records.isEmpty), isTrue);
      // 複製は元とパックの id も、リストの id も共有しない。
      expect(copy.id, isNot('p1'));
      expect(
        lists.map((l) => l.id).toSet().intersection({'l1', 'l2'}),
        isEmpty,
      );
      expect(_listIdsOf('p1'), ['l1', 'l2']);
      await _finish(tester);
    });
  });

  group('離れたあと（作成の枝は残るので、下書きを捨てる）', () {
    Future<void> nav(WidgetTester tester, String id) =>
        _tap(tester, find.byKey(Key('nav-$id')));

    Finder discard() => find.text('破棄して移動');

    testWidgets('作成を保存したあと、一覧からサイドバーで移っても確認は出ない', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/create');
      await _enter(tester, 'pack-name', 'First');
      await _tap(tester, find.byKey(const Key('choose-l4')));
      await _save(tester);
      expect(location, startsWith('/edit?pack='));
      await _finish(tester);
      // ワークスペースが変わっても、隠れた作成の画面は確認を動かさない。
      await _tap(tester, find.byKey(const Key('pack-menu-p1')));
      await _tap(tester, find.byKey(const Key('pack-copy')));
      await _finish(tester);
      await nav(tester, 'records');
      expect(discard(), findsNothing);
      expect(location, '/records');
    });

    testWidgets('作成をもう一度開くと空の下書きで、2 つ目のパックを作れる', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/create');
      await _enter(tester, 'pack-name', 'First');
      await _tap(tester, find.byKey(const Key('choose-l4')));
      await _save(tester);
      final first = _saved.packs.singleWhere((p) => p.name == 'First');
      await _finish(tester);

      await nav(tester, 'create-pack');
      expect(location, '/packs/create');
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('pack-name')))
            .controller!
            .text,
        '',
      );
      expect(find.text('0件を選択中'), findsOneWidget);
      await _enter(tester, 'pack-name', 'Second');
      await _tap(tester, find.byKey(const Key('choose-l3')));
      await _save(tester);
      final second = _saved.packs.singleWhere((p) => p.name == 'Second');
      expect(second.id, isNot(first.id));
      expect(_saved.packs.where((p) => p.name == 'First'), hasLength(1));
      expect(find.byKey(const Key('pack-editor-error')), findsNothing);
      await _finish(tester);
    });

    testWidgets('破棄して戻ったあとも、次は空の下書き', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/create');
      await _enter(tester, 'pack-name', 'Draft');
      await _tap(tester, find.byKey(const Key('cancel')));
      await _tap(tester, discard());
      expect(location, '/edit');
      await nav(tester, 'records');
      expect(discard(), findsNothing);
      // 一覧の「新しいパック」から開く。
      await nav(tester, 'packs');
      await _tap(tester, find.byKey(const Key('packs-create-pack')));
      expect(location, '/packs/create');
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('pack-name')))
            .controller!
            .text,
        '',
      );
    });

    testWidgets('作成に変更があれば、サイドバーで移る前に確かめ、破棄すれば次は空', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/create');
      await _enter(tester, 'pack-name', 'Draft');
      await nav(tester, 'records');
      expect(discard(), findsOneWidget);
      await _tap(tester, find.text('編集を続ける'));
      expect(location, '/packs/create');
      await nav(tester, 'records');
      await _tap(tester, discard());
      expect(location, '/records');
      await nav(tester, 'create-pack');
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('pack-name')))
            .controller!
            .text,
        '',
      );
      await nav(tester, 'records');
      expect(discard(), findsNothing);
    });

    testWidgets('編集を保存したあと、サイドバーで移っても確認は出ない', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/edit/p1');
      await _enter(tester, 'pack-name', 'English 2');
      await _save(tester);
      await _finish(tester);
      await nav(tester, 'records');
      expect(discard(), findsNothing);
      expect(location, '/records');
    });

    testWidgets('編集に変更があれば、サイドバーで確かめ、開き直すと保存された内容', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/edit/p1');
      await _enter(tester, 'pack-name', 'Draft');
      await nav(tester, 'records');
      expect(discard(), findsOneWidget);
      await _tap(tester, discard());
      expect(location, '/records');
      router.go('/packs/edit/p1');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('pack-name')))
            .controller!
            .text,
        'English Basics',
      );
    });
  });

  group('幅 375 でもはみ出さない', () {
    for (final path in [
      '/packs/create',
      '/packs/edit/p1',
      '/packs/edit/$_followedId',
    ]) {
      testWidgets(path, (tester) async {
        await pumpLists(
          tester,
          library: _withFollowed,
          path: path,
          width: 375,
          height: 812,
        );
        expect(tester.takeException(), isNull);
        if (path == '/packs/create') {
          await _tap(tester, find.byKey(const Key('choose-l1')));
          await _save(tester);
          expect(find.text('パック名を入力してください'), findsOneWidget);
        }
        if (path == '/packs/edit/p1') {
          await _tap(tester, find.byKey(const Key('order-menu-l1')));
          expect(tester.takeException(), isNull);
          await _tap(tester, find.text('下へ移動'));
        }
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('作成の保存のあいだにサイドバーで破棄して移っても、Swift と同じくパックはでき、知らせてそのパックを開く', (
    tester,
  ) async {
    late _SlowSave slow;
    await pumpLists(
      tester,
      library: _own,
      path: '/packs/create',
      wrapRepository: (repo) => slow = _SlowSave(repo),
    );
    await _enter(tester, 'pack-name', 'In flight');
    await _tap(tester, find.byKey(const Key('choose-l4')));
    slow.gate = Completer<void>();
    await tester.tap(find.byKey(const Key('save')));
    await tester.pump();
    await _tap(tester, find.byKey(const Key('nav-records')));
    await _tap(tester, find.text('破棄して移動'));
    expect(location, '/records');
    slow.gate!.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final made = _saved.packs.singleWhere((p) => p.name == 'In flight');
    expect(container.read(toastProvider)?.text, 'パック「In flight」を作成しました。');
    expect(location, '/edit?pack=${made.id}');
    await _finish(tester);
  });

  testWidgets('TypleError でない失敗でも、「保存中…」で止まらず理由を出す', (tester) async {
    await pumpLists(
      tester,
      library: _own,
      path: '/packs/edit/p1',
      failNextWriteWith: StateError('broken'),
    );
    await _enter(tester, 'pack-name', 'English 2');
    await _save(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('保存に失敗しました。もう一度お試しください。'), findsOneWidget);
    expect(location, '/packs/edit/p1');
    expect(_saved.packs.first.name, 'English Basics');
    // もう一度保存できる。
    await _save(tester);
    expect(_saved.packs.first.name, 'English 2');
    await _finish(tester);
  });
}
