import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:typle/app/default_device_name.dart';
import 'package:typle/app/router.dart';
import 'package:typle/app/typle_app.dart';
import 'package:typle/platform/handwriting_recognizer.dart';
import 'package:typle/practice/practice_controller.dart';
import 'package:typle/practice/widgets/live_stats.dart';
import 'package:typle/practice/widgets/writing_canvas.dart';
import 'package:typle/practice/widgets/writing_field.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/memory_workspace_repository.dart';
import 'package:typle/storage/settings_store.dart';
import 'package:typle_core/typle_core.dart';

class FakeRecognizer implements HandwritingRecognizer {
  bool ready = true;
  final preparing = <Completer<void>>[];

  @override
  Future<bool> isModelReady(WritingLanguage language) => Future.value(ready);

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
  }) => Completer<List<String>>().future;
}

WordList list(
  String id,
  List<String> inputs, {
  WritingLanguage? writing,
  List<StoredRecord> records = const [],
}) => WordList(
  id: id,
  name: 'List $id',
  words: [for (final i in inputs) Word(display: i, input: i, annotation: '')],
  createdAt: '2026-01-01T00:00:00.000Z',
  records: records,
  writing: writing == null ? null : WritingMark(language: writing),
);

late ProviderContainer container;
late GoRouter router;
late FakeRecognizer recognizer;
var nowMs = 1000;

PracticeState state() => container.read(practiceProvider);
Settings settings() => container.read(settingsProvider);

Future<void> pumpPractice(
  WidgetTester tester, {
  List<WordList>? lists,
  bool writing = false,
  WritingMethod method = WritingMethod.system,
  bool liveStats = false,
  bool ready = true,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1400, 1400);
  addTearDown(tester.view.reset);
  nowMs = 1000;
  SharedPreferences.setMockInitialValues({
    'typle-r:language': 'ja',
    'typle-r:live-stats-hidden': !liveStats,
    'writingMode': ?(writing ? 'writing' : null),
    'writingMethod': method.name,
  });
  final store = SettingsStore(await SharedPreferences.getInstance());
  recognizer = FakeRecognizer()..ready = ready;
  container = ProviderContainer(
    overrides: [
      workspaceRepositoryProvider.overrideWithValue(
        MemoryWorkspaceRepository(
          document: WorkspaceDocument.fromLists(
            lists ??
                [
                  list('a', ['one', 'two'], writing: WritingLanguage.en),
                  list('b', ['x', 'y']),
                  list('c', ['あ'], writing: WritingLanguage.ja),
                ],
            devices: const [],
          ),
        ),
      ),
      settingsStoreProvider.overrideWithValue(store),
      defaultDeviceNameProvider.overrideWith(localizedDefaultDeviceName),
      handwritingRecognizerProvider.overrideWithValue(recognizer),
      clockProvider.overrideWithValue(
        () => DateTime.fromMillisecondsSinceEpoch(nowMs),
      ),
    ],
  );
  addTearDown(container.dispose);
  router = createRouter(initialLocation: '/practice');
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TypleApp(router: router),
    ),
  );
  await settle(tester);
}

/// 練習中はライブ指標の時計が動き続けるので、pumpAndSettle の代わりに時間を区切って進める。
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder get writingField => find.descendant(
  of: find.byType(WritingField),
  matching: find.byType(TextField),
);

/// OS の手書き入力の欄に書いたことにする。
Future<void> write(WidgetTester tester, String text) async {
  await tester.enterText(writingField, text);
  await tester.pump();
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await settle(tester);
}

bool fieldFocused(WidgetTester tester) => tester
    .widget<EditableText>(
      find.descendant(
        of: find.byType(WritingField),
        matching: find.byType(EditableText),
      ),
    )
    .focusNode
    .hasFocus;

Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
}

