import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

// tests/writing.test.cjs と、両方のアプリが読む tests/fixtures/writing/match.json。
void main() {
  test('testMatchesWritingFixture', () {
    final cases = jsonDecode(
      File('test/fixtures/writing/match.json').readAsStringSync(),
    ) as List;
    expect(cases, isNotEmpty);
    for (final raw in cases) {
      final c = raw as Map<String, Object?>;
      final o = c['options'] as Map<String, Object?>;
      final options = TypingOptions(
        ignoreAccents: (o['ignoreAccents'] as bool?) ?? false,
        ignoreCase: (o['ignoreCase'] as bool?) ?? false,
      );
      expect(
        matchesWriting(
          (c['candidates'] as List).cast<String>(),
          target: c['target'] as String,
          language: WritingLanguage.fromValue(c['language'] as String)!,
          options: options,
        ),
        c['expected'],
        reason: c['description'] as String,
      );
    }
  });

  test('testNormalizeWriting', () {
    expect(normalizeWriting('  a   b ', language: WritingLanguage.en), 'a b');
    expect(
      normalizeWriting('e\u{301}', language: WritingLanguage.fr),
      '\u{e9}',
    );
    expect(normalizeWriting('あ　い う', language: WritingLanguage.ja), 'あいう');
    expect(normalizeWriting('한 국', language: WritingLanguage.ko), '한 국');
    // ハングルの字母と、かなの濁点も合成する。
    expect(
      normalizeWriting(
        '\u{1112}\u{1161}\u{11AB}',
        language: WritingLanguage.ko,
      ),
      '한',
    );
    expect(normalizeWriting('か\u{3099}', language: WritingLanguage.ja), 'が');
  });

  test('互換漢字・Å は NFC で別の文字になる（singleton）', () {
    expect(
      normalizeWriting('\u{F91D}', language: WritingLanguage.zhHant),
      '\u{6B04}',
    );
    expect(
      normalizeWriting('\u{212B}', language: WritingLanguage.en),
      '\u{C5}',
    );
    expect(
      matchesWriting(
        ['\u{F91D}'],
        target: '\u{6B04}',
        language: WritingLanguage.zhHant,
      ),
      isTrue,
    );
    expect(
      matchesWriting(
        ['\u{6B04}'],
        target: '\u{F91D}',
        language: WritingLanguage.zhHant,
      ),
      isTrue,
    );
  });

  const words = [
    Word(display: 'ab', input: 'ab'),
    Word(display: 'cd', input: 'cd'),
  ];

  TypingSession judge(
    TypingSession s,
    List<String> candidates,
    double now,
    bool explicit,
  ) => judgeWriting(
    s,
    words: words,
    candidates: candidates,
    now: now,
    language: WritingLanguage.en,
    options: const TypingOptions(),
    explicit: explicit,
  );

  test('testCorrectWordAdvances', () {
    final s = judge(const TypingSession(), ['ab'], 1000, false);
    expect(s.index, 1);
    expect(s.attempts, 1);
    expect(s.mistakes, 0);
    expect(s.startedAt, 1000);
    expect(s.finishedAt, isNull);
  });

  test('testLastWordFinishesAndFinishedSessionIsLeftAlone', () {
    var s = judge(const TypingSession(), ['ab'], 1000, false);
    s = judge(s, ['cd'], 2000, false);
    expect(s.finishedAt, 2000);
    expect(judge(s, ['cd'], 3000, true), s);
    expect(skipWord(s, words: words, now: 3000), s);
    expect(startWriting(s, now: 3000), s);
  });

  test('testExplicitMismatchIsAMistake', () {
    final s = judge(const TypingSession(), ['xx'], 1000, true);
    expect(s.index, 0);
    expect(s.attempts, 1);
    expect(s.mistakes, 1);
    expect(s.missed, isTrue);
    expect(judge(s, ['ab'], 2000, false).missed, isFalse);
  });

  test('testSilentMismatchChangesNothing', () {
    expect(
      judge(const TypingSession(), ['xx'], 1000, false),
      const TypingSession(),
    );
  });

  test('testEmptyCheckIsNotAMistake', () {
    expect(judge(const TypingSession(), [], 1000, true), const TypingSession());
    expect(
      judge(const TypingSession(), [''], 1000, true),
      const TypingSession(),
    );
    expect(
      judge(const TypingSession(), ['  '], 1000, true),
      const TypingSession(),
    );
  });

  test('testSkipWordCountsAMistake', () {
    var s = skipWord(const TypingSession(), words: words, now: 1000);
    expect(s.index, 1);
    expect(s.attempts, 1);
    expect(s.mistakes, 1);
    expect(s.missed, isFalse);
    s = skipWord(s, words: words, now: 2000);
    expect(s.finishedAt, 2000);
    expect(s.attempts, 2);
  });

  test('testStartWritingResumesAPause', () {
    var s = startWriting(const TypingSession(), now: 1000);
    expect(s.startedAt, 1000);
    expect(startWriting(s, now: 1500).startedAt, 1000);
    s = pauseSession(s, 2000);
    expect(elapsedTime(s, 9000), 1000);
    s = startWriting(s, now: 5000);
    expect(s.startedAt, 4000);
    expect(s.pausedAt, isNull);
  });

  test('testJudgingResumesAPause', () {
    var s = pauseSession(startWriting(const TypingSession(), now: 1000), 2000);
    s = judge(s, ['ab'], 5000, false);
    expect(s.startedAt, 4000);
    expect(s.pausedAt, isNull);
  });

  test('testAccuracyOfOneMistakeInTwoWords', () {
    var s = judge(const TypingSession(), ['xx'], 1000, true);
    s = judge(s, ['ab'], 2000, false);
    s = judge(s, ['cd'], 3000, false);
    expect(sessionResult(s).accuracy, 66.67);
  });

  test('testOneSkipInTwoWordsIsFifty', () {
    var s = skipWord(const TypingSession(), words: words, now: 1000);
    s = judge(s, ['cd'], 2000, false);
    expect(sessionResult(s).accuracy, 50);
  });

  test('testUnmarkedListIsTyped', () {
    const unmarked = WordList(id: 'a', name: 'A', words: words, createdAt: 'x');
    final marked = unmarked.copyWith(
      writing: const WritingMark(language: WritingLanguage.en),
    );
    expect(practiceMode(unmarked, writing: true), PracticeMode.normal);
    expect(practiceMode(marked, writing: true), PracticeMode.writing);
    expect(practiceMode(marked, writing: false), PracticeMode.normal);
    expect(practiceMode(null, writing: true), PracticeMode.normal);
  });

  test('testWritingCandidatesJoinsLines', () {
    expect(
      writingCandidates([
        ['I am', 'l am'],
        ['a student.'],
      ]),
      ['I am', 'l am', 'a student.', 'I ama student.', 'I am a student.'],
    );
    expect(
      writingCandidates([
        ['爱护', '爱护'],
      ]),
      ['爱护'],
    );
    expect(writingCandidates([]), <String>[]);
  });

  test('testStaleRecognitionIsDropped', () {
    const token = RecognitionToken(run: 1, index: 0, generation: 3);
    expect(
      token == const RecognitionToken(run: 1, index: 0, generation: 3),
      isTrue,
    );
    expect(
      token == const RecognitionToken(run: 1, index: 0, generation: 4),
      isFalse,
    );
    expect(
      token == const RecognitionToken(run: 1, index: 1, generation: 3),
      isFalse,
    );
    // 再開は、同じ単語・同じ画数でも別の回。
    expect(
      token == const RecognitionToken(run: 2, index: 0, generation: 3),
      isFalse,
    );
  });
}
