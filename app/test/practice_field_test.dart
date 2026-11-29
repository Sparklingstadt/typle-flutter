import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle_core/typle_core.dart';
import 'package:typle/practice/practice_field.dart';

String judgedFor(String v) => v;

Widget host({
  String judged = '',
  String Function(String)? onCommit,
  VoidCallback? onEscape,
  VoidCallback? onReturn,
}) => MaterialApp(
  home: Scaffold(
    body: PracticeField(
      judged: judged,
      onCommit: onCommit ?? (v) => v,
      onEscape: onEscape ?? () {},
      onReturn: onReturn,
      onComposingChange: (_) {},
    ),
  ),
);

void main() {
  testWidgets('入力は判定に渡る', (tester) async {
    final commits = <String>[];
    await tester.pumpWidget(
      host(
        judged: 'ab',
        onCommit: (v) {
          commits.add(v);
          return judgedFor(v);
        },
      ),
    );
    await tester.enterText(find.byType(TextField), 'abc');
    expect(commits, ['abc']);
  });

  testWidgets('judged が変わらないコミットでは欄が judged に戻る', (tester) async {
    await tester.pumpWidget(host(judged: 'ab', onCommit: (_) => 'ab'));
    await tester.enterText(find.byType(TextField), 'abx');
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'ab',
    );
  });

  testWidgets('貼り付けのような複数文字の増加は判定せず戻す', (tester) async {
    final commits = <String>[];
    await tester.pumpWidget(
      host(
        judged: 'a',
        onCommit: (v) {
          commits.add(v);
          return judgedFor(v);
        },
      ),
    );
    await tester.enterText(find.byType(TextField), 'abcdef');
    await tester.pump();
    expect(commits, isEmpty);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'a',
    );
  });

  testWidgets('変換中は判定しない', (tester) async {
    final commits = <String>[];
    await tester.pumpWidget(
      host(
        onCommit: (v) {
          commits.add(v);
          return judgedFor(v);
        },
      ),
    );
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

  testWidgets('Esc は onEscape、Return は IME の done の1つの経路だけで onReturn', (
    tester,
  ) async {
    var escapes = 0;
    var returns = 0;
    await tester.pumpWidget(
      host(onEscape: () => escapes++, onReturn: () => returns++),
    );
    await tester.showKeyboard(find.byType(TextField));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(escapes, 1);
    // Focus は Enter を扱わない。onReturn は onSubmitted だけから呼ばれる。
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(returns, 0);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(returns, 1);
  });

  testWidgets('ソフトキーボードの Return は onReturn を 1 回呼び、フォーカスを保つ', (tester) async {
    var returns = 0;
    await tester.pumpWidget(host(onReturn: () => returns++));
    await tester.showKeyboard(find.byType(TextField));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(returns, 1);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      true,
    );
  });

  testWidgets('onReturn が null でもソフトキーボードの Return でフォーカスを保つ', (tester) async {
    await tester.pumpWidget(host());
    await tester.showKeyboard(find.byType(TextField));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      true,
    );
  });

  // Focus に Enter の処理を足し直すと、実機で二重に呼ばれる。それを防ぐ。
  testWidgets('実機の Return のあとに action が来ても onReturn は 1 回', (tester) async {
    var returns = 0;
    await tester.pumpWidget(host(onReturn: () => returns++));
    await tester.showKeyboard(find.byType(TextField));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(returns, 1);
  });

  testWidgets('変換中の done は onReturn を呼ばない', (tester) async {
    var returns = 0;
    await tester.pumpWidget(host(onReturn: () => returns++));
    await tester.showKeyboard(find.byType(TextField));
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'か',
        selection: TextSelection.collapsed(offset: 1),
        composing: TextRange(start: 0, end: 1),
      ),
    );
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(returns, 0);
  });

  testWidgets('変換中に wordKey が変わったら judged が同じでも欄を戻し、前の文字を判定に渡さない', (
    tester,
  ) async {
    final commits = <String>[];
    final composing = <bool>[];
    Widget build(String key) => MaterialApp(
      home: Scaffold(
        body: PracticeField(
          judged: '',
          wordKey: key,
          onCommit: (v) {
            commits.add(v);
            return v;
          },
          onEscape: () {},
          onComposingChange: composing.add,
        ),
      ),
    );
    await tester.pumpWidget(build('a'));
    await tester.showKeyboard(find.byType(TextField));
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'かな',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 0, end: 2),
      ),
    );
    await tester.pump();
    await tester.pumpWidget(build('b'));
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    expect(controller.text, '');
    expect(controller.value.composing.isCollapsed, true);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'かな',
        selection: TextSelection.collapsed(offset: 2),
      ),
    );
    await tester.pump();
    expect(commits, isEmpty);
    expect(controller.text, '');
    expect(composing.last, false);
  });

  group('捨てた変換が戻ってきても新しい語に判定しない', () {
    late List<String> commits;
    Future<TextEditingController> setUpReset(
      WidgetTester tester,
      String composingText,
    ) async {
      commits = [];
      Widget build(String key) => MaterialApp(
        home: Scaffold(
          body: PracticeField(
            judged: '',
            wordKey: key,
            onCommit: (v) {
              commits.add(v);
              return v;
            },
            onEscape: () {},
            onComposingChange: (_) {},
          ),
        ),
      );
      await tester.pumpWidget(build('a'));
      await tester.showKeyboard(find.byType(TextField));
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: composingText,
          selection: TextSelection.collapsed(offset: composingText.length),
          composing: TextRange(start: 0, end: composingText.length),
        ),
      );
      await tester.pump();
      await tester.pumpWidget(build('b'));
      return tester.widget<TextField>(find.byType(TextField)).controller!;
    }

    testWidgets('1文字をそのまま確定してきても判定しない', (tester) async {
      final controller = await setUpReset(tester, 'か');
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'か',
          selection: TextSelection.collapsed(offset: 1),
        ),
      );
      await tester.pump();
      expect(commits, isEmpty);
      expect(controller.text, '');
    });

    testWidgets('変換を送り直してから確定しても判定しない', (tester) async {
      final controller = await setUpReset(tester, 'かな');
      const composing = TextEditingValue(
        text: 'かな',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 0, end: 2),
      );
      tester.testTextInput.updateEditingValue(composing);
      await tester.pump();
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'かな',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      await tester.pump();
      expect(commits, isEmpty);
      expect(controller.text, '');
    });

    testWidgets('戻したあとの新しい1文字は普通に判定する', (tester) async {
      await setUpReset(tester, 'か');
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'x',
          selection: TextSelection.collapsed(offset: 1),
        ),
      );
      await tester.pump();
      expect(commits, ['x']);
    });

    testWidgets('窓のあとに同じ文字を打ち直したら普通に判定する', (tester) async {
      await setUpReset(tester, 'か');
      await tester.pump(const Duration(milliseconds: 400));
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'か',
          selection: TextSelection.collapsed(offset: 1),
          composing: TextRange(start: 0, end: 1),
        ),
      );
      await tester.pump();
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'か',
          selection: TextSelection.collapsed(offset: 1),
        ),
      );
      await tester.pump();
      expect(commits, ['か']);
    });

    testWidgets('待ちの途中で欄が外されても例外にならない', (tester) async {
      await setUpReset(tester, 'か');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('wordKey が同じなら変換中の更新で欄を戻さない', (tester) async {
    Widget build() => MaterialApp(
      home: Scaffold(
        body: PracticeField(
          judged: '',
          wordKey: 'a',
          onCommit: (v) => v,
          onEscape: () {},
          onComposingChange: (_) {},
        ),
      ),
    );
    await tester.pumpWidget(build());
    await tester.showKeyboard(find.byType(TextField));
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'か',
        selection: TextSelection.collapsed(offset: 1),
        composing: TextRange(start: 0, end: 1),
      ),
    );
    await tester.pump();
    await tester.pumpWidget(build());
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    expect(controller.text, 'か');
  });

  testWidgets('wordKey と judged が同時に変わっても欄を戻すのは1回', (tester) async {
    final composing = <bool>[];
    Widget build(String key, String judged) => MaterialApp(
      home: Scaffold(
        body: PracticeField(
          judged: judged,
          wordKey: key,
          onCommit: (v) => v,
          onEscape: () {},
          onComposingChange: composing.add,
        ),
      ),
    );
    await tester.pumpWidget(build('a', 'x'));
    await tester.showKeyboard(find.byType(TextField));
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'xか',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 1, end: 2),
      ),
    );
    await tester.pump();
    composing.clear();
    await tester.pumpWidget(build('b', ''));
    await tester.pump();
    expect(composing, [false]);
  });

  testWidgets('変換中に親が judged を変えたら欄を戻し、古い入力を新しい語に渡さない', (tester) async {
    final commits = <String>[];
    final composing = <bool>[];
    Widget build(String judged) => MaterialApp(
      home: Scaffold(
        body: PracticeField(
          judged: judged,
          onCommit: (v) {
            commits.add(v);
            return v;
          },
          onEscape: () {},
          onComposingChange: composing.add,
        ),
      ),
    );
    await tester.pumpWidget(build('あ'));
    await tester.showKeyboard(find.byType(TextField));
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'あか',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 1, end: 2),
      ),
    );
    await tester.pump();
    await tester.pumpWidget(build(''));
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    expect(controller.text, '');
    expect(controller.value.composing.isCollapsed, true);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'あか',
        selection: TextSelection.collapsed(offset: 2),
      ),
    );
    await tester.pump();
    expect(commits, isEmpty);
    expect(controller.text, '');
    expect(composing.last, false);
  });

  testWidgets('allowInputMethod のときだけ候補を有効にし、自動修正は止めたまま', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PracticeField(
            judged: '',
            allowInputMethod: true,
            onCommit: (v) => v,
            onEscape: () {},
            onComposingChange: (_) {},
          ),
        ),
      ),
    );
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.enableSuggestions, true);
    expect(field.autocorrect, false);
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

  testWidgets('judged が変わらないとき欄は同期で戻る', (tester) async {
    await tester.pumpWidget(host(judged: 'ab', onCommit: (_) => 'ab'));
    await tester.enterText(find.byType(TextField), 'abx');
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'ab',
    );
  });

  testWidgets('変換中の Esc と Return は渡さず、握りつぶさない', (tester) async {
    var escapes = 0;
    var returns = 0;
    final reached = <LogicalKeyboardKey>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Focus(
            canRequestFocus: false,
            onKeyEvent: (node, event) {
              if (event is KeyDownEvent) reached.add(event.logicalKey);
              return KeyEventResult.ignored;
            },
            child: PracticeField(
              judged: '',
              onCommit: (v) => v,
              onEscape: () => escapes++,
              onReturn: () => returns++,
              onComposingChange: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.showKeyboard(find.byType(TextField));
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'か',
        selection: TextSelection.collapsed(offset: 1),
        composing: TextRange(start: 0, end: 1),
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(escapes, 0);
    expect(returns, 0);
    expect(reached, [LogicalKeyboardKey.escape, LogicalKeyboardKey.enter]);
  });

  testWidgets('フレームの間に2つの更新が来ても英語の文字を落とさない', (tester) async {
    await tester.pumpWidget(
      _Typing(
        words: const [Word(display: 'abcd', input: 'abcd')],
      ),
    );
    await tester.showKeyboard(find.byType(TextField));
    for (final text in ['a', 'ab', 'abc']) {
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        ),
      );
    }
    final state = _Typing.last!;
    expect(state.session.input, 'abc');
    expect(state.session.mistakes, 0);
  });

  testWidgets('フレームの間に2つの更新が来てもローマ字のキーを落とさない', (tester) async {
    await tester.pumpWidget(
      _Typing(
        words: const [Word(display: 'し', input: 'しあ')],
      ),
    );
    await tester.showKeyboard(find.byType(TextField));
    for (final key in ['s', 'h', 'i']) {
      final text = _Typing.last!.session.input + key;
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        ),
      );
    }
    final state = _Typing.last!;
    expect(state.session.input, 'し');
    expect(state.session.mistakes, 0);
  });
}

class _Typing extends StatefulWidget {
  final List<Word> words;
  const _Typing({required this.words});
  static _TypingState? last;
  @override
  State<_Typing> createState() => _TypingState();
}

class _TypingState extends State<_Typing> {
  TypingSession session = const TypingSession();

  @override
  Widget build(BuildContext context) {
    _Typing.last = this;
    return MaterialApp(
      home: Scaffold(
        body: PracticeField(
          judged: session.input,
          onCommit: (v) {
            setState(() => session = typeInput(session, widget.words, v, 1));
            return session.input;
          },
          onEscape: () {},
          onComposingChange: (_) {},
        ),
      ),
    );
  }
}
