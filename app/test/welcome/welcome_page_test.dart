import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/widgets/typle_button.dart';
import 'package:typle/practice/practice_controller.dart';
import 'package:typle/practice/widgets/target_text.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/settings_store.dart';
import 'package:typle/welcome/widgets/key_toggle.dart';
import 'package:typle/welcome/widgets/step_dots.dart';
import 'package:typle/welcome/widgets/typed_heading.dart';
import 'package:typle_core/typle_core.dart';

import '../lists/harness.dart';

const _enId = 'pack-english-basic-words';
const _zhId = 'pack-chinese-basics';

OfficialPack _pack(String catalogId) =>
    officialPacks().firstWhere((p) => p.catalogId == catalogId);

Future<void> _open(
  WidgetTester tester, {
  int revision = 0,
  List<WordList>? lists,
  double width = 1400,
  double height = 1000,
  Object? failNextWriteWith,
  SettingsStore Function(SharedPreferences prefs)? settingsStore,
}) => pumpLists(
  tester,
  lists: lists ?? const [],
  // 何も保存していない端末は、スターターパックをフォローした状態で始まる。
  library: lists == null ? startingLibrary() : null,
  revision: revision,
  path: '/welcome',
  width: width,
  height: height,
  failNextWriteWith: failNextWriteWith,
  settingsStore: settingsStore,
);

/// ツアーを閉じた印の保存を数え、[gate] が終わるまで待たせる。[error] があれば投げる。
class _DismissStore extends SettingsStore {
  _DismissStore(super.prefs);

  var dismisses = 0;
  Completer<void>? gate;
  Object? error;

  @override
  Future<void> dismissWelcome() async {
    dismisses++;
    await gate?.future;
    final e = error;
    if (e != null) {
      error = null;
      throw e;
    }
    await super.dismissWelcome();
  }
}

