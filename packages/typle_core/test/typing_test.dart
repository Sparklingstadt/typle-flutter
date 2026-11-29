import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

void main() {
  test('testMistakesRequireCorrectionAndFinishOnce', () {
    final words = [
      Word(display: 'ab', input: 'ab'),
      Word(display: 'c', input: 'c'),
    ];
    var s = typeInput(TypingSession(), words, 'x', 1000);
    expect(s.index, 0);
    expect(s.mistakes, 1);
    s = typeInput(s, words, '', 1100);
    s = typeInput(s, words, 'ab', 2000);
    expect(s.index, 1);
    expect(s.input, '');
    s = typeInput(s, words, 'c', 3000);
    expect(sessionResult(s), SessionResult(time: 2, mistakes: 1, accuracy: 75));
    expect(typeInput(s, words, 'c', 4000), s);
  });

  test('testEmptyListsAndUnicode', () {
    expect(typeInput(TypingSession(), [], 'a', 0), TypingSession());
    expect(
      typeInput(
        TypingSession(),
        [Word(display: 'x', input: 'あ😀')],
        'あ😀',
        0,
      ).attempts,
      2,
    );
    // Composed and decomposed forms are different characters to type, as in JavaScript.
    final decomposed = typeInput(
      TypingSession(),
      [Word(display: 'é', input: 'é')],
      'é',
      0,
    );
    expect(decomposed.finishedAt, isNull);
    expect(decomposed.mistakes, 1);
  });

  test('testCompareInput', () {
    expect(compareInput(target: 'hoge', typed: '').states, [
      CharacterState.current,
      CharacterState.pending,
      CharacterState.pending,
      CharacterState.pending,
    ]);
    expect(compareInput(target: 'hoge', typed: 'ho').states, [
      CharacterState.done,
      CharacterState.done,
      CharacterState.current,
      CharacterState.pending,
    ]);
    final typo = compareInput(target: 'hoge', typed: 'hoxe');
    expect(typo.states, [
      CharacterState.done,
      CharacterState.done,
      CharacterState.error,
      CharacterState.error,
    ]);
    expect(typo.errorIndex, 2);
    expect(compareInput(target: 'hoge', typed: 'hx').states, [
      CharacterState.done,
      CharacterState.error,
      CharacterState.currentError,
      CharacterState.pending,
    ]);
    final extra = compareInput(target: 'ab', typed: 'abc');
    expect(extra.states, [CharacterState.done, CharacterState.done]);
    expect(extra.extra, ['c']);
    expect(extra.errorIndex, 2);
    expect(compareInput(target: 'あ😀', typed: 'あ😀').states, [
      CharacterState.done,
      CharacterState.done,
    ]);
    expect(compareInput(target: 'あ😀', typed: 'あ😀').errorIndex, isNull);
  });

  test('testTypingSpeed', () {
    var s = TypingSession(startedAt: 1000, attempts: 12, mistakes: 2);
    final notStarted = s.copyWith(startedAt: null);
    expect(typingSpeed(notStarted, 5000), isNull);
    expect(typingSpeed(s, 1500), isNull);
    expect(typingSpeed(s, 3000), 300);
    s = s.copyWith(finishedAt: 31000);
    expect(typingSpeed(s, 99999), 20);
  });

  test('絵文字の単語を1文字ずつ判定する', () {
    final words = [Word(display: '👍𠮷', input: '👍𠮷')];
    final s = typeInput(TypingSession(), words, '👍', 0);
    expect(s.mistakes, 0);
    final c = compareInput(target: '👍𠮷', typed: '👍x');
    expect(c.characters, ['👍', '𠮷']);
    expect(c.states, [CharacterState.done, CharacterState.error]);
  });

  test('pause と resume は時計を止める', () {
    var s = TypingSession(startedAt: 1000);
    s = pauseSession(s, 1500);
    expect(elapsedTime(s, 9000), 500);
    s = resumeSession(s, 2500);
    expect(s.startedAt, 2000);
    expect(s.pausedAt, isNull);
    expect(elapsedTime(s, 3000), 1000);
    expect(pauseSession(TypingSession(), 5), TypingSession());
  });

  test('latinBase は Swift の規則どおり', () {
    expect(latinBase('é'), 'e');
    expect(latinBase('Å'), 'A');
    expect(latinBase('Å'), 'A'); // Å (Angstrom) も分解して A
    expect(latinBase('é'), 'e');
    expect(latinBase('ẛ'), 'ſ');
    // 分解されないラテン文字はそのまま返る（Swift は範囲内の 1 文字ならそれを返す）。
    expect(latinBase('ø'), 'ø');
    expect(latinBase('ß'), 'ß');
    expect(latinBase('ǅ'), 'ǅ');
    expect(latinBase('a'), 'a');
    // ラテン以外は nil。かなの濁点分解は数えない。
    expect(latinBase('が'), isNull);
    expect(latinBase('か'), isNull);
    expect(latinBase('漢'), isNull);
    expect(latinBase('я'), isNull);
    expect(latinBase('ab'), isNull);
    expect(latinBase(''), isNull);
  });

  test('matchesCharacter', () {
    expect(matchesCharacter('a', 'a'), isTrue);
    expect(matchesCharacter('e', 'é'), isFalse);
    const accents = TypingOptions(ignoreAccents: true);
    expect(matchesCharacter('e', 'é', options: accents), isTrue);
    expect(matchesCharacter('?', '¿', options: accents), isTrue);
    expect(matchesCharacter('sh', 'ш', options: accents), isTrue);
    expect(matchesCharacter('shch', 'щ', options: accents), isTrue);
    expect(matchesCharacter('Sh', 'Ш', options: accents), isTrue);
    expect(matchesCharacter('SH', 'Ш', options: accents), isTrue);
    expect(matchesCharacter('sh', 'Ш', options: accents), isFalse);
    expect(matchesCharacter('a', 'か', options: accents), isFalse);
    const both = TypingOptions(ignoreAccents: true, ignoreCase: true);
    expect(matchesCharacter('e', 'É', options: both), isTrue);
    expect(
      matchesCharacter(
        'A',
        'a',
        options: const TypingOptions(ignoreCase: true),
      ),
      isTrue,
    );
    expect(cyrillicAlternatives('Ш'), ['Sh', 'SH']);
    expect(cyrillicAlternatives('x'), isEmpty);
  });
}
