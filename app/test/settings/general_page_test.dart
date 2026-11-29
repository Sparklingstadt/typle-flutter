import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/settings_store.dart';
import 'package:typle_core/typle_core.dart';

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

  testWidgets('ローマ字の対応表が出る', (tester) async {
    await _open(tester);
    for (final kana in [
      ...romajiExamples,
      romajiSyllabicN.kana,
      romajiSmallTsu.kana,
    ]) {
      expect(find.byKey(Key('romaji-$kana')), findsOneWidget, reason: kana);
    }
    expect(
      find.descendant(
        of: find.byKey(const Key('romaji-し')),
        matching: find.text(romajiSpellings('し').join(' · ')),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('かんじ → kanji'), findsOneWidget);
    expect(find.textContaining('maccha'), findsOneWidget);
  });
}
