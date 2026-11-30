import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/widgets/toast.dart';
import 'package:typle/design/widgets/typle_button.dart';
import 'package:typle/lists/pack_rows.dart';
import 'package:typle/lists/packs_page.dart';
import 'package:typle/platform/file_share.dart';
import 'package:typle/practice/practice_controller.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/records/records_page.dart'
    show recordsListRequestProvider;
import 'package:typle_core/typle_core.dart';

import '../helpers/semantics.dart';
import 'harness.dart';

const _record = StoredRecord(
  time: 3.5,
  date: '2026-02-01T00:00:00.000Z',
  wordCount: 2,
);

WordPack _pack(
  String id,
  String name, {
  String? category,
  List<String>? tags,
}) => WordPack(
  id: id,
  name: name,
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
}) => makeList(id, name, words, records: records).copyWith(packId: pack);

/// 自作の 3 パック（保存された順に p1・p2・p3）。p1 だけに記録がある。
Library get _own => Library(
  packs: [
    _pack('p1', 'English Basics', category: '語学', tags: ['英語']),
    _pack('p2', 'Kotlin', category: 'プログラミング', tags: ['Kotlin', 'JVM']),
    _pack('p3', 'Misc'),
  ],
  lists: [
    _list('l1', 'p1', 'Greetings', ['hello', 'thanks'], records: [_record]),
    _list('l2', 'p1', 'Numbers', ['one', 'two', 'three']),
    _list('l3', 'p2', 'Keywords', ['fun', 'val']),
    _list('l4', 'p3', 'Mixed', ['apple']),
  ],
);

/// [_own] に、公式パックを 1 つフォローして足す（パックの id は f1）。
Library get _withFollowed {
  final entry = officialPacks().first;
  return followPack(
    _own,
    catalogId: entry.catalogId,
    ids: followIds(entry, packId: 'f1'),
  );
}

String get _followedName => officialPacks().first.pack.name;

String get _followedListId =>
    '$_followedId:${officialPacks().first.lists.first.id}';

const _followedId = 'f1';

double _top(WidgetTester tester, String text) =>
    tester.getTopLeft(find.text(text)).dy;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _togglePack(WidgetTester tester, String id) =>
    _tap(tester, find.byKey(Key('pack-toggle-$id')));

Future<void> _packMenu(WidgetTester tester, String id) =>
    _tap(tester, find.byKey(Key('pack-menu-$id')));

Future<void> _listMenu(WidgetTester tester, String id) =>
    _tap(tester, find.byKey(Key('menu-$id')));

/// 開いているメニューを Esc で閉じる。
Future<void> _closeMenu(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await tester.pumpAndSettle();
}

/// トーストの時計を進めて、テストの終わりに Timer を残さない。
Future<void> _finishToast(WidgetTester tester) async {
  await tester.pump(ToastNotifier.duration);
  await tester.pumpAndSettle();
}

bool _highlighted(WidgetTester tester, String key) =>
    tester.widget<RowHighlight>(find.byKey(Key(key))).on;

class _FakeSharer implements FileSharer {
  final calls = <({String fileName, String text})>[];

  @override
  Future<void> shareText({
    required String fileName,
    required String text,
    required Rect origin,
  }) async {
    calls.add((fileName: fileName, text: text));
  }
}

class _FailingSharer implements FileSharer {
  @override
  Future<void> shareText({
    required String fileName,
    required String text,
    required Rect origin,
  }) async => throw const TypleError('saveFailed');
}

