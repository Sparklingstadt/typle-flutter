import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:typle/app/bootstrap.dart';
import 'package:typle/design/widgets/typle_button.dart';
import 'package:typle/storage/memory_workspace_repository.dart';

/// 初回起動（ツアー → 公式パックを追加 → ローマ字で練習）を、実機・シミュレーターで通す。
/// Swift 版の `WelcomeTourTests` と同じ流れ。
Future<void> _launch(WidgetTester tester) async {
  // 見出しの打ち出しの動きを止める（widget test と同じ）。
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  SharedPreferences.setMockInitialValues({'typle-r:language': 'ja'});
  final prefs = await SharedPreferences.getInstance();
  final app = await bootstrap(
    repository: MemoryWorkspaceRepository(revision: 0),
    prefs: prefs,
  );
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// 練習の欄は2文字以上の増加を拒むので、1文字ずつ入れる。
Future<void> _typeChars(WidgetTester tester, String text) async {
  for (final ch in text.split('')) {
    final state = tester.state<EditableTextState>(find.byType(EditableText));
    final current = state.textEditingValue.text;
    final next = current + ch;
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      ),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ツアーで日本語のパックを足し、練習でかなをローマ字で打つ', (tester) async {
    final semantics = tester.ensureSemantics();
    await _launch(tester);

    expect(find.bySemanticsLabel('何を打てるようになりたい？'), findsOneWidget);
    expect(
      tester
          .widget<TypleButton>(find.byKey(const Key('welcome-next')))
          .onPressed,
      isNull,
    );
    await _tap(tester, 'interest-language/ja');
    expect(find.text('日本語：ローマ字入力の基礎'), findsOneWidget);
    await _tap(tester, 'welcome-next');

    expect(find.bySemanticsLabel('この1つから始めよう'), findsOneWidget);
    await _tap(tester, 'welcome-add');

    expect(find.bySemanticsLabel('準備ができました'), findsOneWidget);
    await _tap(tester, 'welcome-start');

    final field = find.byType(EditableText);
    expect(field, findsOneWidget);
    expect(find.bySemanticsLabel('ローマ字 inu'), findsOneWidget);
    await tester.showKeyboard(field);
    await _typeChars(tester, 'q');
    expect(find.textContaining('文字目'), findsOneWidget);
    // 手引きのつづりで語を打ち切ると（犬 → inu）、次の語（猫 → neko）の手引きに移る。
    await _typeChars(tester, 'in');
    await _typeChars(tester, 'u');
    expect(find.bySemanticsLabel('ローマ字 neko'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('あとで：ホームに入口の案内と練習の見本が出る', (tester) async {
    await _launch(tester);
    await _tap(tester, 'welcome-later');
    expect(find.text('はじめての方へ'), findsOneWidget);
    expect(find.text('練習を続けると、ここに練習の状況が表示されます'), findsOneWidget);
  });
}
