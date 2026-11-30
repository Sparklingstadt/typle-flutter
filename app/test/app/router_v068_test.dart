import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/app/router.dart';
import 'package:typle/design/widgets/skeleton.dart';
import 'package:typle/design/widgets/toast.dart';
import 'package:typle/storage/workspace_repository.dart';
import 'package:typle_core/typle_core.dart';

import '../lists/harness.dart';

class _Slow implements WorkspaceRepository {
  _Slow(this.inner, this.gate);

  final WorkspaceRepository inner;
  final Completer<void> gate;

  @override
  int? get revision => inner.revision;

  @override
  Future<WorkspaceDocument> load() async {
    await gate.future;
    return inner.load();
  }

  @override
  Future<WorkspaceDocument> change(
    WorkspaceDocument Function(WorkspaceDocument current) transform,
  ) => inner.change(transform);
}

void main() {
  group('読み込み中の骨組み', () {
    final shapes = {
      '/practice': 'skeleton-practice',
      '/create': 'skeleton-editor',
      '/packs/create': 'skeleton-editor',
      '/words': 'skeleton-generic',
    };
    for (final entry in shapes.entries) {
      testWidgets('${entry.key} は ${entry.value}', (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        final gate = Completer<void>();
        await pumpLists(
          tester,
          path: entry.key,
          wrapRepository: (repo) => _Slow(repo, gate),
        );
        expect(find.byType(LoadingPage), findsOneWidget);
        expect(find.byKey(Key(entry.value)), findsOneWidget);
        gate.complete();
        await tester.pumpAndSettle();
        expect(find.byType(LoadingPage), findsNothing);
      });
    }
  });

  group('新しい道筋', () {
    final cases = {
      '/edit': 'page-packs',
      '/edit?pack=p1': 'page-packs',
      '/words': 'page-words',
      '/words?list=a': 'page-words',
      '/create': 'page-list-editor',
      '/create?pack=p1': 'page-list-editor',
      '/edit/list/a': 'page-list-editor',
      '/packs/create': 'page-pack-editor',
      '/packs/edit/p1': 'page-pack-editor',
      '/packs/catalog': 'page-catalog',
      '/interests': 'page-interests',
    };
    for (final entry in cases.entries) {
      testWidgets('${entry.key} が開く', (tester) async {
        await pumpLists(
          tester,
          lists: [
            makeList('a', 'A', ['x']),
          ],
          path: entry.key,
        );
        expect(location, entry.key);
        expect(find.byKey(Key(entry.value)), findsOneWidget);
      });
    }
  });

  group('旧 /lists からの移り先', () {
    final cases = {
      '/lists': '/edit',
      '/lists?pack=p1': '/edit?pack=p1',
      '/lists/new': '/create',
      '/lists/a': '/edit/list/a',
      '/lists/a/edit': '/edit/list/a',
      // 最終レビュー rest M4：ほかの旧道筋も「ページがない」にせず一覧へ。
      '/lists/a/b/c': '/edit',
      '/lists/': '/edit',
    };
    for (final entry in cases.entries) {
      testWidgets('${entry.key} → ${entry.value}', (tester) async {
        await pumpLists(
          tester,
          lists: [
            makeList('a', 'A', ['x']),
          ],
          path: entry.key,
        );
        expect(location, entry.value);
      });
    }
    test('関係のない道筋は移さない', () {
      expect(oldListsRedirect(Uri.parse('/listsx')), isNull);
      expect(oldListsRedirect(Uri.parse('/records')), isNull);
    });
  });

  group('サイドバー', () {
    testWidgets('Swift 版の NavList と同じ並び（11 項目）', (tester) async {
      await pumpLists(tester, path: '/home');
      final ids = [
        'home',
        'practice',
        'records',
        'rankings',
        'packs',
        'words',
        'create-pack',
        'general',
        'input',
        'interests',
        'devices',
      ];
      final ys = [
        for (final id in ids) tester.getTopLeft(find.byKey(Key('nav-$id'))).dy,
      ];
      expect(ys, [...ys]..sort());
      expect(ys.toSet().length, ids.length);
      for (final text in ['単語パック', '単語一覧', 'パックを作成', '関心']) {
        expect(find.text(text), findsWidgets, reason: text);
      }
    });

    final targets = {
      'packs': '/edit',
      'words': '/words',
      'create-pack': '/packs/create',
      'interests': '/interests',
    };
    for (final entry in targets.entries) {
      testWidgets('nav-${entry.key} で ${entry.value} へ', (tester) async {
        await pumpLists(tester, path: '/home');
        await tester.tap(find.byKey(Key('nav-${entry.key}')));
        await tester.pumpAndSettle();
        expect(location, entry.value);
      });
    }

    testWidgets('/packs/catalog と /create は単語パックの枝にいて、項目を押すと一覧へ戻る', (
      tester,
    ) async {
      await pumpLists(tester, path: '/packs/catalog');
      await tester.tap(find.byKey(const Key('nav-records')));
      await tester.pumpAndSettle();
      expect(location, '/records');
      await tester.tap(find.byKey(const Key('nav-packs')));
      await tester.pumpAndSettle();
      expect(location, '/edit');
    });
  });

  group('サイドバーの強調（枝）', () {
    final selected = {
      '/create': 'packs',
      '/create?pack=p1': 'packs',
      '/packs/catalog': 'packs',
      '/packs/edit/p1': 'packs',
      '/edit/list/a': 'packs',
      '/packs/create': 'create-pack',
      '/words': 'words',
      '/interests': 'interests',
    };
    for (final entry in selected.entries) {
      testWidgets('${entry.key} では nav-${entry.value} だけが選ばれている', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pumpLists(tester, path: entry.key);
        for (final id in [
          'home',
          'practice',
          'packs',
          'words',
          'create-pack',
          'interests',
        ]) {
          final node = tester.getSemantics(find.byKey(Key('nav-$id')));
          expect(
            node.flagsCollection.isSelected == Tristate.isTrue,
            id == entry.value,
            reason: '${entry.key} の nav-$id',
          );
        }
        semantics.dispose();
      });
    }
  });

  testWidgets('トーストはサイドバーも含めた画面の下の中央に出る', (tester) async {
    await pumpLists(tester, path: '/home', width: 1400, height: 900);
    container.read(toastProvider.notifier).show('保存しました');
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.byKey(const Key('toast'))).dx, 700);
    await tester.pump(ToastNotifier.duration);
    await tester.pumpAndSettle();
  });

  testWidgets('トーストは下の安全領域（ホームバー）の上に出る', (tester) async {
    await pumpLists(tester, path: '/home', width: 375, height: 812);
    tester.view.padding = const FakeViewPadding(bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(bottom: 34);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    container.read(toastProvider.notifier).show('保存しました');
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.byKey(const Key('toast'))).dy,
      lessThanOrEqualTo(812 - 34 - 24),
    );
    await tester.pump(ToastNotifier.duration);
    await tester.pumpAndSettle();
  });
}
