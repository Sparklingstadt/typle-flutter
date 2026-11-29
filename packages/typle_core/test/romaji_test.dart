import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

List<Word> words(List<String> inputs) => [
  for (final i in inputs) Word(display: i, input: i),
];

/// Types `keys` one at a time, as the practice field sends them: the value is always the committed text plus the new key.
TypingSession typeKeys(
  List<Word> words,
  String keys, [
  TypingSession? session,
]) {
  var s = session ?? TypingSession();
  for (final key in codePoints(keys)) {
    s = typeInput(s, words, s.input + key, 100);
  }
  return s;
}

void finishes(String word, String keys) {
  final s = typeKeys(words([word]), keys);
  final label = '$word: $keys (typed ${s.input}, pending ${s.pendingKana})';
  expect(s.finishedAt, 100, reason: label);
  expect(s.mistakes, 0, reason: label);
  expect(s.attempts, codePoints(keys).length, reason: label);
}

void main() {
  test('testEveryCommonSpellingIsAccepted', () {
    final cases = <(String, List<String>)>[
      ('し', ['shi', 'si', 'ci']),
      ('ち', ['chi', 'ti']),
      ('つ', ['tsu', 'tu']),
      ('ふ', ['fu', 'hu']),
      ('じ', ['ji', 'zi']),
      ('か', ['ka', 'ca']),
      ('を', ['wo']),
      ('しゃ', ['sha', 'sya', 'shilya', 'sixya']),
      ('ちょ', ['cho', 'tyo', 'cyo', 'chixyo']),
      ('じゅ', ['ju', 'zyu', 'jyu']),
      ('ふぁ', ['fa', 'fula', 'huxa']),
      ('てぃ', ['thi', 'texi']),
      ('でゅ', ['dhu']),
      ('うぃ', ['wi', 'uli']),
      ('ゔ', ['vu']),
    ];
    for (final (word, spellings) in cases) {
      for (final keys in spellings) {
        finishes(word, keys);
      }
    }
  });

  test('testKatakanaAndTheLongVowelMark', () {
    finishes('コーヒー', 'ko-hi-');
    finishes('ヴァイオリン', 'vaiorinn');
    finishes('ティッシュ', 'thisshu');
    finishes('ウェブ', 'webu');
  });

  test('testSyllabicN', () {
    finishes('かんじ', 'kanji');
    finishes('かんじ', 'kannji');
    finishes('かんじ', 'kaxnji');
    finishes('ほんや', "hon'ya");
    finishes('ほんや', 'honnya');
    finishes('きんえん', 'kinnenn');
    finishes('みかん', 'mikann');
    // Before a vowel, y or n a single n would read as a different kana.
    final s = typeKeys(words(['きんえん']), 'kine');
    expect(s.input, 'き');
    expect(s.mistakes, 1);
    // At the end of a word the second n is still needed.
    expect(typeKeys(words(['みかん']), 'mikan').finishedAt, isNull);
  });

  test('testSmallTsu', () {
    finishes('きって', 'kitte');
    finishes('きって', 'kiltute');
    finishes('きって', 'kixtsute');
    finishes('まっちゃ', 'maccha');
    finishes('まっちゃ', 'mattya');
    finishes('ずっと', 'zutto');
    finishes('あっ', 'axtu');
    expect(typeKeys(words(['あっ']), 'att').mistakes, 2);
  });

  test('testMarksSpacesAndLatinLetters', () {
    finishes('はい、そうです。', 'hai,soudesu.');
    finishes('Tシャツ', 'Tshatsu');
    finishes('えっ！？', 'extu!?');
    finishes('ねこ　いぬ', 'neko inu');
  });

  test('testKanaFromAnInputMethodAndMixing', () {
    final list = words(['かんじ']);
    expect(typeInput(TypingSession(), list, 'かんじ', 100).finishedAt, 100);
    var s = typeKeys(list, 'ka');
    s = typeInput(s, list, 'かんじ', 200);
    expect(s.finishedAt, 200);
    expect(s.mistakes, 0);
  });

  test('testAWrongKeyIsAMistakeAndKeepsTheKeysSoFar', () {
    final list = words(['しゃ']);
    var s = typeKeys(list, 'sh');
    expect(s.input, '');
    expect(s.pendingKana, 'sh');
    s = typeKeys(list, 'x', s);
    expect(s.missed, isTrue);
    expect(s.mistakes, 1);
    expect(s.pendingKana, 'sh');
    expect(s.wordMistakes.firstOrNull?.position, 0);
    expect(s.wordMistakes.firstOrNull?.typed, 'x');
    s = typeKeys(list, 'a', s);
    expect(s.finishedAt, 100);
    expect(s.missed, isFalse);
  });

  test('testAPendingNIsCommittedAcrossAMistake', () {
    final list = words(['かんじ']);
    var s = typeKeys(list, 'kan');
    expect(s.input, 'か');
    expect(s.pendingKana, 'n');
    s = typeKeys(list, 'q', s);
    expect(s.input, 'かん');
    expect(s.mistakes, 1);
    s = typeKeys(list, 'ji', s);
    expect(s.finishedAt, 100);
  });

  test('testUpperCaseKeys', () {
    finishes('かんじ', 'KANJI');
  });

  test('testWordsCarryOnWithoutLeakingPendingKeys', () {
    final list = words(['ねこ', 'いぬ']);
    final s = typeInput(TypingSession(), list, 'nekoinu', 100);
    expect(s.finishedAt, 100);
    expect(s.mistakes, 0);
    final next = typeKeys(list, 'nek');
    expect(next.index, 0);
    expect(typeKeys(list, 'o', next).romajiTyped, '');
  });

  // Only correct kana are in the field, so deleting has nothing to take back (typle-r's typeInput).
  test('testDeletingDoesNothing', () {
    final list = words(['かんじ']);
    final s = typeKeys(list, 'kan');
    expect(s.pendingKana, 'n');
    expect(typeInput(s, list, '', 100), s);
  });

  test('testCandidates', () {
    expect(kanaCandidates(['漢'], 0), isNull);
    expect(
      kanaCandidates(['き', 'ゃ'], 0)!.map((c) => c.romaji).take(2).toList(),
      ['kya', 'ki'],
    );
  });

  test('testIsRomajiTarget', () {
    expect(isRomajiTarget('かんじ'), isTrue);
    expect(isRomajiTarget('Tシャツ'), isTrue);
    expect(isRomajiTarget('hello'), isFalse);
    expect(isRomajiTarget('漢字かな'), isFalse);
  });

  test('testGuide', () {
    expect(
      romajiGuide('かんじ', position: 0, typed: '', pending: ''),
      const RomajiGuide(typed: '', rest: 'kanji'),
    );
    expect(
      romajiGuide('しゃしん', position: 0, typed: 's', pending: 's'),
      const RomajiGuide(typed: 's', rest: 'hashinn'),
    );
    expect(
      romajiGuide('しゃしん', position: 0, typed: 'sy', pending: 'sy'),
      const RomajiGuide(typed: 'sy', rest: 'ashinn'),
    );
    expect(
      romajiGuide('きって', position: 1, typed: 'ki', pending: ''),
      const RomajiGuide(typed: 'ki', rest: 'tte'),
    );
    expect(
      romajiGuide('かんじ', position: 1, typed: 'kan', pending: 'n'),
      const RomajiGuide(typed: 'kan', rest: 'ji'),
    );
    expect(
      romajiGuide('かんな', position: 1, typed: 'ka', pending: ''),
      const RomajiGuide(typed: 'ka', rest: 'nnna'),
    );
    expect(
      romajiGuide('コーヒー', position: 0, typed: '', pending: ''),
      const RomajiGuide(typed: '', rest: 'ko-hi-'),
    );
    expect(romajiGuide('漢字', position: 0, typed: '', pending: ''), isNull);
  });

  test('testOtherWordsKeepOnlyCorrectCharacters', () {
    final list = words(['go']);
    final s = typeInput(TypingSession(), list, 'gx', 100);
    expect(s.input, 'g');
    expect(s.mistakes, 1);
    expect(s.missed, isTrue);
  });

  test('testSpellingsForTheExplanation', () {
    expect(romajiSpellings('し'), ['shi', 'si', 'ci']);
    expect(romajiSpellings('ー'), ['-']);
    expect(romajiExamples.every((e) => romajiSpellings(e).isNotEmpty), isTrue);
    expect(romajiSyllabicN.kana, 'ん');
    expect(romajiSmallTsu.kana, 'っ');
  });
}
