import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/practice/widgets/target_text.dart';
import 'package:typle/welcome/widgets/typing_demo.dart';
import 'package:typle_core/typle_core.dart';

Future<void> _pump(WidgetTester tester, {bool reduced = false}) =>
    tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: TypingDemo(
            word: Word(display: 'cat', input: 'cat'),
          ),
        ),
      ),
    );

TargetText _target(WidgetTester tester) =>
    tester.widget<TargetText>(find.byType(TargetText));

void main() {
  testWidgets('1 文字を 120ms ごとに打ち、あいだは作り直さない（Swift 版の TypingDemo）', (
    tester,
  ) async {
    await _pump(tester);
    final first = _target(tester);
    // 1 文字の間のうちは、画面を作り直さない（40ms ごとに起きない）。
    await tester.pump(const Duration(milliseconds: 40));
    expect(identical(_target(tester), first), isTrue);
    await tester.pump(const Duration(milliseconds: 79));
    expect(identical(_target(tester), first), isTrue);
    await tester.pump(const Duration(milliseconds: 1));
    expect(identical(_target(tester), first), isFalse);
    final one = _target(tester);
    await tester.pump(const Duration(milliseconds: 119));
    expect(identical(_target(tester), one), isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('打ち終わると 1.2 秒止まり、また最初から打つ', (tester) async {
    await _pump(tester);
    // 3 文字を打ち終わるまで 360ms。
    await tester.pump(const Duration(milliseconds: 360));
    final whole = _target(tester);
    await tester.pump(const Duration(milliseconds: 1199));
    expect(identical(_target(tester), whole), isTrue);
    await tester.pump(const Duration(milliseconds: 1));
    expect(identical(_target(tester), whole), isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('動きを減らす設定では、打ち終わった形で止まり、時計を使わない', (tester) async {
    await _pump(tester, reduced: true);
    final whole = _target(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(identical(_target(tester), whole), isTrue);
  });
}
