import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/app/router.dart';
import 'package:typle/design/widgets/skeleton.dart';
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
      '/edit': 'page-lists',
      '/edit?pack=p1': 'page-lists',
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
      expect(oldListsRedirect(Uri.parse('/lists/a/b/c')), isNull);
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
}
