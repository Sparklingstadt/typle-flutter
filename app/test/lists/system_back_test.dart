import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle_core/typle_core.dart';

import 'harness.dart';

// 計画7 最終レビュー（lists）I1：Android の戻るボタン（システムの戻る）。単語パックの枝で一覧の上に積まれて
// いない画面（`/create`・`/packs/edit/<id>`・`/packs/catalog`）も、`/edit/list/<id>` と同じく一覧へ戻る。
// 変更があれば先に確かめる。

WordPack _pack(String id, String name) =>
    WordPack(id: id, name: name, createdAt: '2026-01-01T00:00:00.000Z');

Library get _own => Library(
  packs: [_pack('p1', 'English Basics'), _pack('p2', 'Kotlin')],
  lists: [
    makeList('l1', 'Greetings', ['hello']).copyWith(packId: 'p1'),
    makeList('l2', 'Numbers', ['one']).copyWith(packId: 'p1'),
    makeList('l3', 'Keywords', ['fun']).copyWith(packId: 'p2'),
  ],
);

Library get _withFollowed {
  final entry = officialPacks().first;
  return followPack(
    _own,
    catalogId: entry.catalogId,
    ids: followIds(entry, packId: 'f1'),
  );
}

/// システムの戻るを押す。アプリが閉じる（`SystemNavigator.pop`）なら true。
Future<bool> _back(WidgetTester tester) async {
  var exited = false;
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'SystemNavigator.pop') {
        exited = true;
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  return exited;
}

Future<void> _enter(WidgetTester tester, String key, String text) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.enterText(find.byKey(Key(key)), text);
  await tester.pumpAndSettle();
}

Finder get _discard => find.text('破棄して移動');
Finder get _keep => find.text('編集を続ける');

void main() {
  testWidgets('/edit/list/<id>：変更がなければ一覧へ戻る', (tester) async {
    await pumpLists(tester, library: _own, path: '/edit/list/l1');
    expect(await _back(tester), isFalse);
    expect(location, '/edit');
  });

  group('/create', () {
    testWidgets('変更がなければ、アプリを閉じずに一覧へ戻る', (tester) async {
      await pumpLists(tester, library: _own, path: '/create?pack=p1');
      expect(await _back(tester), isFalse);
      expect(location, '/edit');
    });

    testWidgets('変更があれば確かめ、続けるならそのまま、破棄すれば一覧へ', (tester) async {
      await pumpLists(tester, library: _own, path: '/create?pack=p1');
      await _enter(tester, 'name-field', 'Animals');
      expect(await _back(tester), isFalse);
      expect(_discard, findsOneWidget);
      await tester.tap(_keep);
      await tester.pumpAndSettle();
      expect(location, '/create?pack=p1');
      expect(find.text('Animals'), findsOneWidget);

      expect(await _back(tester), isFalse);
      await tester.tap(_discard);
      await tester.pumpAndSettle();
      expect(location, '/edit');
      expect(savedLists.map((l) => l.name), isNot(contains('Animals')));
    });
  });

  group('/packs/edit/<id>', () {
    testWidgets('変更がなければ、そのパックを開いた一覧へ戻る', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/edit/p1');
      expect(await _back(tester), isFalse);
      expect(location, '/edit?pack=p1');
    });

    testWidgets('変更があれば確かめてから戻る', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/edit/p1');
      await _enter(tester, 'pack-name', 'Renamed');
      expect(await _back(tester), isFalse);
      expect(_discard, findsOneWidget);
      await tester.tap(_keep);
      await tester.pumpAndSettle();
      expect(location, '/packs/edit/p1');

      expect(await _back(tester), isFalse);
      await tester.tap(_discard);
      await tester.pumpAndSettle();
      expect(location, '/edit?pack=p1');
    });

    testWidgets('フォロー中のパックの案内からも戻る', (tester) async {
      await pumpLists(tester, library: _withFollowed, path: '/packs/edit/f1');
      expect(await _back(tester), isFalse);
      expect(location, '/edit?pack=f1');
    });

    testWidgets('消えたパックの案内からも戻る', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/edit/gone');
      expect(await _back(tester), isFalse);
      expect(location, startsWith('/edit'));
    });
  });

  testWidgets('/packs/catalog：一覧へ戻る', (tester) async {
    await pumpLists(tester, library: _own, path: '/packs/catalog');
    expect(await _back(tester), isFalse);
    expect(location, '/edit');
  });

  // `/packs/create` はサイドバーの行き先（自分の枝の根）なので、ホームや記録と同じく、変更がなければ戻るは
  // システムに渡す。変更があれば確かめ、破棄すれば「キャンセル」と同じく一覧へ（Swift の leave()）。
  group('/packs/create（サイドバーの行き先）', () {
    testWidgets('変更がなければ、ほかのサイドバーの画面と同じくシステムに渡す', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/create');
      expect(await _back(tester), isTrue);
      expect(location, '/packs/create');
    });

    testWidgets('変更があれば確かめ、破棄すれば一覧へ', (tester) async {
      await pumpLists(tester, library: _own, path: '/packs/create');
      await tester.ensureVisible(find.byKey(const Key('choose-l3')));
      await tester.tap(find.byKey(const Key('choose-l3')));
      await tester.pumpAndSettle();
      expect(await _back(tester), isFalse);
      await tester.tap(_discard);
      await tester.pumpAndSettle();
      expect(location, '/edit');
    });
  });

  // 最終レビュー lists M4・rest M1：ページの中のリンクで単語パックの枝を離れても、サイドバーの「単語パック」は
  // いつも一覧を開く（Swift のサイドバーの .edit）。
  testWidgets('公式パック →「関心を変える」→ サイドバーの単語パックで、一覧が開く', (tester) async {
    await pumpLists(tester, library: _own, path: '/packs/catalog');
    final link = find.byKey(const Key('catalog-change-interests'));
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(location, '/interests');
    await tester.tap(find.byKey(const Key('nav-packs')));
    await tester.pumpAndSettle();
    expect(location, '/edit');
  });
}
