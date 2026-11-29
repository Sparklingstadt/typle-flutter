import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:typle/design/widgets/typle_button.dart';
import 'package:typle/l10n/app_localizations.dart';
import 'package:typle/platform/handwriting_recognizer.dart';
import 'package:typle/practice/practice_controller.dart';
import 'package:typle/practice/widgets/writing_canvas.dart';
import 'package:typle/practice/widgets/writing_field.dart';
import 'package:typle/practice/widgets/writing_practice.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/memory_workspace_repository.dart';
import 'package:typle/storage/settings_store.dart';
import 'package:typle_core/typle_core.dart';

class FakeRecognizer implements HandwritingRecognizer {
  bool ready = true;
  Completer<bool>? readyCompleter;
  final recognized = <List<InkStroke>>[];
  final pending = <Completer<List<String>>>[];
  final preparing = <Completer<void>>[];

  @override
  Future<bool> isModelReady(WritingLanguage language) =>
      readyCompleter?.future ?? Future.value(ready);

  @override
  Future<void> prepareModel(WritingLanguage language) {
    final c = Completer<void>();
    preparing.add(c);
    return c.future;
  }

  @override
  Future<List<String>> recognize(
    List<InkStroke> strokes, {
    required WritingLanguage language,
    required Size area,
  }) {
    recognized.add(List.of(strokes));
    final c = Completer<List<String>>();
    pending.add(c);
    return c.future;
  }
}

WordList makeList(List<Word> words) => WordList(
  id: 'a',
  name: 'List a',
  words: words,
  createdAt: '2026-01-01T00:00:00.000Z',
);

List<Word> plain(List<String> inputs) => [
  for (final i in inputs) Word(display: i, input: i, annotation: ''),
];

late ProviderContainer container;
late FakeRecognizer recognizer;
late WordList list;
var nowMs = 1000;
var restarts = 0;
final focusChanges = <bool>[];
final unavailable = <bool>[];

PracticeState state() => container.read(practiceProvider);
PracticeController ctl() => container.read(practiceProvider.notifier);

Widget host(WritingMethod method) => UncontrolledProviderScope(
  container: container,
  child: MaterialApp(
    locale: const Locale('ja'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: SingleChildScrollView(
        child: WritingPractice(
          list: list,
          method: method,
          onRestart: () => restarts++,
          onFocusChange: focusChanges.add,
          onCanvasUnavailable: unavailable.add,
        ),
      ),
    ),
  ),
);

