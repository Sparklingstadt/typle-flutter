import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/widgets/skeleton.dart';
import 'package:typle/l10n/app_localizations.dart';

Future<void> pumpSkeleton(
  WidgetTester tester,
  SkeletonKind kind, {
  double width = 1400,
  bool reduceMotion = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 1000);
  addTearDown(tester.view.reset);
  if (reduceMotion) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('ja'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: LoadingPage(kind: kind)),
    ),
  );
}

double opacityOf(WidgetTester tester) =>
    tester.widget<Opacity>(find.byKey(const Key('skeleton-pulse'))).opacity;

void main() {
  group('形', () {
    for (final kind in SkeletonKind.values) {
      testWidgets('${kind.name} の形が出る', (tester) async {
        await pumpSkeleton(tester, kind);
        expect(find.byKey(Key('skeleton-${kind.name}')), findsOneWidget);
        for (final other in SkeletonKind.values.where((k) => k != kind)) {
          expect(find.byKey(Key('skeleton-${other.name}')), findsNothing);
        }
        expect(find.byType(SkeletonBlock), findsWidgets);
      });
    }

    testWidgets('練習は広いときだけリスト列を持つ', (tester) async {
      await pumpSkeleton(tester, SkeletonKind.practice, width: 1400);
      expect(find.byKey(const Key('skeleton-practice-aside')), findsOneWidget);
      await pumpSkeleton(tester, SkeletonKind.practice, width: 600);
      expect(find.byKey(const Key('skeleton-practice-aside')), findsNothing);
    });

    testWidgets('ホームは週のタイル 4 つ、編集はラベル付き入力 3 つ', (tester) async {
      await pumpSkeleton(tester, SkeletonKind.home);
      expect(find.byKey(const Key('skeleton-tile')), findsNWidgets(4));
      await pumpSkeleton(tester, SkeletonKind.editor);
      expect(find.byKey(const Key('skeleton-field')), findsNWidgets(3));
    });

    test('道筋から形を選ぶ', () {
      expect(SkeletonKind.forPath('/practice'), SkeletonKind.practice);
      expect(SkeletonKind.forPath('/home'), SkeletonKind.home);
      expect(SkeletonKind.forPath('/welcome'), SkeletonKind.home);
      for (final p in [
        '/create',
        '/edit/list/a',
        '/packs/create',
        '/packs/edit/p',
      ]) {
        expect(SkeletonKind.forPath(p), SkeletonKind.editor, reason: p);
      }
      for (final p in ['/edit', '/words', '/records', '/packs/catalog', '/x']) {
        expect(SkeletonKind.forPath(p), SkeletonKind.generic, reason: p);
      }
    });
  });

  group('狭い幅でもはみ出さない', () {
    for (final size in [const Size(375, 812), const Size(320, 568)]) {
      for (final kind in SkeletonKind.values) {
        testWidgets(
          '${kind.name} を ${size.width.toInt()}x${size.height.toInt()} で',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            addTearDown(tester.view.reset);
            await pumpSkeleton(tester, kind, width: size.width);
            // pumpSkeleton は高さを 1000 にするので、ここで合わせ直す。
            tester.view.physicalSize = size;
            await tester.pump();
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });

  group('脈動', () {
    testWidgets('2 秒で 1 → 0.5 → 1', (tester) async {
      await pumpSkeleton(tester, SkeletonKind.generic);
      expect(opacityOf(tester), 1);
      await tester.pump(const Duration(seconds: 1));
      expect(opacityOf(tester), closeTo(0.5, 0.001));
      await tester.pump(const Duration(seconds: 1));
      expect(opacityOf(tester), closeTo(1, 0.001));
    });

    testWidgets('視差効果を減らす設定では止まる', (tester) async {
      await pumpSkeleton(tester, SkeletonKind.generic, reduceMotion: true);
      await tester.pump(const Duration(seconds: 1));
      expect(opacityOf(tester), 1);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  testWidgets('「読み込み中」は 1 回だけ読み上げる', (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await pumpSkeleton(tester, SkeletonKind.practice);
      expect(find.bySemanticsLabel('読み込み中…'), findsOneWidget);
      final node = tester.getSemantics(find.bySemanticsLabel('読み込み中…'));
      expect(node.flagsCollection.isLiveRegion, isTrue);
      // 中の骨組みは読み上げに出さない（子のノードがない）。
      expect(node.childrenCount, 0);
      // パルスのあいだも、ノードもラベルも変わらない（読み上げ直さない）。
      final id = node.id;
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 300));
        final again = tester.getSemantics(find.bySemanticsLabel('読み込み中…'));
        expect(again.id, id);
        expect(again.label, '読み込み中…');
      }
      expect(find.bySemanticsLabel('読み込み中…'), findsOneWidget);
    } finally {
      handle.dispose();
    }
  });
}