Future<void> _pickInterest(WidgetTester tester, String id) async {
  final finder = find.byKey(Key('interest-$id'));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

void _reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  testWidgets('上の帯と「あとで」は安全領域（状態バーやノッチ）の内側に出る', (tester) async {
    _reduceMotion(tester);
    const inset = FakeViewPadding(top: 59, left: 59, right: 59, bottom: 34);
    tester.view.padding = inset;
    tester.view.viewPadding = inset;
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await _open(tester);
    await _pickInterest(tester, 'language/en');
    final later = tester.getTopLeft(find.byKey(const Key('welcome-later')));
    expect(later.dy, greaterThanOrEqualTo(59));
    expect(
      tester.getTopLeft(find.byType(StepDots)).dx,
      greaterThanOrEqualTo(59),
    );
    expect(
      tester.getTopRight(find.byKey(const Key('welcome-later'))).dx,
      lessThanOrEqualTo(1400 - 59),
    );
  });

  testWidgets('ステップ1：関心を選ぶと入門パックと最初の単語が右に出る', (tester) async {
    _reduceMotion(tester);
    await _open(tester);
    expect(find.byKey(const Key('page-welcome')), findsOneWidget);
    expect(find.byKey(const Key('pack-card-$_enId')), findsNothing);
    await _pickInterest(tester, 'language/en');
    final entry = _pack(_enId);
    final card = find.byKey(const Key('pack-card-$_enId'));
    expect(card, findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.text(entry.pack.name)),
      findsOneWidget,
    );
    final sample = entry.lists.first.words
        .take(3)
        .map((w) => w.display)
        .join(' · ');
    expect(
      find.descendant(of: card, matching: find.text(sample)),
      findsOneWidget,
    );
    // 選ぶと「次へ」が押せる。外すと押せない。
    expect(
      tester
          .widget<TypleButton>(find.byKey(const Key('welcome-next')))
          .onPressed,
      isNotNull,
    );
    await _pickInterest(tester, 'language/en');
    expect(
      tester
          .widget<TypleButton>(find.byKey(const Key('welcome-next')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('ステップ2→3：チェック済みで始まり、追加するで保存してステップ3へ。練習を始めるで依頼を出す', (
    tester,
  ) async {
    _reduceMotion(tester);
    await _open(tester);
    await _pickInterest(tester, 'language/en');
    await _pickInterest(tester, 'language/zh');
    await _tap(tester, 'welcome-next');
    // どちらもチェック済み。
    expect(find.byKey(const Key('pack-toggle-$_enId')), findsOneWidget);
    expect(find.byKey(const Key('welcome-add')), findsOneWidget);
    // 中国語のチェックを外してから追加する。
    await _tap(tester, 'pack-toggle-$_zhId');
    await _tap(tester, 'welcome-add');

    final en = _pack(_enId);
    // 初めのパックを入れ替えて、選んだパックのフォローだけになる。
    expect(savedOrigins, [for (final l in en.lists) l.id]);
    // 初めてのツアーは選んだ関心も保存する。
    expect(container.read(workspaceProvider).value!.interests, [
      'language',
      'language/zh',
      'language/en',
    ]);
    expect(container.read(settingsProvider).welcomeDismissed, isTrue);
    expect(find.byKey(const Key('welcome-start')), findsOneWidget);
    expect(find.byKey(const Key('welcome-add')), findsNothing);

    await _tap(tester, 'welcome-start');
    expect(container.read(practiceProvider).listId, savedLists.first.id);
    expect(savedLists.first.origin?.listId, en.lists.first.id);
    expect(location, '/practice');
  });

  testWidgets('あとで：印を付け、何も足さず（入門のリストのまま）/home へ', (tester) async {
    await _open(tester);
    final before = savedLists.map((l) => l.id).toList();
    expect(before, isNotEmpty);
    await _tap(tester, 'welcome-later');
    expect(container.read(settingsProvider).welcomeDismissed, isTrue);
    expect(savedLists.map((l) => l.id).toList(), before);
    expect(location, '/home');
  });

  testWidgets('あとでを続けて押しても、閉じた印の保存は 1 回', (tester) async {
    _reduceMotion(tester);
    late _DismissStore store;
    await _open(
      tester,
      settingsStore: (prefs) =>
          store = _DismissStore(prefs)..gate = Completer<void>(),
    );
    await _pickInterest(tester, 'language/en');
    await tester.tap(find.byKey(const Key('welcome-later')));
    await tester.pump();
    await tester.tap(
      find.byKey(const Key('welcome-later')),
      warnIfMissed: false,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(store.dismisses, 1);
    store.gate!.complete();
    await tester.pumpAndSettle();
    expect(location, '/home');
    expect(store.dismisses, 1);
  });

  testWidgets('閉じた印を保存できなければ、ツアーのまま失敗を出し、もう一度押せる', (tester) async {
    _reduceMotion(tester);
    late _DismissStore store;
    await _open(
      tester,
      settingsStore: (prefs) =>
          store = _DismissStore(prefs)..error = Exception('disk'),
    );
    await _pickInterest(tester, 'language/en');
    await _tap(tester, 'welcome-later');
    expect(tester.takeException(), isNull);
    expect(location, '/welcome');
    expect(find.byKey(const Key('welcome-status')), findsOneWidget);
    await _tap(tester, 'welcome-later');
    expect(store.dismisses, 2);
    expect(location, '/home');
  });

  group('キー', () {
    testWidgets('Esc で「あとで」', (tester) async {
      await _open(tester);
      await _key(tester, LogicalKeyboardKey.escape);
      expect(container.read(settingsProvider).welcomeDismissed, isTrue);
      expect(location, '/home');
    });

    testWidgets('Return は主ボタン、1〜9 でチェック、← で関心に戻る', (tester) async {
      _reduceMotion(tester);
      await _open(tester);
      // 何も選んでいないときの Return は何もしない。
      await _key(tester, LogicalKeyboardKey.enter);
      expect(find.byKey(const Key('welcome-add')), findsNothing);
      await _pickInterest(tester, 'language/en');
      await _pickInterest(tester, 'language/zh');
      await _key(tester, LogicalKeyboardKey.enter);
      expect(find.byKey(const Key('welcome-add')), findsOneWidget);

      bool on(String id) =>
          tester.widget<KeyToggle>(find.byKey(Key('pack-toggle-$id'))).checked;
      expect(on(_enId), isTrue);
      expect(on(_zhId), isTrue);
      // 順は選択肢の順（language/zh が先）。
      await _key(tester, LogicalKeyboardKey.digit1);
      expect(on(_zhId), isFalse);
      expect(on(_enId), isTrue);
      await _key(tester, LogicalKeyboardKey.digit2);
      expect(on(_enId), isFalse);
      await _key(tester, LogicalKeyboardKey.digit1);
      await _key(tester, LogicalKeyboardKey.digit9); // 範囲外は何もしない
      expect(on(_zhId), isTrue);
      // 文字でなくキーで読む：日本語入力で全角の「２」が来ても、テンキーでも同じ。
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2, character: '２');
      await tester.pumpAndSettle();
      expect(on(_enId), isTrue);
      await _key(tester, LogicalKeyboardKey.numpad2);
      expect(on(_enId), isFalse);

      // ← で関心に戻ると、残るパックのチェックは保たれる。
      await _key(tester, LogicalKeyboardKey.arrowLeft);
      expect(find.byKey(const Key('welcome-next')), findsOneWidget);
      await _key(tester, LogicalKeyboardKey.enter);
      expect(on(_zhId), isTrue);
      expect(on(_enId), isFalse);

      // Return で追加してステップ3へ、もう一度 Return で練習へ。
      await _key(tester, LogicalKeyboardKey.enter);
      expect(find.byKey(const Key('welcome-start')), findsOneWidget);
      await _key(tester, LogicalKeyboardKey.enter);
      expect(location, '/practice');
      final zh = savedLists.firstWhere(
        (l) => l.origin?.listId == _pack(_zhId).lists.first.id,
      );
      expect(container.read(practiceProvider).listId, zh.id);
    });

    testWidgets('Tab で関心のキーに届き、Space で選び、Return で進める', (tester) async {
      _reduceMotion(tester);
      await _open(tester);
      const chip = Key('interest-language/zh');
      bool focused() {
        final inner = find
            .descendant(
              of: find.byKey(chip),
              matching: find.byType(MouseRegion),
            )
            .first;
        return Focus.of(tester.element(inner)).hasFocus;
      }

      var tabs = 0;
      while (!focused() && tabs < 8) {
        await _key(tester, LogicalKeyboardKey.tab);
        tabs++;
      }
      expect(focused(), isTrue);
      expect(tester.widget<KeyToggle>(find.byKey(chip)).checked, isFalse);
      await _key(tester, LogicalKeyboardKey.space);
      expect(tester.widget<KeyToggle>(find.byKey(chip)).checked, isTrue);
      // 選んだキーにフォーカスがあっても、Return は主ボタン。
      expect(focused(), isTrue);
      await _key(tester, LogicalKeyboardKey.enter);
      expect(find.byKey(const Key('welcome-add')), findsOneWidget);
      expect(find.byKey(const Key('pack-toggle-$_zhId')), findsOneWidget);
    });

    testWidgets('関心を変えて戻ると、残るパックのチェックは保ち、新しいパックはチェック済み、外したパックは消える', (
      tester,
    ) async {
      _reduceMotion(tester);
      const koId = 'pack-korean-basics';
      const frId = 'pack-french-basics';
      await _open(tester);
      for (final id in ['language/zh', 'language/ko', 'language/en']) {
        await _pickInterest(tester, id);
      }
      await _key(tester, LogicalKeyboardKey.enter);
      bool on(String id) =>
          tester.widget<KeyToggle>(find.byKey(Key('pack-toggle-$id'))).checked;
      expect([on(_zhId), on(koId), on(_enId)], [true, true, true]);
      // 順は zh, ko, en。ko のチェックを外す。
      await _key(tester, LogicalKeyboardKey.digit2);
      expect([on(_zhId), on(koId), on(_enId)], [true, false, true]);

      await _key(tester, LogicalKeyboardKey.arrowLeft);
      await _pickInterest(tester, 'language/en'); // 外す
      await _pickInterest(tester, 'language/fr'); // 足す
      await _key(tester, LogicalKeyboardKey.enter);

      expect(find.byKey(const Key('pack-toggle-$_enId')), findsNothing);
      expect(find.byKey(const Key('pack-card-$_enId')), findsNothing);
      expect(on(_zhId), isTrue); // 残って、チェックのまま
      expect(on(koId), isFalse); // 残って、外したまま
      expect(on(frId), isTrue); // 新しく出て、チェック済み
    });

    testWidgets('ステップ3では Esc は何もしない', (tester) async {
      _reduceMotion(tester);
      await _open(tester);
      await _pickInterest(tester, 'language/en');
      await _tap(tester, 'welcome-next');
      await _tap(tester, 'welcome-add');
      await _key(tester, LogicalKeyboardKey.escape);
      expect(location, '/welcome');
      expect(find.byKey(const Key('welcome-start')), findsOneWidget);
    });
  });

  group('動きを減らす', () {
    testWidgets('見出しは最初から全部、入力の見本は打ち終わった形で止まる', (tester) async {
      _reduceMotion(tester);
      await _open(tester);
      final heading = tester.widget<TypedHeading>(find.byType(TypedHeading));
      expect(find.bySemanticsLabel(heading.text), findsOneWidget);
      expect(
        tester
            .widget<RichText>(
              find
                  .descendant(
                    of: find.byType(TypedHeading),
                    matching: find.byType(RichText),
                  )
                  .first,
            )
            .text
            .toPlainText(),
        '${heading.text}▏',
      );
      await _pickInterest(tester, 'language/en');
      await _tap(tester, 'welcome-next');
      await _tap(tester, 'welcome-add');
      TargetText demo() => tester.widget<TargetText>(find.byType(TargetText));
      expect(demo().comparison.states, everyElement(CharacterState.done));
      await tester.pump(const Duration(seconds: 5));
      expect(demo().comparison.states, everyElement(CharacterState.done));
    });

    testWidgets('動きがあるときは見出しが打たれていき、見本は繰り返す', (tester) async {
      await _open(tester);
      String hidden() {
        final rich = tester.widget<RichText>(
          find
              .descendant(
                of: find.byType(TypedHeading),
                matching: find.byType(RichText),
              )
              .first,
        );
        final buffer = StringBuffer();
        rich.text.visitChildren((span) {
          if (span is TextSpan && span.style?.color == Colors.transparent) {
            buffer.write(span.text);
          }
          return true;
        });
        return buffer.toString();
      }

      // 打っている途中は、残りが透明で並んでいる。
      expect(hidden(), isNotEmpty);
      await tester.pump(const Duration(seconds: 2));
      expect(hidden(), isEmpty);
    });

    testWidgets('見出しは 1 文字ずつ進み、打ち終わると止まる', (tester) async {
      // 長い見出しは全体で 1 秒：1 文字 10ms。
      final text = List.filled(100, 'あ').join();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: TypedHeading(text: text)),
        ),
      );
      int shown() {
        final rich = tester.widget<RichText>(
          find
              .descendant(
                of: find.byType(TypedHeading),
                matching: find.byType(RichText),
              )
              .first,
        );
        var count = 0;
        rich.text.visitChildren((span) {
          if (span is TextSpan &&
              span.text != null &&
              span.text != '▏' &&
              span.style?.color != Colors.transparent) {
            count += span.text!.runes.length;
          }
          return true;
        });
        return count;
      }

      expect(shown(), 1);
      for (var n = 2; n <= 100; n++) {
        await tester.pump(const Duration(milliseconds: 10));
        expect(shown(), n);
      }
      // 打ち終わったら、時計は残らない。
      await tester.pump(const Duration(seconds: 1));
      expect(shown(), 100);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });

  testWidgets('保存後に開いて足すと、今のリストが残る', (tester) async {
    _reduceMotion(tester);
    final mine = makeList('mine', 'わたしの', ['a', 'b']);
    await _open(tester, revision: 3, lists: [mine]);
    await _pickInterest(tester, 'language/en');
    await _tap(tester, 'welcome-next');
    expect(find.text('選んだパックのリストを、単語リストに追加します。'), findsOneWidget);
    await _tap(tester, 'welcome-add');
    // 保存で revision が上がっても、開いたときの判断のまま。
    expect(savedLists.first.id, 'mine');
    expect(savedOrigins, containsAll(_pack(_enId).lists.map((l) => l.id)));
    // 保存のある人のツアーは関心を変えない。
    expect(
      container.read(workspaceProvider).value!.interests,
      defaultInterests,
    );
    expect(find.byKey(const Key('welcome-start')), findsOneWidget);
  });

  testWidgets('保存に失敗したらステップ2のまま、失敗を出す', (tester) async {
    _reduceMotion(tester);
    await _open(
      tester,
      failNextWriteWith: const TypleError('localWriteFailed'),
    );
    await _pickInterest(tester, 'language/en');
    await _tap(tester, 'welcome-next');
    await _tap(tester, 'welcome-add');
    expect(find.byKey(const Key('welcome-add')), findsOneWidget);
    expect(find.byKey(const Key('welcome-status')), findsOneWidget);
    expect(container.read(settingsProvider).welcomeDismissed, isFalse);
    expect(savedLists.length, starterPacks().expand((p) => p.lists).length);
  });

  testWidgets('狭い幅（375×812）では右側が下に積まれ、あふれない', (tester) async {
    _reduceMotion(tester);
    await _open(tester, width: 375, height: 812);
    await _pickInterest(tester, 'language/en');
    final panel = tester.getTopLeft(find.byKey(const Key('welcome-panel')));
    final chip = tester.getTopLeft(
      find.byKey(const Key('interest-language/en')),
    );
    expect(panel.dy, greaterThan(chip.dy));
    await _tap(tester, 'welcome-next');
    await _tap(tester, 'welcome-add');
    expect(tester.takeException(), isNull);
  });
}
