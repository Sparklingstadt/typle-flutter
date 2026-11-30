import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SemanticsAction;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:typle/app/default_device_name.dart';
import 'package:typle/app/router.dart';
import 'package:typle/app/typle_app.dart';
import 'package:typle/design/widgets/toast.dart';
import 'package:typle/design/widgets/typle_button.dart';
import 'package:typle/platform/handwriting_recognizer.dart';
import 'package:typle/practice/practice_controller.dart';
import 'package:typle/practice/widgets/target_text.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/memory_workspace_repository.dart';
import 'package:typle/storage/settings_store.dart';
import 'package:typle_core/typle_core.dart';

import '../helpers/fake_recognizer.dart';
import '../helpers/semantics.dart';

Word word(String input, {String? display, String annotation = ''}) =>
    Word(display: display ?? input, input: input, annotation: annotation);

WordList list(
  String id,
  List<Word> words, {
  WritingLanguage? writing,
  List<StoredRecord> records = const [],
}) => WordList(
  id: id,
  name: 'List $id',
  words: words,
  createdAt: '2026-01-01T00:00:00.000Z',
  records: records,
  writing: writing == null ? null : WritingMark(language: writing),
);

late ProviderContainer container;
late GoRouter router;
late SharedPreferences prefs;
var nowMs = 1000;

PracticeState state() => container.read(practiceProvider);

