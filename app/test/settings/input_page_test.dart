import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/state/providers.dart';
import 'package:typle_core/typle_core.dart';

import '../lists/harness.dart';

Future<void> _open(
  WidgetTester tester, {
  Map<String, Object> prefs = const {'typle-r:language': 'ja'},
}) => pumpLists(tester, lists: const [], prefs: prefs, path: '/input');

void main() {
  testWidgets('2つのスイッチが出て、切り替えると保存される', (tester) async {
    await _open(tester);
    expect(find.byKey(const Key('page-input')), findsOneWidget);
    expect(find.text('特殊文字の簡易入力'), findsOneWidget);
    expect(find.text('大文字・小文字を区別しない'), findsWidgets);
    expect(container.read(settingsProvider).simpleSpecialInput, isFalse);
    await tester.tap(find.byKey(const Key('input-simple-special')));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).simpleSpecialInput, isTrue);
    expect(container.read(typingOptionsProvider).ignoreAccents, isTrue);
    await tester.tap(find.byKey(const Key('input-ignore-case')));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).ignoreCase, isTrue);
    expect(container.read(typingOptionsProvider).ignoreCase, isTrue);
    await tester.tap(find.byKey(const Key('input-ignore-case')));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).ignoreCase, isFalse);
  });

  testWidgets('保存してあるスイッチの値が出る', (tester) async {
    await _open(
      tester,
      prefs: const {
        'typle-r:language': 'ja',
        'typle-r:simple-special-input': true,
      },
    );
    expect(
      tester
          .widget<Switch>(
            find.descendant(
              of: find.byKey(const Key('input-simple-special')),
              matching: find.byType(Switch),
            ),
          )
          .value,
      isTrue,
    );
    expect(
      tester
          .widget<Switch>(
            find.descendant(
              of: find.byKey(const Key('input-ignore-case')),
              matching: find.byType(Switch),
            ),
          )
          .value,
      isFalse,
    );
  });

  testWidgets('簡易入力の対応表：ラテン文字・ß・¿・キリル文字 33 字', (tester) async {
    await _open(tester);
    expect(find.text('簡易入力の対応表'), findsOneWidget);
    expect(find.byKey(const Key('simple-latin-e')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('simple-latin-e')),
        matching: find.text('è é ê ë ē ĕ ė ę ě'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('simple-other-ß')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('simple-other-ß')),
        matching: find.text('ss'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('simple-other-¿')),
        matching: find.text('?'),
      ),
      findsOneWidget,
    );
    final cyrillic = 'абвгдеёжзийклмнопрстуфхцчшщъыьэюя'.split('');
    expect(cyrillic, hasLength(33));
    for (final ch in cyrillic) {
      expect(
        find.byKey(Key('simple-cyrillic-$ch')),
        findsOneWidget,
        reason: ch,
      );
    }
    expect(
      find.descendant(
        of: find.byKey(const Key('simple-cyrillic-ш')),
        matching: find.text('sh'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Á → A'), findsOneWidget);
  });

  testWidgets('ラテン文字の対応表：すべての基底の行と、基底のない文字は入れない', (tester) async {
    await _open(tester);
    const rows = {
      'a': 'à á â ã ä å ā ă ą ǎ',
      'c': 'ç ć ĉ ċ č',
      'd': 'ď',
      'e': 'è é ê ë ē ĕ ė ę ě',
      'g': 'ĝ ğ ġ ģ',
      'h': 'ĥ',
      'i': 'ì í î ï ĩ ī ĭ į',
      'j': 'ĵ',
      'k': 'ķ',
      'l': 'ĺ ļ ľ',
      'n': 'ń ņ ň ñ',
      'o': 'ò ó ô õ ö ō ŏ ő ǒ',
      'r': 'ŕ ŗ ř',
      's': 'ś ŝ ş š ș',
      't': 'ţ ť ț',
      'u': 'ù ú û ü ũ ū ŭ ů ű ų ǔ',
      'w': 'ŵ',
      'y': 'ý ÿ ŷ',
      'z': 'ź ż ž',
    };
    for (final e in rows.entries) {
      final row = find.byKey(Key('simple-latin-${e.key}'));
      expect(row, findsOneWidget, reason: e.key);
      expect(
        find.descendant(of: row, matching: find.text(e.value)),
        findsOneWidget,
        reason: e.key,
      );
      expect(
        find.descendant(of: row, matching: find.text(e.key)),
        findsOneWidget,
        reason: e.key,
      );
    }
    final latinRows = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('simple-latin-'),
    );
    expect(latinRows, findsNWidgets(rows.length));
    for (final bare in ['ł', 'ø', 'đ', 'ı']) {
      expect(find.textContaining(bare), findsNothing, reason: bare);
    }
  });

  testWidgets('スイッチの行は、オン・オフを読み上げに伝え、押すと切り替わる', (tester) async {
    await _open(tester);
    final handle = tester.ensureSemantics();
    final row = find.byKey(const Key('input-ignore-case'));
    expect(
      tester.getSemantics(row),
      isSemantics(
        label: '大文字・小文字を区別しない',
        hasToggledState: true,
        isToggled: false,
        hasTapAction: true,
      ),
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(row),
      isSemantics(
        label: '大文字・小文字を区別しない',
        hasToggledState: true,
        isToggled: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('かなのローマ字の対応表', (tester) async {
    await _open(tester);
    for (final kana in [
      ...romajiExamples,
      romajiSyllabicN.kana,
      romajiSmallTsu.kana,
    ]) {
      expect(find.byKey(Key('romaji-$kana')), findsOneWidget, reason: kana);
    }
    for (final s in romajiSpellings('し')) {
      expect(
        find.descendant(
          of: find.byKey(const Key('romaji-し')),
          matching: find.text(s),
        ),
        findsOneWidget,
        reason: s,
      );
    }
    expect(find.textContaining('かんじ → kanji'), findsOneWidget);
    expect(find.textContaining('maccha'), findsOneWidget);
  });

  testWidgets('サイドバーの設定の節に「入力」があり、押すと開く。読み込み前でも開ける', (tester) async {
    await pumpLists(tester, lists: const [], path: '/general');
    await tester.tap(find.byKey(const Key('nav-input')));
    await tester.pumpAndSettle();
    expect(location, '/input');
    expect(find.byKey(const Key('page-input')), findsOneWidget);
  });
}
