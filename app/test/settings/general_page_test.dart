import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/widgets/typle_button.dart';
import 'package:typle/storage/workspace_repository.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/settings_store.dart';
import 'package:typle_core/typle_core.dart';

import '../lists/harness.dart';

Future<void> _open(
  WidgetTester tester, {
  Map<String, Object> prefs = const {'typle-r:language': 'ja'},
}) => pumpLists(tester, lists: const [], prefs: prefs, path: '/general');

/// 読み込みを [gate] が終わるまで待たせる。
class _SlowRepository implements WorkspaceRepository {
  _SlowRepository(this.inner, this.gate);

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

// push で重ねた画面は currentConfiguration.uri には出ないので、いちばん上の一致を見る。
String _top() =>
    router.routerDelegate.currentConfiguration.last.matchedLocation;

void main() {
  testWidgets('表示言語を切り替えると、その場で文言が変わり保存される', (tester) async {
    await _open(tester);
    expect(find.byKey(const Key('page-general')), findsOneWidget);
    expect(find.text('表示言語'), findsOneWidget);
    await tester.tap(find.byKey(const Key('language-en')));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).language, AppLanguage.en);
    expect(find.text('Display language'), findsOneWidget);
    expect(find.text('表示言語'), findsNothing);
    await tester.tap(find.byKey(const Key('language-ja')));
    await tester.pumpAndSettle();
    expect(find.text('表示言語'), findsOneWidget);
  });

  testWidgets('使用中の言語に印が付く', (tester) async {
    await _open(tester);
    expect(
      find.descendant(
        of: find.byKey(const Key('language-ja')),
        matching: find.text('使用中'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('language-en')),
        matching: find.text('使用中'),
      ),
      findsNothing,
    );
  });

  testWidgets('外観を切り替えると設定が変わり、アプリの外観も変わる', (tester) async {
    await _open(tester);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );
    await tester.tap(find.byKey(const Key('appearance-dark')));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).appearance, Appearance.dark);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    await tester.tap(find.byKey(const Key('appearance-light')));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).appearance, Appearance.light);
    await tester.tap(find.byKey(const Key('appearance-system')));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).appearance, Appearance.system);
  });

  testWidgets('ローマ字の対応表は入力の画面へ移った', (tester) async {
    await _open(tester);
    expect(find.byKey(const Key('romaji-し')), findsNothing);
    expect(find.text('日本語のローマ字入力'), findsNothing);
  });

  testWidgets('関心から公式パックを追加：/welcome が開き、保存後なので既存のリストを残して後ろに足す', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final mine = makeList('mine', 'じぶんのリスト', ['ねこ', 'いぬ']);
    await pumpLists(
      tester,
      lists: [mine],
      prefs: const {'typle-r:language': 'ja'},
      path: '/general',
    );
    final entry = find.byKey(const Key('settings-packs-open'));
    expect(find.text('公式パック'), findsOneWidget);
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    // ツアーは外側の画面。ホーム・練習ではないので移されない。
    expect(_top(), '/welcome');
    expect(find.byKey(const Key('page-welcome')), findsOneWidget);

    Future<void> tap(String key) async {
      final f = find.byKey(Key(key));
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap('interest-language/en');
    await tap('welcome-next');
    await tap('welcome-add');
    final pack = officialPacks().firstWhere(
      (p) => p.catalogId == 'pack-english-basic-words',
    );
    expect(savedLists.first.id, 'mine');
    // 選んだパックはフォローとして後ろに入る（リストの id は `<pack id>:<list id>`）。
    expect(savedOrigins, [null, for (final l in pack.lists) l.id]);
  });

  testWidgets('一般から開いたツアーは、戻る操作で一般に戻る（アプリを閉じない）', (tester) async {
    await pumpLists(tester, lists: [], path: '/general');
    final entry = find.byKey(const Key('settings-packs-open'));
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(_top(), '/welcome');
    expect(router.canPop(), isTrue);
    router.pop();
    await tester.pumpAndSettle();
    expect(_top(), '/general');
    expect(find.byKey(const Key('page-welcome')), findsNothing);
  });

  testWidgets('読み込みが終わるまで「公式パック」は押せない', (tester) async {
    // 読み込み中のスケルトンは脈動し続けるので、止めて落ち着かせる。
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final gate = Completer<void>();
    await pumpLists(
      tester,
      lists: [],
      path: '/general',
      wrapRepository: (repo) => _SlowRepository(repo, gate),
    );
    final entry = find.byKey(const Key('settings-packs-open'));
    expect(container.read(workspaceProvider).value, isNull);
    expect(tester.widget<TypleButton>(entry).onPressed, isNull);
    gate.complete();
    await tester.pumpAndSettle();
    expect(container.read(workspaceProvider).value, isNotNull);
    expect(tester.widget<TypleButton>(entry).onPressed, isNotNull);
  });
}
