import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SemanticsAction;
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/widgets/dashed_box.dart';
import 'package:typle/design/widgets/toast.dart';
import 'package:typle/design/widgets/typle_button.dart';
import 'package:typle/state/providers.dart';
import 'package:typle_core/typle_core.dart';

import '../helpers/semantics.dart';
import 'harness.dart';

const _vim = 'pack-vim';
const _vim2 = 'pack-vim-beginner';
const _go = 'pack-go-syntax-beginner';

/// [catalogIds] をこの順にフォローしたライブラリ。パックの id は `followed-<catalog id>`。
Library _following(List<String> catalogIds) {
  var library = Library.empty;
  for (final id in catalogIds) {
    library = followPack(library, catalogId: id, newId: () => 'followed-$id');
  }
  return library;
}

Future<void> _open(
  WidgetTester tester, {
  Library? library,
  List<String>? interests,
  double width = 1400,
  double height = 1600,
  Object? failNextWriteWith,
}) => pumpLists(
  tester,
  library: library ?? Library.empty,
  interests: interests,
  path: '/packs/catalog',
  width: width,
  height: height,
  failNextWriteWith: failNextWriteWith,
);

Future<void> _tap(WidgetTester tester, String key) async {
  final f = find.byKey(Key(key));
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

List<WordPack> get _packs => container.read(workspaceProvider).value!.packs;

WordPack? _followed(String catalogId) => _packs
    .where((p) => p.isFollowed && p.origin?.catalogId == catalogId)
    .firstOrNull;

Finder _card(String catalogId) =>
    find.byKey(Key('catalog-pack-$catalogId'), skipOffstage: false);

Finder _inSection(String section, String catalogId) => find.descendant(
  of: find.byKey(Key(section), skipOffstage: false),
  matching: _card(catalogId),
  skipOffstage: false,
);

void main() {
  testWidgets('仮の画面ではなく、公式パックの画面が開く', (tester) async {
    await _open(tester);
    expect(find.byKey(const Key('page-catalog')), findsOneWidget);
    expect(find.text('公式パック'), findsWidgets);
    expect(find.byKey(const Key('catalog-back')), findsOneWidget);
  });

  testWidgets('関心が空なら節を分けず、すべての公式パックが出る', (tester) async {
    await _open(tester, interests: const []);
    for (final entry in officialPacks()) {
      expect(_card(entry.catalogId), findsOneWidget, reason: entry.catalogId);
    }
    expect(find.byKey(const Key('catalog-matching')), findsNothing);
    expect(find.byKey(const Key('catalog-others')), findsNothing);
  });

  testWidgets('関心に合うパックは、先に別の節に出る（packMatchesInterests）', (tester) async {
    const interests = ['programming', 'programming/vim'];
    await _open(tester, interests: interests);
    expect(find.text('関心に合うパック'), findsOneWidget);
    expect(find.text('そのほかのパック', skipOffstage: false), findsOneWidget);
    for (final entry in officialPacks()) {
      final matches = matchesInterests(
        interests,
        category: entry.pack.category,
        tags: entry.pack.tags,
      );
      expect(
        _inSection(
          matches ? 'catalog-matching' : 'catalog-others',
          entry.catalogId,
        ),
        findsOneWidget,
        reason: entry.catalogId,
      );
    }
    expect(_inSection('catalog-matching', _vim), findsOneWidget);
    expect(_inSection('catalog-matching', _vim2), findsOneWidget);
    expect(_inSection('catalog-others', _go), findsOneWidget);
    // 合う節が上にある。
    expect(
      tester.getTopLeft(_card(_vim2)).dy,
      lessThan(tester.getTopLeft(_card(_go)).dy),
    );
  });

  testWidgets('関心に合うパックがなければ、その節に案内を出す', (tester) async {
    await _open(tester, interests: const ['something-else']);
    expect(find.text('関心に合うパックはまだありません'), findsOneWidget);
    // Swift と同じ破線の枠。
    expect(
      tester.widget(find.byKey(const Key('catalog-no-matching'))),
      isA<DashedBox>(),
    );
    expect(_inSection('catalog-others', _vim), findsOneWidget);
  });

  testWidgets('「関心を変える」で関心の画面、「パックの一覧へ」で単語パックへ', (tester) async {
    await _open(tester, interests: const ['programming']);
    await _tap(tester, 'catalog-change-interests');
    expect(location, '/interests');
    router.go('/packs/catalog');
    await tester.pumpAndSettle();
    await _tap(tester, 'catalog-back');
    expect(location, '/edit');
  });

  testWidgets('フォローする：フォローして、画面に残り、トーストで言う', (tester) async {
    await _open(tester, interests: const ['programming', 'programming/vim']);
    expect(find.byKey(const Key('catalog-open-$_vim')), findsNothing);
    await _tap(tester, 'catalog-follow-$_vim');
    final pack = _followed(_vim);
    expect(pack, isNotNull);
    expect(pack!.name, 'Vimコマンド');
    expect(location, '/packs/catalog');
    expect(container.read(toastProvider)?.text, '「Vimコマンド」をフォローしました');
    // フォロー中になり、開く・フォロー解除が出る。
    expect(find.byKey(const Key('catalog-follow-$_vim')), findsNothing);
    expect(find.byKey(const Key('catalog-following-$_vim')), findsOneWidget);
    expect(find.byKey(const Key('catalog-open-$_vim')), findsOneWidget);
    expect(find.byKey(const Key('catalog-unfollow-$_vim')), findsOneWidget);
    expect(
      tester
          .widget<TypleButton>(find.byKey(const Key('catalog-following-$_vim')))
          .onPressed,
      isNull,
    );
    await tester.pump(ToastNotifier.duration);
  });

  testWidgets('フォローに失敗したら、理由を出してフォローしない', (tester) async {
    await _open(
      tester,
      interests: const ['programming', 'programming/vim'],
      failNextWriteWith: const TypleError('localWriteFailed'),
    );
    await _tap(tester, 'catalog-follow-$_vim');
    expect(_followed(_vim), isNull);
    expect(find.byKey(const Key('catalog-error')), findsOneWidget);
  });

  // 計画7 最終レビュー（lists）M3：TypleError でない失敗でも理由を出し、画面を戻す。
  testWidgets('TypleError でない失敗でも、フォローは理由を出して、もう一度押せる', (tester) async {
    await _open(
      tester,
      interests: const ['programming', 'programming/vim'],
      failNextWriteWith: StateError('broken'),
    );
    await _tap(tester, 'catalog-follow-$_vim');
    expect(tester.takeException(), isNull);
    expect(_followed(_vim), isNull);
    expect(find.text('保存に失敗しました。もう一度お試しください。'), findsOneWidget);
    await _tap(tester, 'catalog-follow-$_vim');
    expect(_followed(_vim), isNotNull);
    await tester.pump(ToastNotifier.duration);
  });

  testWidgets('TypleError でない失敗でも、フォロー解除の確かめは理由を出して閉じられる', (tester) async {
    await _open(
      tester,
      library: _following([_vim]),
      interests: const ['programming', 'programming/vim'],
      failNextWriteWith: StateError('broken'),
    );
    await _tap(tester, 'catalog-unfollow-$_vim');
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('delete-confirm')),
        matching: find.text('フォロー解除する'),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(_followed(_vim), isNotNull);
    expect(find.text('保存に失敗しました。もう一度お試しください。'), findsOneWidget);
    await tester.tap(find.text('キャンセル'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('delete-confirm')), findsNothing);
  });

  testWidgets('開く：フォローしているパックを単語パックの画面で開く', (tester) async {
    await _open(
      tester,
      library: _following([_vim]),
      interests: const ['programming', 'programming/vim'],
    );
    await _tap(tester, 'catalog-open-$_vim');
    expect(location, '/edit?pack=followed-$_vim');
  });

  testWidgets('フォロー解除は確かめてから行い、記録ごと消す', (tester) async {
    await _open(
      tester,
      library: _following([_vim]),
      interests: const ['programming', 'programming/vim'],
    );
    await _tap(tester, 'catalog-unfollow-$_vim');
    expect(find.byKey(const Key('delete-confirm')), findsOneWidget);
    expect(find.text('「Vimコマンド」のフォローを解除しますか？'), findsOneWidget);
    // 取り消せば、そのまま。
    await tester.tap(find.text('キャンセル'));
    await tester.pumpAndSettle();
    expect(_followed(_vim), isNotNull);

    await _tap(tester, 'catalog-unfollow-$_vim');
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('delete-confirm')),
        matching: find.text('フォロー解除する'),
      ),
    );
    await tester.pumpAndSettle();
    expect(_followed(_vim), isNull);
    expect(_packs, isEmpty);
    expect(container.read(toastProvider)?.text, '「Vimコマンド」のフォローを解除しました');
    expect(find.byKey(const Key('catalog-follow-$_vim')), findsOneWidget);
    await tester.pump(ToastNotifier.duration);
  });

  testWidgets('幅 375 でもはみ出さない', (tester) async {
    await _open(
      tester,
      library: _following([_vim]),
      interests: const ['programming', 'programming/vim'],
      width: 375,
      height: 812,
    );
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(const Key('catalog-unfollow-$_vim')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('フォローの上限では案内を出し、フォローのボタンを押せない（読み上げでも）', (tester) async {
    final semantics = tester.ensureSemantics();
    var library = Library.empty;
    var n = 0;
    for (var i = 0; i < maxFollowedPacks; i++) {
      library = followPack(library, catalogId: _go, newId: () => 'id-${n++}');
    }
    expect(followedPackCount(library.packs), maxFollowedPacks);
    await _open(
      tester,
      library: library,
      interests: const ['programming', 'programming/vim'],
    );
    expect(
      find.text('公式パックは200個までフォローできます。使わないパックのフォローを解除してください。'),
      findsWidgets,
    );
    final follow = find.byKey(const Key('catalog-follow-$_vim'));
    expect(tester.widget<TypleButton>(follow).onPressed, isNull);
    final data = tester.getSemantics(follow).getSemanticsData();
    expect(data.hasAction(SemanticsAction.tap), isFalse);
    semantics.dispose();
  });

  testWidgets('読み上げのダブルタップでもフォロー・フォロー解除できる', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester, interests: const ['programming', 'programming/vim']);
    await semanticTap(tester, find.byKey(const Key('catalog-follow-$_vim')));
    await tester.pumpAndSettle();
    expect(_followed(_vim), isNotNull);
    await semanticTap(tester, find.byKey(const Key('catalog-unfollow-$_vim')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('delete-confirm')), findsOneWidget);
    semantics.dispose();
    await tester.pump(ToastNotifier.duration);
  });

  testWidgets('フォロー解除の確かめは記録も消えると言い、解除するとそのリストの記録も残らない', (tester) async {
    var library = _following([_vim]);
    final listId = library.lists.single.id;
    library = addRecordInLibrary(
      library,
      listId: listId,
      record: const StoredRecord(
        id: 'r1',
        time: 3,
        date: '2026-01-02T00:00:00.000Z',
        mistakes: 0,
        accuracy: 100,
        wordCount: 1,
      ),
    );
    await _open(
      tester,
      library: library,
      interests: const ['programming', 'programming/vim'],
    );
    expect(
      container.read(workspaceProvider).value!.lists.single.records,
      hasLength(1),
    );
    await _tap(tester, 'catalog-unfollow-$_vim');
    expect(
      find.textContaining('このパックの記録も消えます', findRichText: true),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('delete-confirm')),
        matching: find.text('フォロー解除する'),
      ),
    );
    await tester.pumpAndSettle();
    final lists = container.read(workspaceProvider).value!.lists;
    expect(lists.where((l) => l.id == listId), isEmpty);
    expect(lists.expand((l) => l.records), isEmpty);
    await tester.pump(ToastNotifier.duration);
  });

  testWidgets('関心を保存していない（既定＝すべて）なら、どのパックも関心に合う節に出る', (tester) async {
    await _open(tester);
    expect(find.byKey(const Key('catalog-matching')), findsOneWidget);
    for (final entry in officialPacks()) {
      expect(
        _inSection('catalog-matching', entry.catalogId),
        findsOneWidget,
        reason: entry.catalogId,
      );
    }
    expect(find.byKey(const Key('catalog-others')), findsNothing);
  });
}