Future<void> pumpPractice(
  WidgetTester tester, {
  required List<WordList> lists,
  bool recall = false,
  bool writing = false,
  bool simple = false,
  SettingsStore Function(SharedPreferences prefs)? store,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1400, 1400);
  addTearDown(tester.view.reset);
  nowMs = 1000;
  SharedPreferences.setMockInitialValues({
    'typle-r:language': 'ja',
    'typle-r:live-stats-hidden': true,
    'typle-r:practice-mode': ?(recall ? 'recall' : null),
    'typle-r:simple-special-input': simple,
    'writingMode': ?(writing ? 'writing' : null),
    'writingMethod': 'system',
  });
  prefs = await SharedPreferences.getInstance();
  container = ProviderContainer(
    overrides: [
      workspaceRepositoryProvider.overrideWithValue(
        MemoryWorkspaceRepository(
          document: WorkspaceDocument.fromLists(lists, devices: const []),
        ),
      ),
      settingsStoreProvider.overrideWithValue(
        store?.call(prefs) ?? SettingsStore(prefs),
      ),
      defaultDeviceNameProvider.overrideWith(localizedDefaultDeviceName),
      handwritingRecognizerProvider.overrideWithValue(FakeRecognizer()),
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

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> typeWord(WidgetTester tester, String text) async {
  var typed = state().session.input;
  for (final ch in text.split('')) {
    nowMs += 200;
    typed += ch;
    await tester.enterText(find.byType(TextField), typed);
    await tester.pump();
    final fields = find.byType(TextField);
    if (fields.evaluate().isEmpty) {
      return;
    }
    typed = tester.widget<TextField>(fields).controller!.text;
  }
}

Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
}

/// 打つ文字として見えている文字（TargetText の中の文字を順に並べたもの）。
String shownTarget(WidgetTester tester) => tester
    .widgetList<Text>(
      find.descendant(of: find.byType(TargetText), matching: find.byType(Text)),
    )
    .map((t) => t.data)
    .join();

final toggle = find.byKey(const Key('toggle-recall'));
final reveal = find.byKey(const Key('recall-reveal'));

TypleButton button(WidgetTester tester, Finder finder) =>
    tester.widget<TypleButton>(finder);

void main() {
  testWidgets('Handwriting のときは思い出して打つのボタンが出ない', (tester) async {
    await pumpPractice(
      tester,
      lists: [
        list('a', [word('one')], writing: WritingLanguage.en),
      ],
      writing: true,
    );
    expect(state().mode, PracticeMode.writing);
    expect(toggle, findsNothing);
    await unmount(tester);
  });

  testWidgets('練習中はボタンを押せない', (tester) async {
    await pumpPractice(
      tester,
      lists: [
        list('a', [word('one'), word('two')]),
      ],
    );
    expect(toggle, findsOneWidget);
    expect(button(tester, toggle).onPressed, isNotNull);
    await typeWord(tester, 'o');
    expect(state().running, isTrue);
    expect(button(tester, toggle).onPressed, isNull);
    await unmount(tester);
  });

  testWidgets('押すと最初からやり直し、選びが typle-r:practice-mode に残る', (tester) async {
    await pumpPractice(
      tester,
      lists: [
        list('a', [word('one')]),
      ],
    );
    expect(state().mode, PracticeMode.normal);
    await typeWord(tester, 'one');
    await settle(tester);
    expect(state().finished, isTrue);

    final before = state().restartCount;
    await tester.tap(toggle);
    await settle(tester);
    expect(state().mode, PracticeMode.recall);
    expect(state().finished, isFalse);
    expect(state().session.startedAt, isNull);
    expect(state().restartCount, before + 1);
    expect(prefs.getString('typle-r:practice-mode'), 'recall');
    expect(container.read(settingsProvider).recall, isTrue);

    await tester.tap(toggle);
    await settle(tester);
    expect(state().mode, PracticeMode.normal);
    expect(prefs.containsKey('typle-r:practice-mode'), isFalse);
    await unmount(tester);
  });

  testWidgets('思い出して打つの切り替えは、選びを保存してから始め直す', (tester) async {
    await pumpPractice(
      tester,
      lists: [
        list('a', [word('one')]),
      ],
    );
    final seen = <bool>[];
    final sub = container.listen(
      practiceProvider.select((s) => s.restartCount),
      (_, _) => seen.add(container.read(settingsProvider).recall),
    );
    addTearDown(sub.close);
    await tester.tap(toggle);
    await settle(tester);
    expect(seen, [true]);
    await tester.tap(toggle);
    await settle(tester);
    expect(seen, [true, false]);
    await unmount(tester);
  });

  testWidgets('練習中は読み上げでも押せない（enabled が外れる）', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpPractice(
      tester,
      lists: [
        list('a', [word('one'), word('two')]),
      ],
    );
    expect(
      tester.getSemantics(toggle),
      isSemantics(label: '思い出して打つ', hasEnabledState: true, isEnabled: true),
    );
    await typeWord(tester, 'o');
    expect(state().running, isTrue);
    expect(
      tester.getSemantics(toggle),
      isSemantics(label: '思い出して打つ', hasEnabledState: true, isEnabled: false),
    );
    semantics.dispose();
    await unmount(tester);
  });

  testWidgets('思い出して打つを選んでいると、横の一覧の行は思い出して打つのベスト', (tester) async {
    await pumpPractice(
      tester,
      lists: [
        list('a', [word('one')]),
        list(
          'b',
          [word('two')],
          records: const [
            StoredRecord(
              id: 'n1',
              time: 0.5,
              date: '2026-01-02T00:00:00.000Z',
              mistakes: 0,
              accuracy: 100,
              wordCount: 1,
            ),
          ],
        ),
      ],
      recall: true,
    );
    final row = find.byKey(const ValueKey('aside-b'));
    expect(
      find.descendant(of: row, matching: find.textContaining('記録なし')),
      findsOneWidget,
    );
    await unmount(tester);
  });

  testWidgets('前に選んだ思い出して打つで始まる', (tester) async {
    await pumpPractice(
      tester,
      lists: [
        list('a', [word('one')]),
      ],
      recall: true,
    );
    expect(state().mode, PracticeMode.recall);
    await unmount(tester);
  });

  testWidgets('答えは打った分だけ見え、残りは「＿」で隠れる。空白はそのまま', (tester) async {
    await pumpPractice(
      tester,
      lists: [
        list('a', [word('go home', annotation: '家に帰る')]),
      ],
      recall: true,
    );
    expect(shownTarget(tester), '＿＿ ＿＿＿＿');
    await typeWord(tester, 'go');
    expect(shownTarget(tester), 'go ＿＿＿＿');
    await unmount(tester);
  });

  testWidgets('ローマ字の手引き・簡易入力のキー・次の単語の一覧は出ない', (tester) async {
    final lists = [
      list('a', [word('かな'), word('é'), word('three')]),
    ];
    // 思い出して打つでなければ、どれも出る。
    await pumpPractice(tester, lists: lists, simple: true);
    expect(find.text('kana'), findsOneWidget);
    expect(find.text('次の単語'), findsOneWidget);
    await typeWord(tester, 'kana');
    expect(find.byKey(const Key('simple-keys')), findsOneWidget);
    await unmount(tester);

    await pumpPractice(tester, lists: lists, simple: true, recall: true);
    expect(find.text('kana'), findsNothing);
    expect(find.text('次の単語'), findsNothing);
    await typeWord(tester, 'kana');
    expect(state().session.index, 1);
    expect(find.byKey(const Key('simple-keys')), findsNothing);
    await unmount(tester);
  });

  testWidgets('ヒントは recallPrompt の文と、表示が違うときだけ recallDisplayHint', (
    tester,
  ) async {
    await pumpPractice(
      tester,
      lists: [
        list('a', [
          word('apple', annotation: 'apple：りんご'),
          word('ringo', display: '林檎', annotation: 'りんご'),
          word('xyz'),
        ]),
      ],
      recall: true,
    );
    // 1 語目：注釈から答えを抜いた文。表示は打つ文字と同じなので出さない。
    expect(find.text('＿＿：りんご'), findsOneWidget);
    expect(find.text('apple：りんご'), findsNothing);
    expect(find.text('ヒントがありません'), findsNothing);

    await typeWord(tester, 'apple');
    expect(find.text('りんご'), findsOneWidget);
    expect(find.text('林檎'), findsOneWidget);

    await typeWord(tester, 'ringo');
    expect(find.text('ヒントがありません'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('「答えを見る」は残りを試行とミスに 1 回だけ数え、時計を動かす', (tester) async {
    await pumpPractice(
      tester,
      lists: [
        list('a', [word('go home'), word('x')]),
      ],
      recall: true,
    );
    await typeWord(tester, 'go');
    final attempts = state().session.attempts;
    final mistakes = state().session.mistakes;

    await tester.tap(reveal);
    await settle(tester);
    expect(state().session.attempts, attempts + 5);
    expect(state().session.mistakes, mistakes + 5);
    expect(state().session.revealed, isTrue);
    expect(shownTarget(tester), 'go home');
    expect(button(tester, reveal).onPressed, isNull);
    await unmount(tester);
  });

  testWidgets('打つ前に「答えを見る」を押すと時計が動く', (tester) async {
    await pumpPractice(
      tester,
      lists: [
        list('a', [word('one')]),
      ],
      recall: true,
    );
    expect(state().session.startedAt, isNull);
    await tester.tap(reveal);
    await settle(tester);
    expect(state().session.startedAt, 1000);
    expect(state().session.attempts, 3);
    expect(state().session.mistakes, 3);
    expect(state().running, isTrue);
    expect(state().device, isNotNull);
    await unmount(tester);
  });

  testWidgets('最後まで打つと記録の mode が recall になり、結果に印、ベストは思い出して打つだけ', (
    tester,
  ) async {
    await pumpPractice(
      tester,
      lists: [
        list(
          'a',
          [word('one')],
          records: const [
            StoredRecord(
              id: 'n1',
              time: 0.5,
              date: '2026-01-02T00:00:00.000Z',
              mistakes: 0,
              accuracy: 100,
              wordCount: 1,
            ),
          ],
        ),
      ],
      recall: true,
    );
    expect(find.byKey(const ValueKey('best-0')), findsNothing);
    await typeWord(tester, 'one');
    await settle(tester);
    expect(state().record?.mode, 'recall');
    expect(find.byKey(const Key('result-mode-recall')), findsOneWidget);
    final saved = container.read(workspaceProvider).value!.lists.single.records;
    expect(saved.map((r) => r.mode), [null, 'recall']);
    expect(find.byKey(const ValueKey('best-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('best-1')), findsNothing);
    await unmount(tester);
  });

  testWidgets('普通の練習の結果には印が出ない', (tester) async {
    await pumpPractice(
      tester,
      lists: [
        list('a', [word('one')]),
      ],
    );
    await typeWord(tester, 'one');
    await settle(tester);
    expect(state().record?.mode, isNull);
    expect(find.byKey(const Key('result-mode-recall')), findsNothing);
    await unmount(tester);
  });

  testWidgets('練習中に設定だけ変わっても、その回の見た目は変わらない', (tester) async {
    await pumpPractice(
      tester,
      lists: [
        list('a', [word('é x'), word('two')]),
      ],
      simple: true,
    );
    await typeWord(tester, 'e');
    expect(find.byKey(const Key('simple-keys')), findsOneWidget);
    await container.read(settingsProvider.notifier).setRecall(true);
    await tester.pump();
    expect(state().mode, PracticeMode.normal);
    expect(find.byKey(const Key('simple-keys')), findsOneWidget);
    expect(shownTarget(tester), 'é x');
    expect(reveal, findsNothing);
    await typeWord(tester, ' x');
    expect(find.text('次の単語'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('読み上げのダブルタップでも、思い出して打つ・やり直す・リストを選ぶが動く', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpPractice(
      tester,
      lists: [
        list('a', [word('one'), word('two')]),
      ],
    );
    await semanticTap(tester, toggle);
    await settle(tester);
    expect(state().mode, PracticeMode.recall);

    await typeWord(tester, 'o');
    expect(state().running, isTrue);
    // 練習中は押せない：タップの動作もない。
    expect(
      tester
          .getSemantics(toggle)
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isFalse,
    );
    final before = state().restartCount;
    await semanticTap(tester, find.byKey(const Key('restart')));
    await settle(tester);
    expect(state().restartCount, before + 1);

    await semanticTap(tester, find.byKey(const Key('open-picker')));
    await settle(tester);
    expect(find.byKey(const Key('picker-filter')), findsOneWidget);
    semantics.dispose();
    await unmount(tester);
  });

  testWidgets('思い出して打つの答えは、読み上げの文でも「＿」で隠れる', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpPractice(
      tester,
      lists: [
        list('a', [word('go home', annotation: '家に帰る')]),
      ],
      recall: true,
    );
    final label = tester.getSemantics(find.byType(TargetText)).label;
    expect(label, isNot(contains('go')));
    expect(label, isNot(contains('home')));
    await typeWord(tester, 'go');
    final typed = tester.getSemantics(find.byType(TargetText)).label;
    expect(typed, contains('go'));
    expect(typed, isNot(contains('home')));
    semantics.dispose();
    await unmount(tester);
  });

  testWidgets('思い出して打つで間違えた単語を練習し直しても、思い出して打つのまま（次の単語・ローマ字の手引きは出ない）', (
    tester,
  ) async {
    await pumpPractice(
      tester,
      lists: [
        list('a', [word('かな'), word('two'), word('three')]),
      ],
      recall: true,
    );
    // 1 語目は答えを見て、間違えた単語にする。
    await tester.tap(reveal);
    await settle(tester);
    await typeWord(tester, 'kana');
    await typeWord(tester, 'two');
    await typeWord(tester, 'three');
    await settle(tester);
    expect(state().finished, isTrue);
    await tester.tap(find.byKey(const Key('result-review')));
    await settle(tester);
    expect(state().review, ReviewKind.missed);
    expect(state().mode, PracticeMode.recall);
    expect(shownTarget(tester), '＿＿');
    expect(find.text('kana'), findsNothing);
    expect(find.text('次の単語'), findsNothing);
    expect(reveal, findsOneWidget);
    await unmount(tester);
  });

  testWidgets('思い出して打つのまま別のリストに切り替えても、思い出して打つで始まる', (tester) async {
    await pumpPractice(
      tester,
      lists: [
        list('a', [word('one')]),
        list('b', [word('two words')]),
      ],
      recall: true,
    );
    container.read(practiceRequestProvider.notifier).request('b');
    await settle(tester);
    expect(state().listId, 'b');
    expect(state().mode, PracticeMode.recall);
    expect(shownTarget(tester), '＿＿＿ ＿＿＿＿＿');
    await unmount(tester);
  });

  testWidgets('選びを保存できなければ、トーストで知らせ、方法もその回も変えない', (tester) async {
    await pumpPractice(
      tester,
      lists: [
        list('a', [word('one')]),
      ],
      store: _FailingStore.new,
    );
    final before = state().restartCount;
    await tester.tap(toggle);
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(state().mode, PracticeMode.normal);
    expect(state().restartCount, before);
    expect(container.read(settingsProvider).recall, isFalse);
    expect(
      container.read(toastProvider)?.text,
      'このアプリに保存できません。空き容量を確認して再試行してください。',
    );
    await tester.pump(ToastNotifier.duration);
    await unmount(tester);
  });
}

/// 設定を書こうとすると、端末の書き込みの失敗（PlatformException）を投げる。
class _FailingStore extends SettingsStore {
  _FailingStore(super.prefs);

  @override
  Future<void> setRecall(bool value) async =>
      throw PlatformException(code: 'write-failed');

  @override
  Future<void> setLiveStatsVisible(bool visible) async =>
      throw PlatformException(code: 'write-failed');
}
