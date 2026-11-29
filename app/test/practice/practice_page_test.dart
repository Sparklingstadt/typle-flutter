import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:typle/app/default_device_name.dart';
import 'package:typle/app/router.dart';
import 'package:typle/app/typle_app.dart';
import 'package:typle/design/typle_colors.dart';
import 'package:typle/practice/practice_controller.dart';
import 'package:typle/practice/widgets/target_text.dart';
import 'package:typle/practice/widgets/live_stats.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/memory_workspace_repository.dart';
import 'package:typle/storage/settings_store.dart';
import 'package:typle_core/typle_core.dart';

WordList list(String id, List<String> inputs) => WordList(
  id: id,
  name: 'List $id',
  words: [for (final i in inputs) Word(display: i, input: i, annotation: '')],
  createdAt: '2026-01-01T00:00:00.000Z',
);

late ProviderContainer container;
late GoRouter router;

Future<void> pumpPractice(
  WidgetTester tester, {
  required double width,
  double height = 900,
  List<WordList>? lists,
  String location = '/practice',
  String language = 'ja',
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'typle-r:language': language});
  final store = SettingsStore(await SharedPreferences.getInstance());
  container = ProviderContainer(
    overrides: [
      workspaceRepositoryProvider.overrideWithValue(
        MemoryWorkspaceRepository(
          document: WorkspaceDocument.fromLists(
            lists ??
                [
                  list('a', ['one', 'two', 'six']),
                  list('b', ['x', 'y']),
                ],
            devices: const [],
          ),
        ),
      ),
      settingsStoreProvider.overrideWithValue(store),
      defaultDeviceNameProvider.overrideWith(localizedDefaultDeviceName),
    ],
  );
  addTearDown(container.dispose);
  router = createRouter(initialLocation: location);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TypleApp(router: router),
    ),
  );
  await tester.pumpAndSettle();
}