Future<void> pumpWriting(
  WidgetTester tester, {
  List<Word>? words,
  WritingMethod method = WritingMethod.canvas,
  bool ready = true,
  Completer<bool>? readyCompleter,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1000, 1000);
  addTearDown(tester.view.reset);
  nowMs = 1000;
  restarts = 0;
  focusChanges.clear();
  unavailable.clear();
  list = makeList(words ?? plain(['one', 'one', 'one']));
  recognizer = FakeRecognizer()
    ..ready = ready
    ..readyCompleter = readyCompleter;
  SharedPreferences.setMockInitialValues({});
  final store = SettingsStore(await SharedPreferences.getInstance());
  container = ProviderContainer(
    overrides: [
      workspaceRepositoryProvider.overrideWithValue(
        MemoryWorkspaceRepository(
          document: WorkspaceDocument.fromLists([list], devices: const []),
        ),
      ),
      settingsStoreProvider.overrideWithValue(store),
      defaultDeviceNameProvider.overrideWithValue('Default'),
      handwritingRecognizerProvider.overrideWithValue(recognizer),
      clockProvider.overrideWithValue(
        () => DateTime.fromMillisecondsSinceEpoch(nowMs),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.runAsync(() => container.read(workspaceProvider.future));
  ctl().select('a', mode: PracticeMode.writing, language: WritingLanguage.en);
  await tester.pumpWidget(host(method));
  await tester.pump();
}

/// 欄の上に 1 画引く。
Future<void> draw(WidgetTester tester, {double dx = 0}) async {
  final origin = tester.getTopLeft(find.byType(WritingCanvas));
  final g = await tester.startGesture(origin + Offset(40 + dx, 40));
  await g.moveBy(const Offset(10, 10));
  await g.moveBy(const Offset(10, 0));
  await g.up();
  await tester.pump();
}

List<InkStroke> canvasStrokes(WidgetTester tester) =>
    tester.widget<WritingCanvas>(find.byType(WritingCanvas)).strokes;

TypleButton button(WidgetTester tester, String key) =>
    tester.widget<TypleButton>(find.byKey(Key(key)));

Future<void> answer(
  WidgetTester tester,
  List<String> candidates, {
  int? at,
}) async {
  (at == null ? recognizer.pending.last : recognizer.pending[at]).complete(
    candidates,
  );
  // 結果の続きが動く分と、それで変わった画面を描く分。
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('見本の語：注釈と表示が出て、Semantics は copyThis', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpWriting(
      tester,
      words: const [Word(display: '漢字', input: 'かんじ', annotation: 'kanji')],
    );
    expect(find.text('kanji'), findsOneWidget);
    expect(find.text('漢字'), findsOneWidget);
    expect(find.bySemanticsLabel('書き写す単語：漢字'), findsOneWidget);
    expect(
      find.text('見本を書き写してください。手を止めると読み取り、合っていれば次の単語に進みます。'),
      findsOneWidget,
    );
    semantics.dispose();
  });

  group('黙った読み取り', () {
    testWidgets('離して 0.8 秒で 1 回読み、合えば次へ進み線が消える', (tester) async {
      await pumpWriting(tester);
      await draw(tester);
      expect(state().session.startedAt, 1000);
      expect(canvasStrokes(tester), hasLength(1));
      await tester.pump(const Duration(milliseconds: 799));
      expect(recognizer.recognized, isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      expect(recognizer.recognized, hasLength(1));
      expect(recognizer.recognized.single, hasLength(1));
      await answer(tester, ['one']);
      expect(state().session.index, 1);
      expect(canvasStrokes(tester), isEmpty);
      expect(state().session.mistakes, 0);
    });

    testWidgets('合わない候補では何も数えない', (tester) async {
      await pumpWriting(tester);
      await draw(tester);
      await tester.pump(const Duration(milliseconds: 800));
      await answer(tester, ['wrong']);
      expect(state().session.index, 0);
      expect(state().session.mistakes, 0);
      expect(state().writingFeedback, isNull);
      expect(canvasStrokes(tester), hasLength(1));
    });

    testWidgets('黙った読み取りは最後の線を書き終えた時刻で判定する', (tester) async {
      await pumpWriting(tester, words: plain(['one']));
      nowMs = 2000;
      await draw(tester);
      nowMs = 9000;
      await tester.pump(const Duration(milliseconds: 800));
      await answer(tester, ['one']);
      expect(state().session.finishedAt, 2000);
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    });

    testWidgets('止めたあとに届いた黙った読み取りは、止まっていた時間を数えない', (tester) async {
      await pumpWriting(tester, words: plain(['one', 'one']));
      nowMs = 2000;
      await draw(tester);
      nowMs = 3000;
      ctl().pause(now: 3000);
      nowMs = 90000;
      await tester.pump(const Duration(milliseconds: 800));
      await answer(tester, ['one']);
      expect(state().session.index, 1);
      expect(state().session.pausedAt, 3000);
      expect(elapsedTime(state().session, 90000), 1000);
    });

    testWidgets('0.8 秒より前に書き足すと待ちはやり直し', (tester) async {
      await pumpWriting(tester);
      await draw(tester);
      await tester.pump(const Duration(milliseconds: 500));
      await draw(tester, dx: 30);
      await tester.pump(const Duration(milliseconds: 500));
      expect(recognizer.recognized, isEmpty);
      await tester.pump(const Duration(milliseconds: 300));
      expect(recognizer.recognized, hasLength(1));
      expect(recognizer.recognized.single, hasLength(2));
    });
  });

  group('古い結果では進まない', () {
    Future<void> reading(WidgetTester tester) async {
      await pumpWriting(tester);
      await draw(tester);
      await tester.pump(const Duration(milliseconds: 800));
      expect(recognizer.pending, hasLength(1));
    }

    testWidgets('書き足す', (tester) async {
      await reading(tester);
      await draw(tester, dx: 30);
      await answer(tester, ['one'], at: 0);
      expect(state().session.index, 0);
      await tester.pump(const Duration(milliseconds: 800));
      expect(recognizer.pending, hasLength(2));
    });

    testWidgets('1画戻す', (tester) async {
      await reading(tester);
      await tester.tap(find.byKey(const Key('writingUndo')));
      await tester.pump();
      expect(canvasStrokes(tester), isEmpty);
      await answer(tester, ['one'], at: 0);
      expect(state().session.index, 0);
    });

    testWidgets('消す', (tester) async {
      await reading(tester);
      await tester.tap(find.byKey(const Key('writingClear')));
      await tester.pump();
      expect(canvasStrokes(tester), isEmpty);
      await answer(tester, ['one'], at: 0);
      expect(state().session.index, 0);
    });

    testWidgets('飛ばす', (tester) async {
      await reading(tester);
      await tester.tap(find.byKey(const Key('writingSkip')));
      await tester.pump();
      expect(state().session.index, 1);
      await answer(tester, ['one'], at: 0);
      expect(state().session.index, 1);
    });

    testWidgets('やり直す', (tester) async {
      await reading(tester);
      ctl().restart(mode: PracticeMode.writing);
      await tester.pump();
      expect(canvasStrokes(tester), isEmpty);
      await answer(tester, ['one'], at: 0);
      expect(state().session.index, 0);
      expect(state().session.startedAt, isNull);
    });
  });

  group('判定', () {
    testWidgets('ボタンですぐ読み、合わなければ読めた文字が出てミスが 1 つ', (tester) async {
      await pumpWriting(tester);
      await draw(tester);
      await tester.tap(find.byKey(const Key('writingCheck')));
      await tester.pump();
      expect(recognizer.recognized, hasLength(1));
      await answer(tester, ['wrong']);
      expect(state().session.mistakes, 1);
      expect(find.text('「wrong」と読めました'), findsOneWidget);
      expect(
        tester.widget<WritingCanvas>(find.byType(WritingCanvas)).error,
        isTrue,
      );
      // 同じ線のままもう一度：読まず、数えない。
      await tester.tap(find.byKey(const Key('writingCheck')));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(recognizer.recognized, hasLength(1));
      expect(state().session.mistakes, 1);
      // 待っていた黙った読み取りは判定で止まっている。
      await tester.pump(const Duration(seconds: 1));
      expect(recognizer.recognized, hasLength(1));
    });

    testWidgets('判定を続けて 2 回押しても、読むのもミスも 1 回', (tester) async {
      await pumpWriting(tester);
      await draw(tester);
      await tester.tap(find.byKey(const Key('writingCheck')));
      await tester.tap(find.byKey(const Key('writingCheck')));
      await tester.pump();
      expect(recognizer.recognized, hasLength(1));
      await answer(tester, ['wrong']);
      expect(state().session.mistakes, 1);
    });

    testWidgets('Return で判定し、何も読めなければ読み取れませんでした', (tester) async {
      await pumpWriting(tester);
      await draw(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(recognizer.recognized, hasLength(1));
      await answer(tester, []);
      expect(find.text('読み取れませんでした'), findsOneWidget);
      expect(state().session.mistakes, 0);
    });

    testWidgets('合えば判定でも次へ進む', (tester) async {
      await pumpWriting(tester);
      await draw(tester);
      await tester.tap(find.byKey(const Key('writingCheck')));
      await tester.pump();
      await answer(tester, ['one']);
      expect(state().session.index, 1);
      expect(canvasStrokes(tester), isEmpty);
    });

    testWidgets('線がないときの判定は読まずに読み取れませんでした', (tester) async {
      await pumpWriting(tester);
      await tester.tap(find.byKey(const Key('writingCheck')));
      await tester.pump();
      expect(recognizer.recognized, isEmpty);
      expect(state().writingFeedback, const WritingUnreadable());
      expect(find.text('読み取れませんでした'), findsOneWidget);
    });
  });

  group('ボタン', () {
    testWidgets('1画戻す・消すは線がないと押せない', (tester) async {
      await pumpWriting(tester);
      expect(button(tester, 'writingUndo').onPressed, isNull);
      expect(button(tester, 'writingClear').onPressed, isNull);
      await draw(tester);
      await draw(tester, dx: 30);
      expect(button(tester, 'writingUndo').onPressed, isNotNull);
      expect(button(tester, 'writingClear').onPressed, isNotNull);
      await tester.tap(find.byKey(const Key('writingUndo')));
      await tester.pump();
      expect(canvasStrokes(tester), hasLength(1));
      // 線が残れば、また待ってから読む。
      await tester.pump(const Duration(milliseconds: 800));
      expect(recognizer.recognized, hasLength(1));
      expect(recognizer.recognized.single, hasLength(1));
    });

    testWidgets('飛ばすで次の語に進み、ミスが 1 つ', (tester) async {
      await pumpWriting(tester);
      await tester.tap(find.byKey(const Key('writingSkip')));
      await tester.pump();
      expect(state().session.index, 1);
      expect(state().session.mistakes, 1);
    });
  });

  group('モデル', () {
    testWidgets('読み込み中は小さな進み表示', (tester) async {
      final c = Completer<bool>();
      await pumpWriting(tester, readyCompleter: c);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(WritingCanvas), findsNothing);
      c.complete(true);
      await tester.pump();
      await tester.pump();
      expect(find.byType(WritingCanvas), findsOneWidget);
    });

    testWidgets('モデルがなければ案内とボタン、押すと進み表示、終われば欄', (tester) async {
      await pumpWriting(tester, ready: false);
      expect(find.byType(WritingCanvas), findsNothing);
      expect(find.text('モデルをダウンロード'), findsOneWidget);
      await tester.tap(find.byKey(const Key('writingModelDownload')));
      await tester.pump();
      expect(recognizer.preparing, hasLength(1));
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        isNull,
      );
      recognizer.ready = true;
      recognizer.preparing.single.complete();
      await tester.pump();
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(WritingCanvas), findsOneWidget);
      expect(unavailable, isEmpty);
    });

    testWidgets('入れたあと、入ったと確かめ終えるまでダウンロード中のまま（案内とボタンを一瞬も出さない）', (tester) async {
      await pumpWriting(tester, ready: false);
      await tester.tap(find.byKey(const Key('writingModelDownload')));
      await tester.pump();
      final check = Completer<bool>();
      recognizer.readyCompleter = check;
      recognizer.preparing.single.complete();
      for (var i = 0; i < 3; i++) {
        await tester.pump();
        expect(find.byKey(const Key('writingModelDownload')), findsNothing);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
      }
      check.complete(true);
      await tester.pump();
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(WritingCanvas), findsOneWidget);
    });

    testWidgets('書いている途中で OS の手書き入力に替えても落ちず、古い線は読まない', (tester) async {
      await pumpWriting(tester);
      final g = await tester.startGesture(
        tester.getTopLeft(find.byType(WritingCanvas)) + const Offset(40, 40),
      );
      await g.moveBy(const Offset(10, 10));
      await tester.pump();
      await tester.pumpWidget(host(WritingMethod.system));
      await g.up();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(find.byType(WritingCanvas), findsNothing);
      expect(recognizer.recognized, isEmpty);
    });

    testWidgets('マウスでボタンを押したあとも Return で判定する', (tester) async {
      await pumpWriting(tester);
      await draw(tester);
      await draw(tester, dx: 30);
      await tester.tap(
        find.byKey(const Key('writingUndo')),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(recognizer.recognized, hasLength(1));
    });

    testWidgets('案内が出ているあいだは判定も飛ばすも押せず、時計も動かない', (tester) async {
      await pumpWriting(tester, ready: false);
      expect(find.byType(WritingCanvas), findsNothing);
      expect(button(tester, 'writingCheck').onPressed, isNull);
      expect(button(tester, 'writingSkip').onPressed, isNull);
      await tester.tap(
        find.byKey(const Key('writingSkip')),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(state().session.mistakes, 0);
      expect(state().started, isFalse);
      recognizer.ready = true;
      await tester.tap(find.byKey(const Key('writingModelDownload')));
      await tester.pump();
      recognizer.preparing.single.complete();
      await tester.pump();
      await tester.pump();
      expect(find.byType(WritingCanvas), findsOneWidget);
      expect(button(tester, 'writingCheck').onPressed, isNotNull);
      expect(button(tester, 'writingSkip').onPressed, isNotNull);
    });

    testWidgets('ダウンロードが Error で終わっても進み表示が消え、理由と再試行が出る', (tester) async {
      await pumpWriting(tester, ready: false);
      await tester.tap(find.byKey(const Key('writingModelDownload')));
      await tester.pump();
      recognizer.preparing.single.completeError(StateError('boom'));
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(WritingField), findsOneWidget);
      expect(find.byKey(const Key('writingModelRetry')), findsOneWidget);
      expect(unavailable, [true]);
    });

    testWidgets('入れられなければ理由と OS の手書き入力、再試行で戻る', (tester) async {
      await pumpWriting(tester, ready: false);
      await tester.tap(find.byKey(const Key('writingModelDownload')));
      await tester.pump();
      recognizer.preparing.single.completeError(
        const TypleError('writingModelUnavailable'),
      );
      await tester.pump();
      expect(find.byType(WritingCanvas), findsNothing);
      expect(find.byType(WritingField), findsOneWidget);
      expect(
        find.text('手書きのモデルをダウンロードできませんでした。ネットワークの接続と空き容量を確認してください。'),
        findsOneWidget,
      );
      expect(unavailable, [true]);
      await tester.tap(find.byKey(const Key('writingModelRetry')));
      await tester.pump();
      expect(recognizer.preparing, hasLength(2));
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      recognizer.ready = true;
      recognizer.preparing.last.complete();
      await tester.pump();
      await tester.pump();
      expect(find.byType(WritingCanvas), findsOneWidget);
      expect(find.byType(WritingField), findsNothing);
      expect(unavailable, [true, false]);
    });
  });

  group('モデルの状態は言語ごと', () {
    Future<void> switchTo(WidgetTester tester, WritingLanguage language) async {
      ctl().select('a', mode: PracticeMode.writing, language: language);
      await tester.pump();
      await tester.pump();
    }

    testWidgets('失敗した言語から替えるとキャンバスに戻り、親に知らせ直す', (tester) async {
      await pumpWriting(tester, ready: false);
      await tester.tap(find.byKey(const Key('writingModelDownload')));
      await tester.pump();
      recognizer.preparing.single.completeError(
        const TypleError('writingModelUnavailable'),
      );
      await tester.pump();
      expect(unavailable, [true]);
      recognizer.ready = true;
      await switchTo(tester, WritingLanguage.ko);
      expect(find.byType(WritingCanvas), findsOneWidget);
      expect(find.byType(WritingField), findsNothing);
      expect(unavailable, [true, false]);
      // 戻れば、その言語の失敗のまま。
      await switchTo(tester, WritingLanguage.en);
      expect(find.byType(WritingField), findsOneWidget);
      expect(unavailable, [true, false, true]);
    });

    testWidgets('ダウンロード中に替えると、古い言語の失敗は今の言語に響かない', (tester) async {
      await pumpWriting(tester, ready: false);
      await tester.tap(find.byKey(const Key('writingModelDownload')));
      await tester.pump();
      recognizer.ready = true;
      await switchTo(tester, WritingLanguage.ko);
      expect(find.byType(WritingCanvas), findsOneWidget);
      await draw(tester);
      recognizer.preparing.single.completeError(
        const TypleError('writingModelUnavailable'),
      );
      await tester.pump();
      expect(canvasStrokes(tester), hasLength(1));
      expect(find.byType(WritingField), findsNothing);
      expect(unavailable, isEmpty);
      // 失敗した言語に戻ると、OS の手書き入力と理由が出る。
      await switchTo(tester, WritingLanguage.en);
      expect(find.byType(WritingField), findsOneWidget);
      expect(find.byKey(const Key('writingModelRetry')), findsOneWidget);
      expect(unavailable, [true]);
    });
  });

  group('Return と焦点のあるボタン', () {
    Future<void> focusButton(WidgetTester tester, String text) async {
      Focus.of(tester.element(find.text(text))).requestFocus();
      await tester.pump();
    }

    testWidgets('焦点のある「モデルをダウンロード」の Enter はダウンロード', (tester) async {
      await pumpWriting(tester, ready: false);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(state().writingFeedback, isNull);
      await focusButton(tester, 'モデルをダウンロード');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(recognizer.preparing, hasLength(1));
      expect(state().writingFeedback, isNull);
      expect(find.text('読み取れませんでした'), findsNothing);
      // ダウンロード中の Return でも判定しない。
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(state().writingFeedback, isNull);
    });

    testWidgets('焦点のある「モデルをダウンロード」の Space もダウンロード', (tester) async {
      await pumpWriting(tester, ready: false);
      await focusButton(tester, 'モデルをダウンロード');
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(recognizer.preparing, hasLength(1));
      expect(state().writingFeedback, isNull);
    });

    testWidgets('読み込み中の Return は判定しない', (tester) async {
      final c = Completer<bool>();
      await pumpWriting(tester, readyCompleter: c);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(state().writingFeedback, isNull);
      c.complete(true);
      await tester.pump();
    });

    testWidgets('キャンバスで焦点のある「1画戻す」の Enter・Space はそのボタン', (tester) async {
      await pumpWriting(tester);
      await draw(tester);
      await draw(tester, dx: 30);
      await focusButton(tester, '1画戻す');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(canvasStrokes(tester), hasLength(1));
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(canvasStrokes(tester), isEmpty);
      expect(recognizer.recognized, isEmpty);
      expect(state().writingFeedback, isNull);
      // 欄に書けば、また Return で判定できる。
      await draw(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(recognizer.recognized, hasLength(1));
    });
  });

  group('OS の手書き入力', () {
    Future<void> system(WidgetTester tester) async {
      await pumpWriting(tester, method: WritingMethod.system);
      expect(find.byType(WritingCanvas), findsNothing);
      expect(find.byKey(const Key('writingUndo')), findsNothing);
      await tester.tap(find.byType(TextField));
      await tester.pump();
    }

    testWidgets('欄はペン入力を受け、文字が変わるたび黙って判定する', (tester) async {
      await system(tester);
      expect(focusChanges, [true]);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.stylusHandwritingEnabled, isTrue);
      expect(field.autocorrect, isFalse);
      expect(field.enableSuggestions, isTrue);
      await tester.enterText(find.byType(TextField), 'on');
      await tester.pump();
      expect(state().session.startedAt, 1000);
      expect(state().session.index, 0);
      expect(state().session.mistakes, 0);
      await tester.enterText(find.byType(TextField), 'one');
      await tester.pump();
      expect(state().session.index, 1);
      // 次の語では欄が空になる。
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
    });

    testWidgets('Return で判定する', (tester) async {
      await system(tester);
      await tester.enterText(find.byType(TextField), 'xx');
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(state().session.mistakes, 1);
      expect(find.text('「xx」と読めました'), findsOneWidget);
    });

    testWidgets('変換中は判定せず、Return と Esc は入力方式に渡す', (tester) async {
      await system(tester);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'one',
          selection: TextSelection.collapsed(offset: 3),
          composing: TextRange(start: 0, end: 3),
        ),
      );
      await tester.pump();
      expect(state().composing, isTrue);
      expect(state().session.index, 0);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(state().session.mistakes, 0);
      await tester.tap(find.byKey(const Key('writingCheck')));
      await tester.pump();
      expect(state().session.mistakes, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(restarts, 0);
      // 確定すると判定する。
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'one',
          selection: TextSelection.collapsed(offset: 3),
        ),
      );
      await tester.pump();
      expect(state().composing, isFalse);
      expect(state().session.index, 1);
    });

    testWidgets('変換中でない Esc はやり直し、焦点が外れると知らせる', (tester) async {
      await system(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(restarts, 1);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      expect(focusChanges, [true, false]);
    });
  });
}