void main() {
  testWidgets('ルートのキーは page-packs', (tester) async {
    await pumpLists(tester, library: _own);
    expect(find.byKey(const Key('page-packs')), findsOneWidget);
    expect(find.text('単語パック'), findsWidgets);
  });

  testWidgets('パックの行を開くと中のリストが見え、フォロー中には「公式」が付く', (tester) async {
    await pumpLists(tester, library: _withFollowed);
    expect(find.text('English Basics'), findsOneWidget);
    expect(find.text('2リスト · 練習済み 1/2'), findsOneWidget);
    expect(find.text('Greetings'), findsNothing);

    await _togglePack(tester, 'p1');
    expect(find.text('Greetings'), findsOneWidget);
    expect(find.text('Numbers'), findsOneWidget);
    expect(find.text('Keywords'), findsNothing);

    // 公式の印はフォローしたパックだけ。
    expect(find.text(_followedName), findsOneWidget);
    expect(find.text('公式'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('pack-$_followedId')),
        matching: find.text('公式'),
      ),
      findsOneWidget,
    );

    // もう一度押すと閉じる。
    await _togglePack(tester, 'p1');
    expect(find.text('Greetings'), findsNothing);
  });

  testWidgets('開いたパックは、ほかの画面に行って戻っても開いたまま', (tester) async {
    await pumpLists(tester, library: _own);
    await _togglePack(tester, 'p2');
    router.go('/records');
    await tester.pumpAndSettle();
    router.go('/edit');
    await tester.pumpAndSettle();
    expect(find.text('Keywords'), findsOneWidget);
  });

  group('検索', () {
    Future<void> search(WidgetTester tester, String text) async {
      await tester.enterText(find.byKey(const Key('packs-search')), text);
      await tester.pumpAndSettle();
    }

    testWidgets('パック名で探す', (tester) async {
      await pumpLists(tester, library: _own);
      expect(find.text('3パック'), findsOneWidget);
      await search(tester, 'kotlin');
      expect(find.text('Kotlin'), findsOneWidget);
      expect(find.text('English Basics'), findsNothing);
      expect(find.text('1パック / 全3パック'), findsOneWidget);
      // 絞り込み中は開いて、中のリストを見せる。
      expect(find.text('Keywords'), findsOneWidget);
    });

    testWidgets('ラベルで探す', (tester) async {
      await pumpLists(tester, library: _own);
      await search(tester, '語学');
      expect(find.text('English Basics'), findsOneWidget);
      expect(find.text('Kotlin'), findsNothing);
      await search(tester, 'jvm');
      expect(find.text('Kotlin'), findsOneWidget);
      expect(find.text('English Basics'), findsNothing);
    });

    testWidgets('中のリスト名で探すと、見つかったリストだけを見せる', (tester) async {
      await pumpLists(tester, library: _own);
      await search(tester, 'numbers');
      expect(find.text('English Basics'), findsOneWidget);
      expect(find.text('Numbers'), findsOneWidget);
      expect(find.text('Greetings'), findsNothing);
    });

    testWidgets('単語で探す', (tester) async {
      await pumpLists(tester, library: _own);
      await search(tester, 'apple');
      expect(find.text('Misc'), findsOneWidget);
      expect(find.text('Mixed'), findsOneWidget);
      expect(find.text('Kotlin'), findsNothing);
    });

    testWidgets('一致しなければその旨と「検索をクリア」が出る', (tester) async {
      await pumpLists(tester, library: _own);
      await search(tester, 'zzz');
      expect(find.textContaining('「zzz」に一致するパックはありません'), findsOneWidget);
      await _tap(tester, find.text('検索をクリア'));
      expect(find.text('English Basics'), findsOneWidget);
      expect(find.text('3パック'), findsOneWidget);
    });
  });

  group('絞り込み', () {
    testWidgets('カテゴリで絞り、「カテゴリなし」も選べる', (tester) async {
      await pumpLists(tester, library: _own);
      await _tap(tester, find.byKey(const Key('packs-category')));
      expect(find.text('プログラミング（1）'), findsOneWidget);
      await _tap(tester, find.text('プログラミング（1）').last);
      expect(find.text('Kotlin'), findsOneWidget);
      expect(find.text('English Basics'), findsNothing);
      expect(find.text('Misc'), findsNothing);
      expect(find.text('1パック / 全3パック'), findsOneWidget);

      await _tap(tester, find.byKey(const Key('packs-category')));
      await _tap(tester, find.text('カテゴリなし（1）').last);
      expect(find.text('Misc'), findsOneWidget);
      expect(find.text('Kotlin'), findsNothing);

      await _tap(tester, find.byKey(const Key('packs-filter-clear')));
      expect(find.text('English Basics'), findsOneWidget);
      expect(find.text('Kotlin'), findsOneWidget);
    });

    testWidgets('タグで絞る', (tester) async {
      await pumpLists(tester, library: _own);
      await _tap(tester, find.byKey(const Key('packs-tags')));
      await _tap(tester, find.text('JVM（1）').last);
      expect(find.text('Kotlin'), findsOneWidget);
      expect(find.text('English Basics'), findsNothing);
      // 選んだタグがボタンに出る。
      expect(find.text('JVM'), findsOneWidget);
    });

    testWidgets('絞り込みで何も残らなければ「検索と絞り込みを解除」', (tester) async {
      await pumpLists(tester, library: _own);
      await _tap(tester, find.byKey(const Key('packs-tags')));
      await _tap(tester, find.text('英語（1）').last);
      await tester.enterText(find.byKey(const Key('packs-search')), 'kotlin');
      await tester.pumpAndSettle();
      expect(find.text('English Basics'), findsNothing);
      await _tap(tester, find.text('検索と絞り込みを解除'));
      expect(find.text('Kotlin'), findsOneWidget);
      expect(find.text('English Basics'), findsOneWidget);
    });
  });

  testWidgets('並び順を「追加した順」と「最近練習した順」で切り替える', (tester) async {
    await pumpLists(tester, library: _own);
    // 追加した順は新しいパックが上。
    expect(_top(tester, 'Misc'), lessThan(_top(tester, 'Kotlin')));
    expect(_top(tester, 'Kotlin'), lessThan(_top(tester, 'English Basics')));

    await _tap(tester, find.byKey(const Key('packs-order')));
    await _tap(tester, find.byKey(const Key('order-practiced')).last);
    expect(find.text('最近練習した順'), findsOneWidget);
    // 記録のある English Basics が上、ほかは追加した順。
    expect(_top(tester, 'English Basics'), lessThan(_top(tester, 'Misc')));
    expect(_top(tester, 'Misc'), lessThan(_top(tester, 'Kotlin')));

    await _tap(tester, find.byKey(const Key('packs-order')));
    await _tap(tester, find.byKey(const Key('order-added')).last);
    expect(_top(tester, 'Misc'), lessThan(_top(tester, 'English Basics')));
  });

  group('名前順は表示言語の照合（Web 版の Intl.Collator(locale)）', () {
    final library = Library(
      packs: [_pack('p1', '日本語'), _pack('p2', '英語'), _pack('p3', '数学')],
      lists: [
        _list('l1', 'p1', 'A', ['a']),
        _list('l2', 'p2', 'B', ['b']),
        _list('l3', 'p3', 'C', ['c']),
      ],
    );

    Future<void> byName(WidgetTester tester) async {
      await _tap(tester, find.byKey(const Key('packs-order')));
      await _tap(tester, find.byKey(const Key('order-name')).last);
    }

    testWidgets('日本語は漢字を JIS の順（英語→数学→日本語）', (tester) async {
      await pumpLists(tester, library: library);
      await byName(tester);
      expect(_top(tester, '英語'), lessThan(_top(tester, '数学')));
      expect(_top(tester, '数学'), lessThan(_top(tester, '日本語')));
    });

    testWidgets('英語は漢字を Unicode の順（数学→日本語→英語）', (tester) async {
      await pumpLists(
        tester,
        library: library,
        prefs: const {'typle-r:language': 'en'},
      );
      await byName(tester);
      expect(_top(tester, '数学'), lessThan(_top(tester, '日本語')));
      expect(_top(tester, '日本語'), lessThan(_top(tester, '英語')));
    });
  });

  testWidgets('並び順のメニューは読み上げで今の並びを言い、ダブルタップで開く', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpLists(tester, library: _own);
    final order = find.byKey(const Key('packs-order'));
    expect(tester.getSemantics(order).label, contains('追加した順'));
    await semanticTap(tester, order);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('order-practiced')), findsWidgets);
    semantics.dispose();
  });

  group('件数と上限', () {
    testWidgets('自作とフォローの件数が出る', (tester) async {
      await pumpLists(tester, library: _withFollowed);
      expect(find.text('自作 4 / $maxLists'), findsOneWidget);
      expect(find.text('フォロー 1 / $maxFollowedPacksパック'), findsOneWidget);
      expect(find.text('自作の単語リストは$maxLists件まで保存できます。'), findsNothing);
    });

    // 上限（maxLists）が数えるのは自作のリストだけ（core の ownListCount と Swift の画面と同じ）。
    testWidgets('フォローしているリストは上限に数えない：作成とコピーができ、件数は自作の数', (tester) async {
      var library = _own;
      var n = 0;
      for (final entry in officialPacks()) {
        if (library.lists.length >= maxLists + 4) {
          break;
        }
        library = followPack(
          library,
          catalogId: entry.catalogId,
          ids: followIds(entry, packId: 'g${n++}'),
        );
      }
      expect(library.lists.length, greaterThan(maxLists));
      await pumpLists(tester, library: library, height: 4000);
      expect(find.text('自作 4 / $maxLists'), findsOneWidget);
      expect(find.byKey(const Key('packs-full')), findsNothing);
      final create = tester.widget<TypleButton>(
        find.byKey(const Key('packs-create-list')),
      );
      expect(create.onPressed, isNotNull);
      await _packMenu(tester, 'p1');
      expect(find.byKey(const Key('pack-copy')), findsOneWidget);
      expect(find.byKey(const Key('pack-add-list')), findsOneWidget);
    });

    testWidgets('自作のリストが上限に達したら案内が出て、作成と追加とコピーができない', (tester) async {
      final library = Library(
        packs: [for (var i = 0; i < maxLists; i++) _pack('q$i', 'Pack $i')],
        lists: [
          for (var i = 0; i < maxLists; i++)
            _list('m$i', 'q$i', 'List $i', ['w']),
        ],
      );
      await pumpLists(tester, library: library, height: 4000);
      expect(find.text('自作 $maxLists / $maxLists'), findsOneWidget);
      expect(
        find.textContaining('自作の単語リストは$maxLists件まで保存できます。'),
        findsOneWidget,
      );
      final create = tester.widget<TypleButton>(
        find.byKey(const Key('packs-create-list')),
      );
      expect(create.onPressed, isNull);

      await _packMenu(tester, 'q0');
      expect(find.byKey(const Key('pack-add-list')), findsNothing);
      expect(find.byKey(const Key('pack-copy')), findsNothing);
      expect(find.byKey(const Key('pack-edit')), findsOneWidget);
    });
  });

  group('パックのメニュー', () {
    testWidgets('自作：練習・編集・リストを追加・複製・書き出す・削除', (tester) async {
      await pumpLists(tester, library: _own);
      await _packMenu(tester, 'p1');
      for (final key in [
        'pack-practice',
        'pack-edit',
        'pack-add-list',
        'pack-copy',
        'pack-export',
        'pack-delete',
      ]) {
        expect(find.byKey(Key(key)), findsOneWidget, reason: key);
      }
      expect(find.byKey(const Key('pack-unfollow')), findsNothing);
    });

    testWidgets('練習は最後に練習したリストで始める', (tester) async {
      await pumpLists(tester, library: _own);
      await _packMenu(tester, 'p1');
      await _tap(tester, find.byKey(const Key('pack-practice')));
      expect(location, '/practice');
      expect(container.read(practiceProvider).listId, 'l1');
    });

    testWidgets('編集とリストを追加は、パックの編集とリストの作成へ', (tester) async {
      await pumpLists(tester, library: _own);
      await _packMenu(tester, 'p2');
      await _tap(tester, find.byKey(const Key('pack-edit')));
      expect(location, '/packs/edit/p2');

      router.go('/edit');
      await tester.pumpAndSettle();
      await _packMenu(tester, 'p2');
      await _tap(tester, find.byKey(const Key('pack-add-list')));
      expect(location, '/create?pack=p2');
    });

    testWidgets('複製でパックが（コピー）付きで増え、トーストが出て行が強調される', (tester) async {
      await pumpLists(tester, library: _own);
      await _packMenu(tester, 'p1');
      await _tap(tester, find.byKey(const Key('pack-copy')));
      final packs = container.read(workspaceProvider).value!.packs;
      expect(packs.length, 4);
      final copy = packs.firstWhere((p) => p.name == 'English Basics（コピー）');
      expect(find.text('「English Basics（コピー）」を作成しました。'), findsOneWidget);
      expect(location, '/edit?pack=${copy.id}');
      expect(_highlighted(tester, 'pack-${copy.id}'), isTrue);
      await tester.pump(packHighlightDuration);
      await _finishToast(tester);
    });

    testWidgets('書き出すでパックファイルを共有に渡す', (tester) async {
      final sharer = _FakeSharer();
      await pumpLists(
        tester,
        library: _own,
        overrides: [fileSharerProvider.overrideWithValue(sharer)],
      );
      await _packMenu(tester, 'p1');
      await _tap(tester, find.byKey(const Key('pack-export')));
      final library = container.read(workspaceProvider).value!.library;
      expect(sharer.calls, hasLength(1));
      expect(
        sharer.calls.single.fileName,
        wordFilename('English Basics', extension: 'typle-pack.json'),
      );
      expect(sharer.calls.single.text, encodePackFile(library, packId: 'p1'));
    });

    testWidgets('削除の確かめにリストと記録の数が出て、削除する', (tester) async {
      await pumpLists(tester, library: _own);
      await _packMenu(tester, 'p1');
      await _tap(tester, find.byKey(const Key('pack-delete')));
      expect(find.text('English Basics を削除しますか？'), findsOneWidget);
      expect(find.text('2リストと1件の記録も削除されます。 この操作は取り消せません。'), findsOneWidget);
      await _tap(tester, find.text('キャンセル'));
      expect(savedLists.length, 4);

      await _packMenu(tester, 'p1');
      await _tap(tester, find.byKey(const Key('pack-delete')));
      await _tap(tester, find.text('削除する'));
      expect(savedLists.map((l) => l.id), ['l3', 'l4']);
      expect(find.text('English Basics'), findsNothing);
      expect(find.text('パック「English Basics」を削除しました。'), findsOneWidget);
      await _finishToast(tester);
    });

    testWidgets('フォロー中：練習・複製・書き出す・フォロー解除だけ', (tester) async {
      await pumpLists(tester, library: _withFollowed);
      await _packMenu(tester, _followedId);
      expect(find.byKey(const Key('pack-practice')), findsOneWidget);
      expect(find.byKey(const Key('pack-copy')), findsOneWidget);
      expect(find.byKey(const Key('pack-unfollow')), findsOneWidget);
      expect(find.byKey(const Key('pack-edit')), findsNothing);
      expect(find.byKey(const Key('pack-add-list')), findsNothing);
      expect(find.byKey(const Key('pack-delete')), findsNothing);
    });

    testWidgets('フォロー解除の確かめに記録が消えることを出し、解除する', (tester) async {
      await pumpLists(tester, library: _withFollowed);
      await _packMenu(tester, _followedId);
      await _tap(tester, find.byKey(const Key('pack-unfollow')));
      expect(find.text('「$_followedName」のフォローを解除しますか？'), findsOneWidget);
      expect(
        find.text('「$_followedName」のフォローを解除します。このパックの記録も消えます。 この操作は取り消せません。'),
        findsOneWidget,
      );
      await _tap(tester, find.text('フォロー解除する'));
      final packs = container.read(workspaceProvider).value!.packs;
      expect(packs.map((p) => p.id), ['p1', 'p2', 'p3']);
      expect(find.text('「$_followedName」のフォローを解除しました'), findsOneWidget);
      await _finishToast(tester);
    });

    testWidgets('フォロー解除に失敗したら、確かめに理由を出し、パックは残る', (tester) async {
      await pumpLists(
        tester,
        library: _withFollowed,
        failNextWriteWith: const TypleError('localWriteFailed'),
      );
      await _packMenu(tester, _followedId);
      await _tap(tester, find.byKey(const Key('pack-unfollow')));
      await _tap(tester, find.text('フォロー解除する'));
      expect(find.byKey(const Key('delete-failure')), findsOneWidget);
      expect(find.textContaining('このアプリに保存できません'), findsOneWidget);
      final packs = container.read(workspaceProvider).value!.packs;
      expect(packs.map((p) => p.id), contains(_followedId));
    });

    testWidgets('TypleError でない失敗でも、確かめは理由を出して押せるまま戻る', (tester) async {
      await pumpLists(
        tester,
        library: _own,
        failNextWriteWith: StateError('broken'),
      );
      await _packMenu(tester, 'p1');
      await _tap(tester, find.byKey(const Key('pack-delete')));
      await _tap(tester, find.text('削除する'));
      expect(tester.takeException(), isNull);
      expect(find.text('保存に失敗しました。もう一度お試しください。'), findsOneWidget);
      expect(
        tester
            .widget<TypleButton>(find.byKey(const Key('delete-cancel')))
            .onPressed,
        isNotNull,
      );
      expect(savedLists.length, 4);
    });
  });

  group('リストのメニュー', () {
    testWidgets('自作：練習・編集と、CSV・複製・削除。記録があれば記録とベスト', (tester) async {
      await pumpLists(tester, library: _own);
      await _togglePack(tester, 'p1');
      expect(find.byKey(const Key('practice-l1')), findsOneWidget);
      expect(find.byKey(const Key('edit-l1')), findsOneWidget);

      await _listMenu(tester, 'l1');
      expect(find.text('ベスト記録を見る'), findsOneWidget);
      expect(find.text('練習記録を見る  1件'), findsOneWidget);
      expect(find.text('CSVエクスポート'), findsOneWidget);
      expect(find.text('複製'), findsOneWidget);
      expect(find.text('削除'), findsOneWidget);
      await _closeMenu(tester);

      // 記録のないリストには、記録とベストを出さない（記録の画面がすべての記録を出さないように）。
      await _listMenu(tester, 'l2');
      expect(find.text('ベスト記録を見る'), findsNothing);
      expect(find.textContaining('練習記録を見る'), findsNothing);
    });

    testWidgets('練習記録を見るで、そのリストの記録の画面へ', (tester) async {
      await pumpLists(tester, library: _own);
      await _togglePack(tester, 'p1');
      await _listMenu(tester, 'l1');
      await _tap(tester, find.text('練習記録を見る  1件'));
      expect(location, '/records');
    });

    testWidgets('練習記録を見るの依頼を出す', (tester) async {
      await pumpLists(tester, library: _own);
      final requests = <String?>[];
      container.listen(
        recordsListRequestProvider,
        (_, next) => requests.add(next),
      );
      await _togglePack(tester, 'p1');
      await _listMenu(tester, 'l1');
      await _tap(tester, find.text('練習記録を見る  1件'));
      expect(requests.first, 'l1');
    });

    testWidgets('練習と編集', (tester) async {
      await pumpLists(tester, library: _own);
      await _togglePack(tester, 'p2');
      await _tap(tester, find.byKey(const Key('edit-l3')));
      expect(location, '/edit/list/l3');
      router.go('/edit');
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('practice-l3')));
      expect(location, '/practice');
      expect(container.read(practiceProvider).listId, 'l3');
    });

    testWidgets('複製でリストが増え、トーストが出る', (tester) async {
      await pumpLists(tester, library: _own);
      await _togglePack(tester, 'p1');
      await _listMenu(tester, 'l2');
      await _tap(tester, find.text('複製'));
      expect(savedLists.map((l) => l.name), contains('Numbers（コピー）'));
      expect(find.text('「Numbers（コピー）」を作成しました。'), findsOneWidget);
      final copy = savedLists.firstWhere((l) => l.name == 'Numbers（コピー）');
      expect(_highlighted(tester, 'list-${copy.id}'), isTrue);
      await tester.pump(packHighlightDuration);
      await _finishToast(tester);
    });

    testWidgets('フォロー中のリストは編集・複製・削除を出さない', (tester) async {
      await pumpLists(tester, library: _withFollowed, height: 3000);
      await _togglePack(tester, _followedId);
      expect(find.byKey(Key('practice-$_followedListId')), findsOneWidget);
      expect(find.byKey(Key('edit-$_followedListId')), findsNothing);
      await _listMenu(tester, _followedListId);
      expect(find.text('CSVエクスポート'), findsOneWidget);
      expect(find.text('複製'), findsNothing);
      expect(find.text('削除'), findsNothing);
    });
  });

  group('リストの削除の確かめ', () {
    testWidgets('単語数と記録の数が出て、削除する', (tester) async {
      await pumpLists(tester, library: _own);
      await _togglePack(tester, 'p1');
      await _listMenu(tester, 'l1');
      await _tap(tester, find.text('削除'));
      expect(find.text('「Greetings」を削除しますか？'), findsOneWidget);
      expect(
        find.text('単語リストと、このリストの練習記録をすべて削除します。 この操作は取り消せません。'),
        findsOneWidget,
      );
      expect(find.textContaining('2語 · 練習記録 1件（最終 '), findsOneWidget);
      expect(find.text('単語はCSVに書き出して残せます（練習記録は含みません）。'), findsOneWidget);
      await _tap(tester, find.text('削除する'));
      expect(savedLists.map((l) => l.id), ['l2', 'l3', 'l4']);
      expect(find.text('「Greetings」を削除しました。'), findsOneWidget);
      await _finishToast(tester);
    });

    testWidgets('削除の確かめから CSV に書き出せなければ、確かめの中に理由を出す', (tester) async {
      await pumpLists(
        tester,
        library: _own,
        overrides: [fileSharerProvider.overrideWithValue(_FailingSharer())],
      );
      await _togglePack(tester, 'p1');
      await _listMenu(tester, 'l1');
      await _tap(tester, find.text('削除'));
      await _tap(tester, find.byKey(const Key('delete-export')));
      expect(
        find.descendant(
          of: find.byKey(const Key('delete-confirm')),
          matching: find.byKey(const Key('delete-export-failure')),
        ),
        findsOneWidget,
      );
      expect(savedLists.length, 4);
    });

    testWidgets('最後のリストなら、パックも消えると出る', (tester) async {
      await pumpLists(tester, library: _own);
      await _togglePack(tester, 'p2');
      await _listMenu(tester, 'l3');
      await _tap(tester, find.text('削除'));
      expect(
        find.text('単語リストを削除します。 パック「Kotlin」も削除されます。 この操作は取り消せません。'),
        findsOneWidget,
      );
      expect(find.textContaining('2語 · 練習記録なし'), findsOneWidget);
    });

    testWidgets('削除に失敗したら確かめに理由を出し、リストは残る', (tester) async {
      await pumpLists(
        tester,
        library: _own,
        failNextWriteWith: const TypleError('localWriteFailed'),
      );
      await _togglePack(tester, 'p2');
      await _listMenu(tester, 'l3');
      await _tap(tester, find.text('削除'));
      await _tap(tester, find.text('削除する'));
      expect(find.textContaining('このアプリに保存できません'), findsOneWidget);
      expect(find.text('「Keywords」を削除しますか？'), findsOneWidget);
      expect(savedLists.length, 4);
    });
  });

  group('保存したあとの強調', () {
    /// 一覧を開いたあとで [path] に移り、時計を 1 コマずつ進める（行を指すのは作り終えたあと）。
    Future<void> go(WidgetTester tester, String path) async {
      await pumpLists(tester, library: _own);
      router.go(path);
      await tester.pump();
      await tester.pump();
    }

    testWidgets('?pack= のパックを開き、2.4 秒緑にする', (tester) async {
      await go(tester, '/edit?pack=p2');
      expect(find.text('Keywords'), findsOneWidget);
      expect(_highlighted(tester, 'pack-p2'), isTrue);
      expect(_highlighted(tester, 'pack-p1'), isFalse);
      // 80 ミリ秒で行まで動かし、そこから 2.4 秒。
      await tester.pump(const Duration(milliseconds: 80));
      await tester.pump(
        packHighlightDuration - const Duration(milliseconds: 100),
      );
      expect(_highlighted(tester, 'pack-p2'), isTrue);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_highlighted(tester, 'pack-p2'), isFalse);
      // 開いたパックは開いたまま。
      await tester.pumpAndSettle();
      expect(find.text('Keywords'), findsOneWidget);
    });

    testWidgets('?list= のリストのパックを開き、リストを緑にする', (tester) async {
      await go(tester, '/edit?list=l2');
      expect(find.text('Numbers'), findsOneWidget);
      expect(_highlighted(tester, 'list-l2'), isTrue);
      expect(_highlighted(tester, 'pack-p1'), isFalse);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.pump(packHighlightDuration);
      expect(_highlighted(tester, 'list-l2'), isFalse);
      await tester.pumpAndSettle();
    });

    testWidgets('最初から ?pack= で開いても指す', (tester) async {
      await pumpLists(tester, library: _own, path: '/edit?pack=p3');
      expect(find.text('Mixed'), findsOneWidget);
      expect(_highlighted(tester, 'pack-p3'), isTrue);
      await tester.pump(packHighlightDuration);
      await tester.pumpAndSettle();
      expect(_highlighted(tester, 'pack-p3'), isFalse);
    });
  });

  group('空のとき', () {
    testWidgets('公式パックをフォロー・作成・ファイルから取り込むが出る', (tester) async {
      await pumpLists(tester, library: Library.empty);
      expect(find.text('単語パックはまだありません'), findsOneWidget);
      expect(find.byKey(const Key('empty-catalog')), findsOneWidget);
      expect(find.byKey(const Key('empty-create')), findsOneWidget);
      expect(find.byKey(const Key('empty-import')), findsOneWidget);
      expect(find.text('公式パックをフォローする'), findsOneWidget);
      await _tap(tester, find.byKey(const Key('empty-catalog')));
      expect(location, '/packs/catalog');
      // 公式パックの画面が開く（仮の画面ではない）。
      expect(find.byKey(const Key('catalog-back')), findsOneWidget);
      router.go('/edit');
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(const Key('empty-create')));
      expect(location, '/create');
    });

    testWidgets('ファイルから取り込むの印は、Web 版の Upload と同じ上向き', (tester) async {
      await pumpLists(tester, library: Library.empty);
      expect(
        find.descendant(
          of: find.byKey(const Key('empty-import')),
          matching: find.byIcon(Icons.file_upload_outlined),
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets('見出しの「新しいパック」と「単語リストを作成」と「公式パック」', (tester) async {
    await pumpLists(tester, library: _own);
    await _tap(tester, find.byKey(const Key('packs-create-pack')));
    expect(location, '/packs/create');
    router.go('/edit');
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const Key('packs-create-list')));
    expect(location, '/create');
    router.go('/edit');
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const Key('packs-catalog')));
    expect(location, '/packs/catalog');
  });

  testWidgets('幅 375 でもはみ出さない', (tester) async {
    await pumpLists(
      tester,
      library: _withFollowed,
      width: 375,
      height: 812,
      path: '/edit?pack=p1',
    );
    expect(tester.takeException(), isNull);
    await _tap(tester, find.byKey(const Key('packs-category')));
    expect(tester.takeException(), isNull);
    await _closeMenu(tester);
    await _togglePack(tester, _followedId);
    expect(tester.takeException(), isNull);
    await _listMenu(tester, 'l1');
    expect(tester.takeException(), isNull);
    await _closeMenu(tester);
    await _listMenu(tester, 'l1');
    await _tap(tester, find.text('削除'));
    expect(tester.takeException(), isNull);
    await tester.pump(packHighlightDuration);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('英語でも幅 375 ではみ出さない（Import from file・New pack などは日本語より長い）', (
    tester,
  ) async {
    await pumpLists(
      tester,
      library: _withFollowed,
      width: 375,
      height: 812,
      prefs: const {'typle-r:language': 'en'},
    );
    expect(find.text('Import from file'), findsWidgets);
    expect(tester.takeException(), isNull);
    await _togglePack(tester, 'p1');
    expect(tester.takeException(), isNull);
    await _packMenu(tester, 'p1');
    expect(tester.takeException(), isNull);
    await _closeMenu(tester);
  });

  testWidgets('強調するパックが画面の外なら、見えるところまで動かす', (tester) async {
    // 縦の短い画面で、一番下のパックを指す。
    await pumpLists(tester, library: _withFollowed, width: 1400, height: 500);
    final last = find.byKey(const Key('pack-p1'), skipOffstage: false);
    expect(last, findsOneWidget);
    final view = tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(tester.getTopLeft(last).dy, greaterThan(view));
    router.go('/edit?pack=p1');
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(last).dy, lessThan(view));
    await tester.pump(packHighlightDuration);
    await tester.pumpAndSettle();
  });
}
