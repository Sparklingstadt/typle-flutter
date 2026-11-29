import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/practice/practice_field.dart';

Widget host({
  String judged = '',
  void Function(String)? onCommit,
  VoidCallback? onEscape,
  VoidCallback? onReturn,
}) => MaterialApp(
  home: Scaffold(
    body: PracticeField(
      judged: judged,
      onCommit: onCommit ?? (_) {},
      onEscape: onEscape ?? () {},
      onReturn: onReturn,
      onComposingChange: (_) {},
    ),
  ),
);

void main() {
  testWidgets('入力は判定に渡る', (tester) async {
    final commits = <String>[];
    await tester.pumpWidget(host(judged: 'ab', onCommit: commits.add));
    await tester.enterText(find.byType(TextField), 'abc');
    expect(commits, ['abc']);
  });

  testWidgets('judged が変わらないコミットでは欄が judged に戻る', (tester) async {
    await tester.pumpWidget(host(judged: 'ab'));
    await tester.enterText(find.byType(TextField), 'abx');
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'ab');
  });

  testWidgets('貼り付けのような複数文字の増加は判定せず戻す', (tester) async {
    final commits = <String>[];
    await tester.pumpWidget(host(judged: 'a', onCommit: commits.add));
    await tester.enterText(find.byType(TextField), 'abcdef');
    await tester.pump();
    expect(commits, isEmpty);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'a');
  });

  testWidgets('変換中は判定しない', (tester) async {
    final commits = <String>[];
    await tester.pumpWidget(host(onCommit: commits.add));
    await tester.showKeyboard(find.byType(TextField));
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'か',
        selection: TextSelection.collapsed(offset: 1),
        composing: TextRange(start: 0, end: 1),
      ),
    );
    await tester.pump();
    expect(commits, isEmpty);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '蚊',
        selection: TextSelection.collapsed(offset: 1),
      ),
    );
    await tester.pump();
    expect(commits, ['蚊']);
  });

  testWidgets('Esc で onEscape、Return で onReturn', (tester) async {
    var escapes = 0;
    var returns = 0;
    await tester.pumpWidget(
      host(onEscape: () => escapes++, onReturn: () => returns++),
    );
    await tester.showKeyboard(find.byType(TextField));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(escapes, 1);
    expect(returns, 1);
  });

  testWidgets('自動修正・候補・選択・メニューを止めている', (tester) async {
    await tester.pumpWidget(host());
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.autocorrect, false);
    expect(field.enableSuggestions, false);
    expect(field.smartDashesType, SmartDashesType.disabled);
    expect(field.smartQuotesType, SmartQuotesType.disabled);
    expect(field.textCapitalization, TextCapitalization.none);
    expect(field.enableInteractiveSelection, false);
    expect(field.contextMenuBuilder, isNotNull);
  });
}