/// 1 文字ずつ打つ（欄は判定のたびに判定済みの入力に戻るので、その続きに足す）。
Future<void> typeWord(WidgetTester tester, String word) async {
  var typed = container.read(practiceProvider).session.input;
  for (final ch in word.split('')) {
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

void main() {
  testWidgets('1 単語ずつ打つと進み、終わると結果が出る', (tester) async {
    await pumpPractice(tester, width: 1400);
    expect(find.byKey(const Key('page-practice')), findsOneWidget);
    expect(find.text('1 / 3 語'), findsOneWidget);

    await typeWord(tester, 'one');
    expect(find.text('2 / 3 語'), findsOneWidget);
    await typeWord(tester, 'two');
    expect(find.text('3 / 3 語'), findsOneWidget);
    await typeWord(tester, 'six');
    await tester.pumpAndSettle();

    expect(find.text('おつかれさまでした！'), findsOneWidget);
    expect(find.byKey(const Key('result-time')), findsOneWidget);
    expect(find.text('所要時間'), findsOneWidget);
    expect(find.text('正確率'), findsWidgets);
    expect(find.text('ミス 0 文字'), findsOneWidget);
    expect(find.byKey(const Key('result-speed')), findsOneWidget);
    expect(find.text('このリストの最初の記録'), findsOneWidget);
    expect(find.textContaining('練習記録を保存しました'), findsOneWidget);
    expect(find.byKey(const Key('best-0')), findsOneWidget);
    expect(find.text('NEW'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('Esc でやり直す', (tester) async {
    await pumpPractice(tester, width: 1400);
    await typeWord(tester, 'on');
    expect(container.read(practiceProvider).session.index, 0);
    expect(container.read(practiceProvider).session.startedAt, isNotNull);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(container.read(practiceProvider).session.startedAt, isNull);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );
    await unmount(tester);
  });

  testWidgets('練習中にリストを切り替えると確認が出て、キャンセルなら続く', (tester) async {
    await pumpPractice(tester, width: 1400);
    await typeWord(tester, 'one');
    await tester.tap(find.byKey(const Key('open-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('option-b')));
    await tester.pumpAndSettle();
    expect(find.text('練習を中断しますか？'), findsOneWidget);

    await tester.tap(find.byKey(const Key('switch-continue')));
    await tester.pumpAndSettle();
    expect(find.text('練習を中断しますか？'), findsNothing);
    var s = container.read(practiceProvider);
    expect(s.session.index, 1);
    expect(s.listId == null || s.listId == 'a', isTrue);

    await tester.tap(find.byKey(const ValueKey('aside-b')));
    await tester.pumpAndSettle();
    expect(find.text('練習を中断しますか？'), findsOneWidget);
    await tester.tap(find.byKey(const Key('switch-confirm')));
    await tester.pumpAndSettle();
    s = container.read(practiceProvider);
    expect(s.listId, 'b');
    expect(s.session.startedAt, isNull);
    expect(find.text('1 / 2 語'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('練習していないときは確認なしで切り替わる', (tester) async {
    await pumpPractice(tester, width: 1400);
    await tester.tap(find.byKey(const ValueKey('aside-b')));
    await tester.pumpAndSettle();
    expect(container.read(practiceProvider).listId, 'b');
    expect(find.text('1 / 2 語'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('ライブ指標は設定で隠せる', (tester) async {
    await pumpPractice(tester, width: 1400);
    expect(find.byType(LiveStats), findsOneWidget);
    await tester.tap(find.byKey(const Key('toggle-live-stats')));
    await tester.pumpAndSettle();
    expect(find.byType(LiveStats), findsNothing);
    expect(container.read(settingsProvider).liveStatsVisible, isFalse);
    await unmount(tester);
  });

  testWidgets('375×812 で結果とベスト5件が縦に並び、はみ出さない', (tester) async {
    final seeded = list('a', ['one', 'two', 'six']);
    await pumpPractice(
      tester,
      width: 375,
      height: 812,
      lists: [
        WordList(
          id: seeded.id,
          name: seeded.name,
          words: seeded.words,
          createdAt: seeded.createdAt,
          records: [
            for (var i = 0; i < 5; i++)
              StoredRecord(
                id: 'r$i',
                time: 30.0 + i,
                date: '2026-02-0${i + 1}T00:00:00.000Z',
                accuracy: 100,
                mistakes: 0,
                wordCount: 3,
                device: PracticeDevice(
                  id: 'd$i',
                  name: 'とても長い名前のキーボード端末その$i（書斎の机の上）',
                  layout: 'JIS',
                ),
              ),
          ],
        ),
        list('b', ['x', 'y']),
      ],
    );
    for (final w in ['one', 'two', 'six']) {
      await typeWord(tester, w);
    }
    await tester.pumpAndSettle();
    expect(find.text('おつかれさまでした！'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final result = tester.getTopLeft(find.byKey(const Key('result-time')));
    final best = tester.getTopLeft(find.byKey(const Key('best-0')));
    expect(best.dy, greaterThan(result.dy));
    // ベストは 5 行そろい、最後の行も結果より下でスクロール内に収まる。
    final last = tester.getTopLeft(find.byKey(const Key('best-4')));
    expect(last.dy, greaterThan(best.dy));
    expect(find.byKey(const Key('best-5')), findsNothing);
    expect(tester.takeException(), isNull);
    // 結果の下にベストが来る（横には並ばない）。
    expect(
      tester.getTopLeft(find.text('ベスト記録')).dy,
      greaterThan(
        tester.getBottomLeft(find.byKey(const Key('result-again'))).dy,
      ),
    );
    await unmount(tester);
  });

  testWidgets('「すべてのベスト」はリストの id を URL に載せられる形にして開く', (tester) async {
    await pumpPractice(
      tester,
      width: 1400,
      lists: [
        list('a b&c', ['one']),
      ],
    );
    await tester.tap(find.byKey(const Key('aside-all-best')));
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/rankings');
    expect(
      router.routerDelegate.currentConfiguration.uri.queryParameters['list'],
      'a b&c',
    );
    await unmount(tester);
  });

  testWidgets('一覧の「練習する」でも、練習中なら確認が出て、続けるなら練習は残る', (tester) async {
    await pumpPractice(tester, width: 1400);
    await typeWord(tester, 'one');
    router.go('/edit?list=b');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('practice-b')));
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/practice');
    expect(find.text('練習を中断しますか？'), findsOneWidget);
    expect(container.read(practiceRequestProvider), isNull);

    await tester.tap(find.byKey(const Key('switch-continue')));
    await tester.pumpAndSettle();
    var s = container.read(practiceProvider);
    expect(s.listId, 'a');
    expect(s.session.index, 1);

    router.go('/edit?list=b');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('practice-b')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('switch-confirm')));
    await tester.pumpAndSettle();
    s = container.read(practiceProvider);
    expect(s.listId, 'b');
    expect(s.session.startedAt, isNull);
    await unmount(tester);
  });

  testWidgets('練習の画面がまだ作られていないうちの依頼も、あとで開いたときに処理される', (tester) async {
    await pumpPractice(tester, width: 1400, location: '/edit');
    expect(find.byKey(const Key('page-practice')), findsNothing);
    container.read(practiceRequestProvider.notifier).request('b');
    router.go('/practice');
    await tester.pumpAndSettle();
    expect(container.read(practiceRequestProvider), isNull);
    expect(container.read(practiceProvider).listId, 'b');
    await unmount(tester);
  });

  testWidgets('一覧から同じリストの「練習する」は、確認なしで最初からやり直す', (tester) async {
    await pumpPractice(tester, width: 1400);
    await typeWord(tester, 'one');
    router.go('/edit?list=a');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('practice-a')));
    await tester.pumpAndSettle();
    expect(find.text('練習を中断しますか？'), findsNothing);
    expect(container.read(practiceProvider).session.startedAt, isNull);
    expect(container.read(practiceProvider).listId, 'a');
    await unmount(tester);
  });

  testWidgets('ランキングの詳細の「練習する」でも、練習中なら確認が出る', (tester) async {
    await pumpPractice(tester, width: 1400);
    await typeWord(tester, 'one');
    router.go('/rankings?list=b');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('rankings-practice')));
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/practice');
    expect(find.text('練習を中断しますか？'), findsOneWidget);
    await tester.tap(find.byKey(const Key('switch-continue')));
    await tester.pumpAndSettle();
    expect(container.read(practiceProvider).listId, 'a');
    expect(container.read(practiceProvider).session.index, 1);

    router.go('/rankings?list=b');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('rankings-practice')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('switch-confirm')));
    await tester.pumpAndSettle();
    expect(container.read(practiceProvider).listId, 'b');
    await unmount(tester);
  });

  testWidgets('練習中のリストが消えたら、残ったリストで最初からになり記録は誤って保存されない', (tester) async {
    await pumpPractice(tester, width: 1400);
    await typeWord(tester, 'one');
    await typeWord(tester, 'two');
    expect(container.read(practiceProvider).session.index, 2);

    await container.read(workspaceProvider.notifier).deleteList('a');
    await tester.pumpAndSettle();
    final s = container.read(practiceProvider);
    expect(s.listId, 'b');
    expect(s.session.startedAt, isNull);
    expect(s.session.index, 0);
    expect(find.text('1 / 2 語'), findsOneWidget);
    final lists = container.read(workspaceProvider).value!.lists;
    expect(lists.single.id, 'b');
    expect(lists.single.records, isEmpty);
    await unmount(tester);
  });

  testWidgets('練習中のリストの単語数が変わったら、最初からになる', (tester) async {
    await pumpPractice(tester, width: 1400);
    await typeWord(tester, 'one');
    expect(container.read(practiceProvider).session.index, 1);

    final current = container
        .read(workspaceProvider)
        .value!
        .lists
        .firstWhere((l) => l.id == 'a');
    await container
        .read(workspaceProvider.notifier)
        .saveList(
          WordList(
            id: current.id,
            name: current.name,
            words: current.words.sublist(0, 2),
            createdAt: current.createdAt,
          ),
          editing: true,
        );
    await tester.pumpAndSettle();
    final s = container.read(practiceProvider);
    expect(s.listId, 'a');
    expect(s.session.startedAt, isNull);
    expect(find.text('1 / 2 語'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('リストがなければ作成へ案内する', (tester) async {
    await pumpPractice(tester, width: 1400, lists: const []);
    expect(find.byKey(const Key('page-practice')), findsOneWidget);
    expect(find.byKey(const Key('empty-create')), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('間違えると次の文字に赤い印が付き、正しく打つと消える', (tester) async {
    await pumpPractice(tester, width: 1400);
    Color? underline(String ch) {
      final box = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.descendant(
                of: find.byType(TargetText),
                matching: find.text(ch),
              ),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = box.decoration as BoxDecoration;
      return (decoration.border as Border?)?.bottom.color;
    }

    final c = TypleColors.of(tester.element(find.byType(TargetText)));
    await typeWord(tester, 'o');
    expect(underline('n'), c.foreground);
    await tester.enterText(find.byType(TextField), 'ox');
    await tester.pump();
    expect(container.read(practiceProvider).session.missed, isTrue);
    expect(underline('n'), c.destructive);
    expect(find.textContaining('2文字目が違います。正しい文字を入力してください。'), findsOneWidget);
    await typeWord(tester, 'n');
    expect(container.read(practiceProvider).session.missed, isFalse);
    expect(find.textContaining('文字目が違います'), findsNothing);
    await unmount(tester);
  });

  testWidgets('Backspace の案内は出さない', (tester) async {
    await pumpPractice(tester, width: 1400);
    expect(find.text('Backspace'), findsNothing);
    expect(find.text('1文字戻る'), findsNothing);
    expect(find.text('Esc'), findsWidgets);
    await unmount(tester);
  });

  testWidgets('簡易入力がオンなら、é を含む単語の下に é → e が出てリンクで /input に移る', (tester) async {
    await pumpPractice(
      tester,
      width: 1400,
      lists: [
        list('a', ['café']),
      ],
    );
    expect(find.byKey(const Key('simple-keys')), findsNothing);
    await container.read(settingsProvider.notifier).setSimpleSpecialInput(true);
    await tester.pump();
    expect(find.byKey(const Key('simple-keys')), findsOneWidget);
    expect(find.text('簡易入力'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('simple-keys')),
        matching: find.text('e'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('simple-keys-all')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/input');
    await unmount(tester);
  });

  testWidgets('簡易入力がオンでも、思い出して打つのときは出ない', (tester) async {
    await pumpPractice(
      tester,
      width: 1400,
      lists: [
        list('a', ['café']),
      ],
    );
    await container.read(settingsProvider.notifier).setSimpleSpecialInput(true);
    await tester.pump();
    expect(find.byKey(const Key('simple-keys')), findsOneWidget);
    // 出すかどうかはその回のモードで決まる。思い出して打つのボタンで、その回から隠れる。
    await tester.tap(find.byKey(const Key('toggle-recall')));
    await tester.pump();
    expect(container.read(practiceProvider).mode, PracticeMode.recall);
    expect(find.byKey(const Key('simple-keys')), findsNothing);
    await tester.tap(find.byKey(const Key('toggle-recall')));
    await tester.pump();
    expect(container.read(practiceProvider).mode, PracticeMode.normal);
    expect(find.byKey(const Key('simple-keys')), findsOneWidget);
    await unmount(tester);
  });
  testWidgets('簡易入力：キリル文字の単語は ш → sh を出し、かなの単語では何も出ない', (tester) async {
    await pumpPractice(
      tester,
      width: 1400,
      lists: [
        list('a', ['шар']),
        list('b', ['かな']),
      ],
    );
    await container.read(settingsProvider.notifier).setSimpleSpecialInput(true);
    await tester.pump();
    expect(find.byKey(const Key('simple-keys')), findsOneWidget);
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel('ш, sh'), findsOneWidget);
    handle.dispose();
    await tester.tap(find.byKey(const ValueKey('aside-b')));
    await tester.pumpAndSettle();
    expect(container.read(practiceProvider).listId, 'b');
    expect(find.byKey(const Key('simple-keys')), findsNothing);
    await unmount(tester);
  });

  testWidgets('英語表示でも Backspace の案内は出ず、簡易入力の文言は英語', (tester) async {
    await pumpPractice(
      tester,
      width: 1400,
      language: 'en',
      lists: [
        list('a', ['café']),
      ],
    );
    expect(find.text('Backspace'), findsNothing);
    expect(find.text('Delete one character'), findsNothing);
    expect(find.text('Esc'), findsWidgets);
    await container.read(settingsProvider.notifier).setSimpleSpecialInput(true);
    await tester.pump();
    expect(find.text('Simple input'), findsOneWidget);
    expect(find.text('Full table'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('「すべての対応表」は、押せるリンクとして読み上げられ、44pt の押す範囲がある', (tester) async {
    await pumpPractice(
      tester,
      width: 1400,
      lists: [
        list('a', ['café']),
      ],
    );
    await container.read(settingsProvider.notifier).setSimpleSpecialInput(true);
    await tester.pump();
    final handle = tester.ensureSemantics();
    final link = find.byKey(const Key('simple-keys-all'));
    expect(
      tester.getSemantics(link),
      isSemantics(
        label: 'すべての対応表',
        isButton: true,
        isLink: true,
        hasTapAction: true,
      ),
    );
    final size = tester.getSize(link);
    expect(size.width, greaterThanOrEqualTo(44));
    expect(size.height, greaterThanOrEqualTo(44));
    handle.dispose();
    await unmount(tester);
  });
}
