import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

// Swift の TypingRulesTests.swift（typle-r の tests/typing.test.cjs v2.71）を写したもの：
// 正しい文字だけが入力に入る、簡易入力、大文字と小文字を区別しない、間違えた単語。
// 思い出して打つ（revealAnswer・concealCharacters）と currentMode も含む。

List<Word> words(List<String> inputs) => [
  for (final i in inputs) Word(display: i, input: i),
];

const simple = TypingOptions(ignoreAccents: true);

void main() {
  test('testAPauseIsLeftOutOfElapsedTimeSpeedAndTheResult', () {
    final list = words(['ab', 'c']);
    expect(pauseSession(TypingSession(), 500).pausedAt, isNull);
    var s = typeInput(TypingSession(), list, 'a', 1000);
    s = pauseSession(s, 3000);
    expect(pauseSession(s, 4000), s);
    expect(elapsedTime(s, 60000), 2000);
    expect(typingSpeed(s, 60000), 30);
    s = resumeSession(s, 63000);
    expect(s.pausedAt, isNull);
    expect(elapsedTime(s, 64000), 3000);
    expect(resumeSession(s, 70000), s);
    s = typeInput(s, list, 'ab', 64000);
    s = typeInput(s, list, 'c', 65000);
    expect(
      sessionResult(s),
      const SessionResult(time: 4, mistakes: 0, accuracy: 100),
    );
    expect(pauseSession(s, 66000), s);
  });

  test('testTypingWhilePausedResumesTheClockFirst', () {
    final list = words(['abc']);
    var s = pauseSession(typeInput(TypingSession(), list, 'a', 1000), 2000);
    s = typeInput(s, list, 'ab', 12000);
    expect(s.pausedAt, isNull);
    expect(elapsedTime(s, 12000), 1000);
  });

  test('testAWrongKeyIsAMistakeThatKeepsThePosition', () {
    final list = words(['Hello', 'World']);
    var s = typeInput(TypingSession(), list, 'Hell', 1000);
    s = typeInput(s, list, 'Hellx', 1100);
    expect(s.input, 'Hell');
    expect(s.missed, isTrue);
    expect(
      compareInput(target: 'Hello', typed: s.input, missed: s.missed).states,
      [
        CharacterState.done,
        CharacterState.done,
        CharacterState.done,
        CharacterState.done,
        CharacterState.currentError,
      ],
    );
    expect(
      compareInput(
        target: 'Hello',
        typed: s.input,
        missed: s.missed,
      ).errorIndex,
      4,
    );
    // Backspace has nothing to take back.
    expect(typeInput(s, list, 'Hel', 1200), s);
    s = typeInput(s, list, 'Hello', 1300);
    expect(s.index, 1);
    expect(s.input, '');
    expect(s.missed, isFalse);
    expect(s.mistakes, 1);
    expect(s.attempts, 6);
    // Keys committed together carry on into the next word.
    s = typeInput(TypingSession(), list, 'HelloWo', 0);
    expect(s.index, 1);
    expect(s.input, 'Wo');
  });

  test('testSimpleInputLetsALatinLetterStandForItsAccentedForm', () {
    final list = words(['día', 'ř']);
    var s = typeInput(TypingSession(), list, 'di', 1000, options: simple);
    // The accented character is what goes into the input, so the word still completes.
    expect(s.input, 'dí');
    expect(s.mistakes, 0);
    s = typeInput(s, list, 'día', 1100, options: simple);
    expect(s.index, 1);
    s = typeInput(s, list, 'r', 1200, options: simple);
    expect(s.finishedAt, isNotNull);
    expect(s.mistakes, 0);
    expect(
      typeInput(TypingSession(), list, 'dí', 0, options: simple).input,
      'dí',
    );
    expect(
      typeInput(TypingSession(), list, 'do', 0, options: simple).mistakes,
      1,
    );
  });

  test('testAccentsStillCountWithoutSimpleInput', () {
    final s = typeInput(TypingSession(), words(['ñ']), 'n', 0);
    expect(s.mistakes, 1);
    expect(s.input, '');
  });

  test('testOnlyLatinLettersAreFolded', () {
    for (final (typed, target) in [
      ('i', 'í'),
      ('o', 'ó'),
      ('n', 'ñ'),
      ('c', 'č'),
      ('u', 'ů'),
      ('E', 'É'),
    ]) {
      expect(
        matchesCharacter(typed, target, options: simple),
        isTrue,
        reason: '$typed $target',
      );
    }
    for (final (typed, target) in [
      ('か', 'が'),
      ('e', 'É'),
      ('é', 'e'),
      ('é', 'ě'),
      ('i', 'o'),
    ]) {
      expect(
        matchesCharacter(typed, target, options: simple),
        isFalse,
        reason: '$typed $target',
      );
    }
  });

  test('testIgnoringCaseAddsTheCharacterOfTheWord', () {
    final list = words(['Ab']);
    const ignoreCase = TypingOptions(ignoreCase: true);
    var s = typeInput(TypingSession(), list, 'aB', 0, options: ignoreCase);
    expect(s.mistakes, 0);
    expect(s.finishedAt, isNotNull);
    expect(typeInput(TypingSession(), list, 'a', 0).mistakes, 1);
    s = typeInput(TypingSession(), list, 'a', 0, options: ignoreCase);
    expect(s.input, 'A');
  });

  test('testIgnoringCaseCombinesWithSimpleInput', () {
    const ignoreCase = TypingOptions(ignoreCase: true);
    const both = TypingOptions(ignoreAccents: true, ignoreCase: true);
    expect(matchesCharacter('é', 'É', options: ignoreCase), isTrue);
    expect(matchesCharacter('e', 'É', options: ignoreCase), isFalse);
    expect(matchesCharacter('e', 'É', options: both), isTrue);
    expect(matchesCharacter('C', 'č', options: both), isTrue);
    expect(matchesCharacter('b', 'A', options: both), isFalse);
  });

  test('testSharpSAcceptsSsAcrossKeystrokes', () {
    final list = words(['groß', 'Straße']);
    var s = typeInput(TypingSession(), list, 'gros', 1000, options: simple);
    expect(s.input, 'gro');
    expect(s.index, 0);
    expect(s.mistakes, 0);
    s = typeInput(s, list, '${s.input}s', 1100, options: simple);
    expect(s.index, 1);
    s = typeInput(s, list, 'Strasse', 1200, options: simple);
    expect(s.finishedAt, isNotNull);
    expect(s.mistakes, 0);
    expect(s.attempts, 12);
  });

  test('testSharpSRequiresBothLettersAndRecoversFromAWrongSecondLetter', () {
    final list = words(['ßa']);
    var s = typeInput(TypingSession(), list, 's', 0, options: simple);
    s = typeInput(s, list, 'a', 100, options: simple);
    expect(s.input, '');
    expect(s.mistakes, 1);
    expect(s.missed, isTrue);
    s = typeInput(s, list, 'sa', 200, options: simple);
    expect(s.input, 'ßa');
    expect(s.missed, isFalse);
    expect(s.finishedAt, isNotNull);
    expect(s.mistakes, 1);
  });

  test('testSharpSAlternativesRespectTheSettings', () {
    for (final options in const [
      TypingOptions(),
      TypingOptions(ignoreCase: true),
    ]) {
      final s = typeInput(
        TypingSession(),
        words(['ß']),
        'ss',
        0,
        options: options,
      );
      expect(s.finishedAt, isNull);
      expect(s.mistakes, 2);
    }
    expect(
      typeInput(
        TypingSession(),
        words(['ß']),
        'SS',
        0,
        options: simple,
      ).mistakes,
      2,
    );
    const both = TypingOptions(ignoreAccents: true, ignoreCase: true);
    final cases = <(String, String, TypingOptions)>[
      ('ß', 'ß', const TypingOptions()),
      ('ß', 'ß', simple),
      ('ẞ', 'SS', simple),
      ('ß', 'Ss', both),
      ('ẞ', 'ss', both),
    ];
    for (final (target, value, options) in cases) {
      final s = typeInput(
        TypingSession(),
        words([target]),
        value,
        0,
        options: options,
      );
      expect(s.finishedAt, isNotNull, reason: '$target: $value');
      expect(s.mistakes, 0);
    }
  });

  test('testQuestionMarkStandsForTheSpanishOpeningQuestionMark', () {
    final list = words(['¿Qué?']);
    var s = typeInput(TypingSession(), list, '?', 0, options: simple);
    expect(s.input, '¿');
    expect(s.mistakes, 0);
    s = typeInput(s, list, '${s.input}Que?', 100, options: simple);
    expect(s.input, '¿Qué?');
    expect(s.finishedAt, isNotNull);
    expect(s.mistakes, 0);
    expect(s.attempts, 5);
  });

  test('testOpeningQuestionMarkNeedsSimpleInputAndIsOneWay', () {
    for (final options in const [
      TypingOptions(),
      TypingOptions(ignoreCase: true),
    ]) {
      final s = typeInput(
        TypingSession(),
        words(['¿']),
        '?',
        0,
        options: options,
      );
      expect(s.input, '');
      expect(s.mistakes, 1);
      expect(s.finishedAt, isNull);
    }
    expect(matchesCharacter('¿', '?', options: simple), isFalse);
    for (final options in const [TypingOptions(), simple]) {
      expect(
        typeInput(
          TypingSession(),
          words(['¿']),
          '¿',
          0,
          options: options,
        ).finishedAt,
        0,
      );
    }
  });

  test('testTheRussianAlphabetThroughLatinKeystrokes', () {
    final list = words(['абвгдеёжзийклмнопрстуфхцчшщъыьэюя']);
    const latin = 'abvgdeyozhziyklmnoprstufkhtschshshch"y\'eyuya';
    var s = TypingSession();
    for (final char in codePoints(latin)) {
      s = typeInput(s, list, s.input + char, 100, options: simple);
    }
    expect(s.input, list[0].input);
    expect(s.finishedAt, 100);
    expect(s.mistakes, 0);
    expect(s.attempts, codePoints(latin).length);
  });

  test('testCyrillicAcceptsBatchedTextAcrossWords', () {
    final s = typeInput(
      TypingSession(),
      words(['привет', 'школа', 'я']),
      'privetshkolaya',
      100,
      options: simple,
    );
    expect(s.index, 2);
    expect(s.input, 'я');
    expect(s.finishedAt, 100);
    expect(s.mistakes, 0);
  });

  test('testCyrillicMultiKeyInputWaitsAndKeepsProgressAfterAMistake', () {
    final list = words(['ща']);
    var s = typeInput(TypingSession(), list, 'sh', 100, options: simple);
    expect(s.input, '');
    expect(s.finishedAt, isNull);
    expect(s.mistakes, 0);
    s = typeInput(s, list, 'x', 200, options: simple);
    expect(s.input, '');
    expect(s.missed, isTrue);
    s = typeInput(s, list, 'cha', 300, options: simple);
    expect(s.input, 'ща');
    expect(s.finishedAt, 300);
    expect(s.missed, isFalse);
    expect(s.mistakes, 1);
    expect(s.attempts, 6);
  });

  test('testDirectCyrillicInputCompletesAPendingTransliteration', () {
    final list = words(['шя']);
    var s = typeInput(TypingSession(), list, 's', 100, options: simple);
    s = typeInput(s, list, 'шya', 200, options: simple);
    expect(s.input, 'шя');
    expect(s.finishedAt, 200);
    expect(s.mistakes, 0);
    expect(typeInput(TypingSession(), list, 'шя', 100).finishedAt, 100);
  });

  test('testCyrillicAlternativesRespectTheSettings', () {
    for (final options in const [
      TypingOptions(),
      TypingOptions(ignoreCase: true),
    ]) {
      final s = typeInput(
        TypingSession(),
        words(['я']),
        'ya',
        100,
        options: options,
      );
      expect(s.finishedAt, isNull);
      expect(s.mistakes, 2);
    }
    const both = TypingOptions(ignoreAccents: true, ignoreCase: true);
    final cases = <(String, String, TypingOptions)>[
      ('Яна', 'Yana', simple),
      ('Ш', 'Sh', simple),
      ('Ш', 'SH', simple),
      ('Ш', 'sh', both),
      ('я', 'YA', both),
    ];
    for (final (target, value, options) in cases) {
      final s = typeInput(
        TypingSession(),
        words([target]),
        value,
        100,
        options: options,
      );
      expect(s.finishedAt, 100, reason: '$target: $value');
      expect(s.mistakes, 0);
    }
    expect(
      typeInput(
        TypingSession(),
        words(['Я']),
        'ya',
        100,
        options: simple,
      ).finishedAt,
      isNull,
    );
    expect(
      typeInput(
        TypingSession(),
        words(['я']),
        'Ya',
        100,
        options: simple,
      ).finishedAt,
      isNull,
    );
    expect(matchesCharacter('p', 'п', options: simple), isTrue);
    expect(matchesCharacter('ya', 'я', options: simple), isTrue);
    expect(matchesCharacter('п', 'p', options: simple), isFalse);
  });

  test('testSimpleInputKeysListsEachFoldedCharacterOnce', () {
    List<List<String>> keys(String text) => [
      for (final k in simpleInputKeys(text)) [k.character, k.key],
    ];
    expect(keys('café crème'), [
      ['é', 'e'],
      ['è', 'e'],
    ]);
    expect(keys('Шишка'), [
      ['Ш', 'Sh'],
      ['и', 'i'],
      ['ш', 'sh'],
      ['к', 'k'],
      ['а', 'a'],
    ]);
    expect(keys('¿Straße?'), [
      ['¿', '?'],
      ['ß', 'ss'],
    ]);
    // Plain letters, kana and letters without a plain base (ł) have nothing to show.
    expect(keys('hello がか łódź'), [
      ['ó', 'o'],
      ['ź', 'z'],
    ]);
  });

  test('testWordMistakesKeepEachWrongWordOnce', () {
    final list = words(['ab', 'cd', 'ef']);
    var s = typeInput(TypingSession(), list, 'a', 1000);
    s = typeInput(s, list, 'ax', 1100);
    s = typeInput(s, list, 'ay', 1200);
    s = typeInput(s, list, 'ab', 1300);
    s = typeInput(s, list, 'c', 1400);
    s = typeInput(s, list, 'cd', 1500);
    expect(s.wordMistakes, [
      const WordMistake(index: 0, count: 2, position: 1, typed: 'x'),
    ]);
    s = revealAnswer(s, list, 1600);
    expect(
      s.wordMistakes[1],
      const WordMistake(index: 2, count: 0, revealed: true),
    );
    s = typeInput(s, list, 'q', 1700);
    expect(
      s.wordMistakes[1],
      const WordMistake(
        index: 2,
        count: 1,
        position: 0,
        typed: 'q',
        revealed: true,
      ),
    );
    expect(const TypingSession().wordMistakes, isEmpty);
  });

  test('testRevealAnswerAddsTheUntypedCharactersOnce', () {
    final list = words(['pwd']);
    final s = typeInput(TypingSession(), list, 'p', 1000);
    final revealed = revealAnswer(s, list, 1500);
    expect(revealed.attempts, s.attempts + 2);
    expect(revealed.mistakes, s.mistakes + 2);
    expect(revealed.revealed, isTrue);
    expect(revealAnswer(revealed, list, 1600), revealed);
  });

  test('testTypingAfterRevealingStillCountsWrongKeys', () {
    final list = words(['pwd']);
    var s = revealAnswer(
      typeInput(TypingSession(), list, 'p', 1000),
      list,
      1500,
    );
    final before = s.mistakes;
    s = typeInput(s, list, 'px', 2000);
    expect(s.mistakes, before + 1);
  });

  test('testMovingToTheNextWordClearsRevealed', () {
    final list = words(['ab', 'cd']);
    var s = revealAnswer(TypingSession(), list, 1000);
    expect(s.revealed, isTrue);
    s = typeInput(s, list, 'ab', 2000);
    expect(s.index, 1);
    expect(s.revealed, isFalse);
    expect(revealAnswer(s, list, 3000).mistakes, s.mistakes + 2);
  });

  test('testRevealingStartsTheClock', () {
    expect(revealAnswer(TypingSession(), words(['ab']), 1234).startedAt, 1234);
  });

  test('testRevealingResumesAPause', () {
    final list = words(['abc']);
    final paused = pauseSession(
      typeInput(TypingSession(), list, 'a', 1000),
      2000,
    );
    final s = revealAnswer(paused, list, 5000);
    expect(s.pausedAt, isNull);
    expect(elapsedTime(s, 5000), 1000);
  });

  test('revealAnswer は終わった練習・最後の後・範囲外では何もしない', () {
    final list = words(['a']);
    final done = typeInput(TypingSession(), list, 'a', 1000);
    expect(done.finishedAt, isNotNull);
    expect(revealAnswer(done, list, 2000), done);
    expect(revealAnswer(TypingSession(), const [], 2000), TypingSession());
  });

  test('testConcealCharactersHidesUntypedCharactersButKeepsSpaces', () {
    final part = compareInput(target: 'cp -r', typed: 'c');
    expect(concealCharacters(part.characters, part.states), [
      'c',
      '＿',
      ' ',
      '＿',
      '＿',
    ]);
    final full = compareInput(target: 'cp -r', typed: 'cp -r');
    expect(concealCharacters(full.characters, full.states), [
      'c',
      'p',
      ' ',
      '-',
      'r',
    ]);
  });

  // tests/practiceView.test.cjs
  test('testCurrentMode', () {
    expect(
      currentMode(
        writing: true,
        started: true,
        runMode: PracticeMode.recall,
        chosen: PracticeMode.normal,
      ),
      PracticeMode.writing,
    );
    expect(
      currentMode(
        writing: false,
        started: true,
        runMode: PracticeMode.recall,
        chosen: PracticeMode.normal,
      ),
      PracticeMode.recall,
    );
    expect(
      currentMode(
        writing: false,
        started: true,
        runMode: null,
        chosen: PracticeMode.recall,
      ),
      PracticeMode.recall,
    );
    expect(
      currentMode(
        writing: false,
        started: false,
        runMode: PracticeMode.normal,
        chosen: PracticeMode.recall,
      ),
      PracticeMode.recall,
    );
  });

  // tests/writing.test.cjs: a wrong answer and a skip are noted for the word.
  test('testWritingNotesWrongAnswersAndSkips', () {
    final list = words(['你好', '谢谢']);
    var s = judgeWriting(
      TypingSession(),
      words: list,
      candidates: ['你', '妳'],
      now: 1000,
      language: WritingLanguage.zhHans,
      options: const TypingOptions(),
      explicit: true,
    );
    expect(s.wordMistakes, [const WordMistake(index: 0, count: 1, typed: '你')]);
    s = skipWord(s, words: list, now: 1100);
    expect(s.wordMistakes, [
      const WordMistake(index: 0, count: 1, typed: '你', skipped: true),
    ]);
    s = skipWord(s, words: list, now: 1200);
    expect(
      s.wordMistakes.last,
      const WordMistake(index: 1, count: 0, skipped: true),
    );
    expect(missedWords(s, words: list), [
      const MissedWord(word: '你好', count: 1),
      const MissedWord(word: '谢谢', count: 1),
    ]);
  });

  // noteMistake は Swift の既定の引数どおり、名前つきの省略できる引数。
  test('noteMistake は最初の誤打だけを残し、回数を足す', () {
    var s = const TypingSession(index: 2);
    s = s.copyWith(
      wordMistakes: noteMistake(s, wrong: (position: 3, typed: 'q')),
    );
    s = s.copyWith(
      wordMistakes: noteMistake(s, wrong: (position: 4, typed: 'z')),
    );
    expect(s.wordMistakes, [
      const WordMistake(index: 2, count: 2, position: 3, typed: 'q'),
    ]);
    expect(noteMistake(s, revealed: true), [
      const WordMistake(
        index: 2,
        count: 2,
        position: 3,
        typed: 'q',
        revealed: true,
      ),
    ]);
  });
}
