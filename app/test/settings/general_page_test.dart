import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/settings_store.dart';

import '../lists/harness.dart';

Future<void> _open(
  WidgetTester tester, {
  Map<String, Object> prefs = const {'typle-r:language': 'ja'},
}) => pumpLists(tester, lists: const [], prefs: prefs, path: '/general');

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

  testWidgets('「関心から公式パックを追加」はなくなり、関心の画面へはサイドバーから行く', (tester) async {
    await _open(tester);
    expect(find.byKey(const Key('settings-packs-open')), findsNothing);
    expect(find.text('関心から公式パックを追加'), findsNothing);
    expect(find.text('公式パック'), findsNothing);
    final link = find.byKey(const Key('nav-interests'));
    expect(link, findsOneWidget);
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(location, '/interests');
    expect(find.byKey(const Key('interest-chip-language')), findsOneWidget);
  });
}
