import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:typle/practice/practice_controller.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/memory_workspace_repository.dart';
import 'package:typle/storage/settings_store.dart';
import 'package:typle_core/typle_core.dart';

WordList list(List<String> inputs) => WordList(
  id: 'a',
  name: 'List a',
  words: [for (final i in inputs) Word(display: i, input: i, annotation: '')],
  records: const [],
  createdAt: '2026-01-01T00:00:00.000Z',
);

Future<ProviderContainer> makeContainer(
  WordList l, {
  Object? failNextWriteWith,
}) async {
  SharedPreferences.setMockInitialValues({});
  final store = SettingsStore(await SharedPreferences.getInstance());
  final container = ProviderContainer(
    overrides: [
      workspaceRepositoryProvider.overrideWithValue(
        MemoryWorkspaceRepository(
          document: WorkspaceDocument.fromLists([l], devices: const []),
          failNextWriteWith: failNextWriteWith,
        ),
      ),
      settingsStoreProvider.overrideWithValue(store),
      defaultDeviceNameProvider.overrideWithValue('Default'),
    ],
  );
  addTearDown(container.dispose);
  await container.read(workspaceProvider.future);
  return container;
}

Future<void> settle() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  late WordList l;
  late ProviderContainer c;
  late PracticeController ctl;
  PracticeState state() => c.read(practiceProvider);

  Future<void> start({List<String> words = const ['one', 'two']}) async {
    l = list(words);
    c = await makeContainer(l);
    ctl = c.read(practiceProvider.notifier);
    ctl.select('a', mode: PracticeMode.writing, language: WritingLanguage.en);
  }

  test('beginWriting で時計が動き、そのときの端末が入る', () async {
    await start();
    expect(state().started, isFalse);
    ctl.beginWriting(now: 1000);
    expect(state().session.startedAt, 1000);
    expect(state().device?.id, 'default');
    ctl.beginWriting(now: 2000);
    expect(state().session.startedAt, 1000);
  });

  test('書くモードでないときは何もしない', () async {
    l = list(['one']);
    c = await makeContainer(l);
    ctl = c.read(practiceProvider.notifier);
    ctl.select('a');
    expect(state().mode, PracticeMode.normal);
    expect(state().language, WritingLanguage.en);
    ctl.beginWriting(now: 1000);
    ctl.judgeWritten(['one'], list: l, explicit: true, now: 1100);
    ctl.skip(list: l, now: 1200);
    expect(state().session, const TypingSession());
  });

  test('終わったあと・記録があるあとは何もしない', () async {
    await start(words: ['one']);
    ctl.judgeWritten(['one'], list: l, explicit: false, now: 1000);
    expect(state().finished, isTrue);
    final done = state().session;
    ctl.beginWriting(now: 5000);
    ctl.judgeWritten(['x'], list: l, explicit: true, now: 5100);
    ctl.skip(list: l, now: 5200);
    expect(state().session, done);
    await settle();
  });

  test('黙った読み取りが合わなくても何も変わらない', () async {
    await start();
    ctl.judgeWritten(['wrong'], list: l, explicit: false, now: 1000);
    expect(state().session, const TypingSession());
    expect(state().writingFeedback, isNull);
  });

  test('判定で合わないと mistakes が増え、最初の空でない候補を見せる', () async {
    await start();
    ctl.judgeWritten(
      ['  ', 'wrong', 'worse'],
      list: l,
      explicit: true,
      now: 1000,
    );
    expect(state().session.mistakes, 1);
    expect(state().session.index, 0);
    expect(state().writingFeedback, const WritingRead('wrong'));
    expect(state().device?.id, 'default');
  });

  test('候補がすべて空または [] なら session は変わらず読めなかった', () async {
    await start();
    ctl.judgeWritten(['', ' '], list: l, explicit: true, now: 1000);
    expect(state().session, const TypingSession());
    expect(state().writingFeedback, const WritingUnreadable());
    ctl.judgeWritten([], list: l, explicit: true, now: 1100);
    expect(state().session, const TypingSession());
    expect(state().writingFeedback, const WritingUnreadable());
  });

  test('合ったら次の語に進んで feedback が消え、最後で記録が保存される', () async {
    await start();
    ctl.judgeWritten(['x'], list: l, explicit: true, now: 1000);
    expect(state().writingFeedback, isNotNull);
    ctl.judgeWritten(['one'], list: l, explicit: false, now: 1500);
    expect(state().session.index, 1);
    expect(state().writingFeedback, isNull);
    ctl.judgeWritten(['two'], list: l, explicit: false, now: 2000);
    expect(state().record, isNotNull);
    await settle();
    expect(state().saveState, SaveState.saved);
    final saved = c.read(workspaceProvider).requireValue.lists.single.records;
    expect(saved.single.toJson()['mode'], 'writing');
    expect(saved.single.wordCount, 2);
  });

  test('skip でミスが増えて次の語へ、最後は記録になる', () async {
    await start();
    ctl.skip(list: l, now: 1000);
    expect(state().session.mistakes, 1);
    expect(state().session.index, 1);
    ctl.skip(list: l, now: 2000);
    expect(state().session.mistakes, 2);
    expect(state().record, isNotNull);
    await settle();
    expect(
      c.read(workspaceProvider).requireValue.lists.single.records.single.mode,
      'writing',
    );
  });

  test('pause の間は経過に入らない', () async {
    await start();
    ctl.beginWriting(now: 1000);
    ctl.pause(now: 2000);
    expect(state().session.pausedAt, 2000);
    ctl.beginWriting(now: 5000);
    expect(state().session.pausedAt, isNull);
    expect(elapsedTime(state().session, 6000), 2000);
  });

  test('restart で言語が変わり feedback が消え restartCount が増える', () async {
    await start();
    ctl.judgeWritten(['x'], list: l, explicit: true, now: 1000);
    final count = state().restartCount;
    ctl.restart(mode: PracticeMode.writing, language: WritingLanguage.ja);
    expect(state().language, WritingLanguage.ja);
    expect(state().mode, PracticeMode.writing);
    expect(state().writingFeedback, isNull);
    expect(state().restartCount, count + 1);
    expect(state().session, const TypingSession());
  });

  test('止めたあとに届いた黙った読み取りで進んでも、止まっていた時間は数えない', () async {
    await start(words: ['one', 'two']);
    ctl.beginWriting(now: 1000);
    ctl.pause(now: 5000);
    // 書き終えた時刻（1500）で黙って合った。
    ctl.judgeWritten(['one'], list: l, explicit: false, now: 1500);
    expect(state().session.index, 1);
    expect(state().session.pausedAt, 5000);
    expect(elapsedTime(state().session, 9000), 4000);
    // 戻って書き始めると、止まっていた 4000 を除いて続く。
    ctl.beginWriting(now: 9000);
    expect(state().session.pausedAt, isNull);
    expect(elapsedTime(state().session, 9500), 4500);
  });

  test('止めたあとの黙った読み取りで終わっても、経過時間に止まっていた時間が入らない', () async {
    await start(words: ['one']);
    ctl.beginWriting(now: 1000);
    ctl.pause(now: 5000);
    ctl.judgeWritten(['one'], list: l, explicit: false, now: 1500);
    expect(state().finished, isTrue);
    expect(elapsedTime(state().session, 9000), 500);
  });

  test('止めたあとでも、判定（explicit）を押した時刻から続く', () async {
    await start(words: ['one', 'two']);
    ctl.beginWriting(now: 1000);
    ctl.pause(now: 5000);
    ctl.judgeWritten(['one'], list: l, explicit: true, now: 9000);
    expect(state().session.pausedAt, isNull);
    expect(elapsedTime(state().session, 9000), 4000);
  });
  group('苦手な単語の復習の終わり', () {
    test('Handwriting の復習は weakReview を保存しない（打つなら保存する）', () async {
      l = list(['one', 'two']);
      c = await makeContainer(l);
      ctl = c.read(practiceProvider.notifier);
      ctl.startReview(
        ReviewKind.weak,
        l.words,
        listId: 'a',
        mode: PracticeMode.writing,
        language: WritingLanguage.en,
      );
      final reviewing = state().practised(l);
      ctl.judgeWritten(['one'], list: reviewing, explicit: false, now: 1000);
      ctl.judgeWritten(['two'], list: reviewing, explicit: false, now: 2000);
      await settle();
      expect(state().finished, isTrue);
      expect(state().weakReview, isNull);
      expect(state().saveState, SaveState.idle);
      final saved = c.read(workspaceProvider).requireValue.lists.single;
      expect(saved.weakReview, isNull);
      expect(saved.records, isEmpty);

      // 同じ復習でも打つ回なら、weakReview がリストに残る。
      ctl.startReview(
        ReviewKind.weak,
        l.words,
        listId: 'a',
        mode: PracticeMode.normal,
      );
      final typing = state().practised(l);
      ctl.enter('one', list: typing, now: 3000);
      ctl.enter('two', list: typing, now: 4000);
      await settle();
      expect(state().weakReview, isNotNull);
      expect(state().saveState, SaveState.saved);
      expect(
        c.read(workspaceProvider).requireValue.lists.single.weakReview,
        isNotNull,
      );
    });

    test('終えた復習にもう一度入力が来ても、weakReview を保存し直さない', () async {
      l = list(['one', 'two']);
      c = await makeContainer(l);
      ctl = c.read(practiceProvider.notifier);
      ctl.startReview(ReviewKind.weak, l.words, listId: 'a');
      final typing = state().practised(l);
      ctl.enter('one', list: typing, now: 1000);
      ctl.enter('two', list: typing, now: 2000);
      await settle();
      expect(state().saveState, SaveState.saved);
      final review = state().weakReview;
      final session = state().session;
      expect(review, isNotNull);

      // 終えたあとの入力：保存し直すと saveState が saving に戻る。
      ctl.enter('two', list: typing, now: 3000);
      expect(state().saveState, SaveState.saved);
      expect(state().weakReview, review);
      expect(state().session, session);
      await settle();
      expect(state().saveState, SaveState.saved);
    });
  });

  group('保存のあいだにやり直したとき', () {
    test('記録の保存が終わっても、やり直した回の saveState は変わらない', () async {
      l = list(['one']);
      c = await makeContainer(l);
      ctl = c.read(practiceProvider.notifier);
      ctl.select('a', mode: PracticeMode.writing, language: WritingLanguage.en);
      ctl.judgeWritten(['one'], list: l, explicit: false, now: 1000);
      expect(state().saveState, SaveState.saving);
      ctl.restart(mode: PracticeMode.writing, language: WritingLanguage.en);
      await settle();
      expect(state().saveState, SaveState.idle);
      expect(state().record, isNull);
      // 保存そのものは終わっている。
      expect(
        c.read(workspaceProvider).requireValue.lists.single.records,
        hasLength(1),
      );
    });

    test('失敗の結果も、やり直した回には出さない', () async {
      l = list(['one']);
      c = await makeContainer(
        l,
        failNextWriteWith: const TypleError('localWriteFailed'),
      );
      ctl = c.read(practiceProvider.notifier);
      ctl.select('a', mode: PracticeMode.writing, language: WritingLanguage.en);
      ctl.judgeWritten(['one'], list: l, explicit: false, now: 1000);
      ctl.restart(mode: PracticeMode.writing, language: WritingLanguage.en);
      await settle();
      expect(state().saveState, SaveState.idle);
      expect(state().saveError, isNull);
    });

    test('苦手な単語の復習の保存も同じ', () async {
      l = list(['one']);
      c = await makeContainer(l);
      ctl = c.read(practiceProvider.notifier);
      ctl.startReview(ReviewKind.weak, l.words, listId: 'a');
      ctl.enter('one', list: state().practised(l), now: 1000);
      expect(state().saveState, SaveState.saving);
      ctl.restart();
      await settle();
      expect(state().saveState, SaveState.idle);
    });
  });
}