void main() {
  group('切り替えの表示', () {
    testWidgets('印のあるリストだけに方法の切り替えが出て、Handwriting で書き方が出る', (tester) async {
      await pumpPractice(tester);
      expect(find.byKey(const Key('mode-typing')), findsOneWidget);
      expect(find.byKey(const Key('mode-writing')), findsOneWidget);
      expect(find.byKey(const Key('method-canvas')), findsNothing);
      expect(state().mode, PracticeMode.normal);

      await tapKey(tester, 'mode-writing');
      expect(settings().writing, isTrue);
      expect(state().mode, PracticeMode.writing);
      expect(state().language, WritingLanguage.en);
      expect(find.byKey(const Key('method-canvas')), findsOneWidget);
      expect(find.byKey(const Key('method-system')), findsOneWidget);
      expect(find.text('画面に書く'), findsOneWidget);
      expect(find.text('OS の手書き入力'), findsOneWidget);
      expect(find.byType(WritingField), findsOneWidget);

      await tapKey(tester, 'method-canvas');
      expect(settings().writingMethod, WritingMethod.canvas);
      expect(find.byType(WritingCanvas), findsOneWidget);

      // 印のないリストでは切り替えが出ない。
      await tapKey(tester, 'aside-b');
      expect(find.byKey(const Key('mode-typing')), findsNothing);
      expect(find.byKey(const Key('mode-writing')), findsNothing);
      await unmount(tester);
    });

    testWidgets('モデルを入れられないと、書き方は OS の手書き入力だけになり、理由の文は 1 つ', (tester) async {
      await pumpPractice(
        tester,
        writing: true,
        method: WritingMethod.canvas,
        ready: false,
      );
      // モデルがまだなくても「画面に書く」は選べ、ダウンロードの案内が出る。
      expect(find.byKey(const Key('method-canvas')), findsOneWidget);
      expect(find.byKey(const Key('writingModelDownload')), findsOneWidget);

      await tapKey(tester, 'writingModelDownload');
      recognizer.preparing.single.completeError(
        const TypleError('writingModelUnavailable'),
      );
      await settle(tester);

      expect(find.byKey(const Key('method-canvas')), findsNothing);
      expect(find.byKey(const Key('method-system')), findsOneWidget);
      expect(find.byType(WritingField), findsOneWidget);
      expect(find.text('手書きのモデルを入れられないため、OS の手書き入力を使います。'), findsOneWidget);
      expect(find.byKey(const Key('writingModelRetry')), findsOneWidget);
      expect(find.textContaining('この言語の手書き'), findsNothing);
      // 端末の選びは画面に書くのまま。
      expect(settings().writingMethod, WritingMethod.canvas);
      await unmount(tester);
    });
  });

  group('練習中の切り替え', () {
    testWidgets('方法を変えると確認が出て、続けるなら何も変わらない', (tester) async {
      await pumpPractice(tester, writing: true);
      await write(tester, 'x');
      expect(state().running, isTrue);

      await tapKey(tester, 'mode-typing');
      expect(
        find.text('「List a」の進捗（0 / 2 語）は記録されません。練習の方法を切り替えます。'),
        findsOneWidget,
      );
      await tester.tap(find.text('練習を続ける'));
      await settle(tester);
      expect(state().mode, PracticeMode.writing);
      expect(state().running, isTrue);
      expect(settings().writing, isTrue);

      await tapKey(tester, 'mode-typing');
      await tester.tap(find.text('中断して切り替える'));
      await settle(tester);
      expect(state().mode, PracticeMode.normal);
      expect(state().running, isFalse);
      expect(settings().writing, isFalse);
      await unmount(tester);
    });

    testWidgets('書き方を変えても確認が出て、切り替えると新しい書き方で始まる', (tester) async {
      await pumpPractice(tester, writing: true);
      await write(tester, 'x');
      expect(state().running, isTrue);

      await tapKey(tester, 'method-canvas');
      expect(find.text('中断して切り替える'), findsOneWidget);
      await tester.tap(find.text('中断して切り替える'));
      await settle(tester);
      expect(settings().writingMethod, WritingMethod.canvas);
      expect(state().running, isFalse);
      expect(state().mode, PracticeMode.writing);
      expect(find.byType(WritingCanvas), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('練習中でなければ確認なしで切り替わる', (tester) async {
      await pumpPractice(tester, writing: true);
      await tapKey(tester, 'method-canvas');
      expect(find.text('中断して切り替える'), findsNothing);
      expect(settings().writingMethod, WritingMethod.canvas);
      await tapKey(tester, 'mode-typing');
      expect(find.text('中断して切り替える'), findsNothing);
      expect(state().mode, PracticeMode.normal);
      await unmount(tester);
    });

    testWidgets('切り替えは選びを保存してから始め直す（始め直したときには新しい選び）', (tester) async {
      await pumpPractice(tester, writing: true);
      final seen = <(bool, WritingMethod)>[];
      final sub = container.listen(
        practiceProvider.select((s) => s.restartCount),
        (_, _) => seen.add((settings().writing, settings().writingMethod)),
      );
      addTearDown(sub.close);
      await write(tester, 'x');
      await tapKey(tester, 'method-canvas');
      await tester.tap(find.text('中断して切り替える'));
      await settle(tester);
      expect(seen.last, (true, WritingMethod.canvas));
      await tapKey(tester, 'mode-typing');
      expect(seen.last, (false, WritingMethod.canvas));
      await unmount(tester);
    });

    testWidgets('やり直しても Handwriting のまま', (tester) async {
      await pumpPractice(tester, writing: true);
      await write(tester, 'x');
      await tapKey(tester, 'restart');
      expect(state().running, isFalse);
      expect(state().mode, PracticeMode.writing);
      expect(state().language, WritingLanguage.en);
      await unmount(tester);
    });
  });

  group('リストを替えたとき', () {
    testWidgets('印のないリストはタイピング、印のあるリストはその言語の Handwriting', (tester) async {
      await pumpPractice(tester, writing: true);
      expect(state().mode, PracticeMode.writing);
      expect(state().language, WritingLanguage.en);

      await tapKey(tester, 'aside-b');
      expect(state().mode, PracticeMode.normal);
      expect(find.byType(WritingField), findsNothing);

      await tapKey(tester, 'aside-c');
      expect(state().mode, PracticeMode.writing);
      expect(state().language, WritingLanguage.ja);
      expect(find.byType(WritingField), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('一覧から選んでも同じ', (tester) async {
      await pumpPractice(tester, writing: true);
      await tapKey(tester, 'open-picker');
      await tester.tap(find.byKey(const ValueKey('option-c')));
      await settle(tester);
      expect(state().mode, PracticeMode.writing);
      expect(state().language, WritingLanguage.ja);
      await unmount(tester);
    });

    testWidgets('リストを編集して印や言語が変わると、その方法で始まる', (tester) async {
      await pumpPractice(tester, writing: true);
      final workspace = container.read(workspaceProvider.notifier);
      WordList current() =>
          container.read(workspaceProvider).value!.lists.first;

      await tester.runAsync(
        () => workspace.saveList(
          current().copyWith(writing: null),
          editing: true,
        ),
      );
      await settle(tester);
      expect(state().mode, PracticeMode.normal);

      await tester.runAsync(
        () => workspace.saveList(
          current().copyWith(
            writing: const WritingMark(language: WritingLanguage.ko),
          ),
          editing: true,
        ),
      );
      await settle(tester);
      expect(state().mode, PracticeMode.writing);
      expect(state().language, WritingLanguage.ko);

      await tester.runAsync(
        () => workspace.saveList(
          current().copyWith(
            writing: const WritingMark(language: WritingLanguage.fr),
          ),
          editing: true,
        ),
      );
      await settle(tester);
      expect(state().language, WritingLanguage.fr);
      await unmount(tester);
    });

    testWidgets('練習中に印が外れても、その回は終わるまで Handwriting のまま', (tester) async {
      await pumpPractice(tester, writing: true);
      await write(tester, 'x');
      final workspace = container.read(workspaceProvider.notifier);
      final current = container.read(workspaceProvider).value!.lists.first;
      await tester.runAsync(
        () =>
            workspace.saveList(current.copyWith(writing: null), editing: true),
      );
      await settle(tester);
      expect(state().mode, PracticeMode.writing);
      expect(state().running, isTrue);
      await unmount(tester);
    });
  });

  testWidgets('最後まで書くと Handwriting の記録として出て、ベストも Handwriting だけ', (
    tester,
  ) async {
    await pumpPractice(
      tester,
      writing: true,
      lists: [
        list(
          'a',
          ['one', 'two'],
          writing: WritingLanguage.en,
          records: const [
            StoredRecord(
              id: 'n1',
              time: 1.5,
              date: '2026-01-02T00:00:00.000Z',
              mistakes: 0,
              accuracy: 100,
              wordCount: 2,
            ),
            StoredRecord(
              id: 'w1',
              time: 9.5,
              date: '2026-01-02T00:00:00.000Z',
              mistakes: 0,
              accuracy: 100,
              wordCount: 2,
              mode: 'writing',
            ),
          ],
        ),
      ],
    );
    expect(find.byKey(const Key('best-0')), findsOneWidget);
    expect(find.byKey(const Key('best-1')), findsNothing);
    expect(find.text('9.50 秒'), findsOneWidget);
    expect(find.text('1.50 秒'), findsNothing);

    await write(tester, 'one');
    nowMs = 3000;
    await write(tester, 'two');
    await tester.pumpAndSettle();

    expect(state().finished, isTrue);
    expect(state().record?.mode, 'writing');
    expect(find.text('おつかれさまでした！'), findsOneWidget);
    expect(find.text('Handwriting'), findsWidgets);
    expect(find.text('ミス 0 回'), findsOneWidget);
    expect(find.byKey(const Key('result-speed')), findsNothing);
    // 比べるのは Handwriting の記録だけ（タイピングの 1.5 秒には負けていない）。
    expect(find.text('自己ベスト更新'), findsOneWidget);
    expect(find.byKey(const Key('best-0')), findsOneWidget);
    expect(find.byKey(const Key('best-1')), findsOneWidget);
    expect(find.byKey(const Key('best-2')), findsNothing);
    expect(find.text('NEW'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('Handwriting を選んでいると、一覧の印のあるリストは Handwriting のベスト', (
    tester,
  ) async {
    const records = [
      StoredRecord(
        id: 'n1',
        time: 1.5,
        date: '2026-01-02T00:00:00.000Z',
        accuracy: 100,
        wordCount: 2,
      ),
      StoredRecord(
        id: 'w1',
        time: 9.5,
        date: '2026-01-02T00:00:00.000Z',
        accuracy: 100,
        wordCount: 2,
        mode: 'writing',
      ),
    ];
    await pumpPractice(
      tester,
      writing: true,
      lists: [
        list(
          'a',
          ['one', 'two'],
          writing: WritingLanguage.en,
          records: records,
        ),
        list('b', ['x', 'y'], records: records),
      ],
    );
    await tapKey(tester, 'open-picker');
    final option = find.byKey(const ValueKey('option-a'));
    expect(
      find.descendant(of: option, matching: find.text('2語 · ベスト 9.50 秒')),
      findsOneWidget,
    );
    // 印のないリストはタイピングのベスト。
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('option-b')),
        matching: find.text('2語 · ベスト 1.50 秒'),
      ),
      findsOneWidget,
    );
    await unmount(tester);
  });

  testWidgets('Handwriting のライブ指標は速さを出さない', (tester) async {
    await pumpPractice(tester, writing: true, liveStats: true);
    expect(find.byType(LiveStats), findsOneWidget);
    expect(
      find.descendant(of: find.byType(LiveStats), matching: find.text('速度')),
      findsNothing,
    );
    expect(
      find.descendant(of: find.byType(LiveStats), matching: find.text('経過')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(LiveStats), matching: find.text('ミス')),
      findsOneWidget,
    );

    await tapKey(tester, 'mode-typing');
    expect(
      find.descendant(of: find.byType(LiveStats), matching: find.text('速度')),
      findsOneWidget,
    );
    await unmount(tester);
  });

  group('焦点を戻す', () {
    testWidgets('OS の手書き入力で、やり直すともう一度のあと欄に焦点が入る', (tester) async {
      await pumpPractice(tester, writing: true);
      await write(tester, 'x');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      expect(fieldFocused(tester), isFalse);
      await tapKey(tester, 'restart');
      expect(fieldFocused(tester), isTrue);

      await write(tester, 'one');
      await write(tester, 'two');
      await settle(tester);
      expect(state().finished, isTrue);
      await tapKey(tester, 'result-again');
      expect(fieldFocused(tester), isTrue);
      await unmount(tester);
    });

    testWidgets('練習中に Handwriting へ切り替えると、新しい欄に焦点が入る', (tester) async {
      await pumpPractice(tester);
      await tester.enterText(find.byType(TextField), 'o');
      await tester.pump();
      expect(state().running, isTrue);
      await tapKey(tester, 'mode-writing');
      await tester.tap(find.text('中断して切り替える'));
      await settle(tester);
      expect(state().mode, PracticeMode.writing);
      expect(fieldFocused(tester), isTrue);
      await unmount(tester);
    });

    testWidgets('書き方を画面に書くに切り替えると、Return を受ける欄に焦点が入る', (tester) async {
      await pumpPractice(tester, writing: true);
      await write(tester, 'x');
      await tapKey(tester, 'method-canvas');
      await tester.tap(find.text('中断して切り替える'));
      await settle(tester);
      expect(find.byType(WritingCanvas), findsOneWidget);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'writingCanvas');
      await unmount(tester);
    });

    testWidgets('練習を続けると欄に焦点が戻る', (tester) async {
      await pumpPractice(tester, writing: true);
      await write(tester, 'x');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      await tapKey(tester, 'mode-typing');
      await tester.tap(find.text('練習を続ける'));
      await settle(tester);
      expect(state().mode, PracticeMode.writing);
      expect(fieldFocused(tester), isTrue);
      await unmount(tester);
    });
  });

  group('一時停止', () {
    testWidgets('Handwriting の練習中にアプリが前でなくなると止まる', (tester) async {
      await pumpPractice(tester, writing: true);
      await write(tester, 'x');
      expect(state().session.pausedAt, isNull);
      nowMs = 5000;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(state().session.pausedAt, 5000);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await unmount(tester);
    });

    testWidgets('タイピングでは止めない', (tester) async {
      await pumpPractice(tester);
      await tester.enterText(find.byType(TextField), 'o');
      await tester.pump();
      expect(state().running, isTrue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(state().session.pausedAt, isNull);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await unmount(tester);
    });

    testWidgets('OS の手書き入力の欄からフォーカスが外れると止まる', (tester) async {
      await pumpPractice(tester, writing: true);
      await tester.tap(writingField);
      await tester.pump();
      await write(tester, 'x');
      expect(state().session.pausedAt, isNull);
      nowMs = 7000;
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      expect(state().session.pausedAt, 7000);
      await unmount(tester);
    });
  });
}
