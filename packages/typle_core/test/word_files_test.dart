import 'dart:convert';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

Matcher _error(String key, [Map<String, String> values = const {}]) =>
    throwsA(TypleError(key, values));

void main() {
  test('testCsvFeatures', () {
    expect(
      parseWordFile(
        '\u{feff}display,input,annotation\r\n"日本,Japan",Japan,"one\r\ntwo ""quoted"""\r\n',
        WordFileFormat.csv,
      ),
      [
        const Word(
          display: '日本,Japan',
          input: 'Japan',
          annotation: 'one\r\ntwo "quoted"',
        ),
      ],
    );
    expect(parseWordFile('input\tdisplay\n\nJapan\t日本\n', WordFileFormat.tsv), [
      const Word(display: '日本', input: 'Japan'),
    ]);
    expect(
      parseWordFile(
        'input\tdisplay\tannotation\nJapan\t日本\t"a\tb"',
        WordFileFormat.tsv,
      )[0].annotation,
      'a\tb',
    );
  });

  test('testInvalidFilesFail', () {
    for (final text in [
      'display\nx',
      'input,display,input\na,b,c',
      'input,display,other\na,b,c',
      'input,display',
      'input,display\na,',
      'input,display\na,b,c',
      'input,display\n"a,b',
      'input,display\n"a"x,b',
      'input,display\na"x,b',
    ]) {
      expect(
        () => parseWordFile(text, WordFileFormat.csv),
        throwsA(isA<TypleError>()),
        reason: text,
      );
    }
    expect(
      () => parseWordFile('input,display\nok,yes\nno,', WordFileFormat.csv),
      _error('importFieldRequired', {'line': '3'}),
    );
    expect(
      () =>
          parseWordFile('input,display\n${'a,b\n' * 1001}', WordFileFormat.csv),
      throwsA(
        predicate((e) => e is TypleError && e.key == 'importTooManyRows'),
      ),
    );
    expect(
      () => parseWordFile('a' * (1024 * 1024 + 1), WordFileFormat.csv),
      throwsA(predicate((e) => e is TypleError && e.key == 'importTooLarge')),
    );
  });

  test('testCsvRoundTripKeepsWhitespace', () {
    const words = [
      Word(display: ' 字 ', input: ' zi ', annotation: ' a\r\nb "q"'),
      Word(display: '字', input: 'zi'),
    ];
    expect(parseWordFile(encodeWordCsv(words), WordFileFormat.csv), words);
    expect(WordFileFormat.fromFileName('Words.TSV'), WordFileFormat.tsv);
    expect(WordFileFormat.fromFileName('words.txt'), isNull);
    expect(WordFileFormat.fromFileName('.csv'), isNull);
    expect(WordFileFormat.fromFileName('words'), isNull);
    expect(WordFileFormat.fromFileName('dir.csv/words'), isNull);
  });

  test('parseWordData は UTF-8 以外と大きすぎるファイルを断る', () {
    expect(
      parseWordData(
        Uint8List.fromList(utf8.encode('input,display\na,あ')),
        WordFileFormat.csv,
      ),
      [const Word(display: 'あ', input: 'a')],
    );
    expect(
      () => parseWordData(
        Uint8List.fromList([0x69, 0xFF, 0xFE]),
        WordFileFormat.csv,
      ),
      _error('importFileEncoding'),
    );
    expect(
      () => parseWordData(Uint8List(maxImportBytes + 1), WordFileFormat.csv),
      _error('importTooLarge'),
    );
  });

  group('WordFilenameTests', () {
    test('testRetainsReadableNamesAndRemovesPathAndReservedCharacters', () {
      expect(wordFilename('中国語', format: WordFileFormat.csv), '中国語.csv');
      expect(
        wordFilename('../a:b\\c?', format: WordFileFormat.csv),
        '_a_b_c_.csv',
      );
      expect(wordFilename('...', format: WordFileFormat.csv), 'word-list.csv');
      expect(wordFilename('CON', format: WordFileFormat.csv), '_CON.csv');
      expect(wordFilename('a' * 200, format: WordFileFormat.csv).length, 84);
      expect(wordFilename('中国語', format: WordFileFormat.tsv), '中国語.tsv');
    });

    test('testReplacesEachUnsafeCharacterAndControlCharacter', () {
      expect(
        wordFilename('a<>"|*b', format: WordFileFormat.csv),
        'a_____b.csv',
      );
      expect(
        wordFilename('line\nbreak\ttab', format: WordFileFormat.csv),
        'line_break_tab.csv',
      );
      // パーセント記号はファイル名に使える（Web 版と同じ）。
      expect(wordFilename('100%', format: WordFileFormat.csv), '100%.csv');
    });

    test('testTrimsDotsAndSpacesAtTheEndsOnly', () {
      expect(
        wordFilename(' . my list . ', format: WordFileFormat.csv),
        'my list.csv',
      );
      expect(wordFilename('', format: WordFileFormat.csv), 'word-list.csv');
      // 80 で切ったあとも、点や空白で終わらない。
      expect(
        wordFilename('${'a' * 79} b', format: WordFileFormat.csv),
        '${'a' * 79}.csv',
      );
    });

    test('testPrefixesReservedDeviceNamesInAnyCase', () {
      expect(wordFilename('nul', format: WordFileFormat.csv), '_nul.csv');
      expect(
        wordFilename('Com1.txt', format: WordFileFormat.csv),
        '_Com1.txt.csv',
      );
      expect(
        wordFilename('console', format: WordFileFormat.csv),
        'console.csv',
      );
    });

    test('testCountsEightyLikeJavaScriptAndKeepsWholeCharacters', () {
      // 上限は JavaScript の slice と同じ UTF-16 単位。二つに割れる絵文字は入れない。
      expect(
        wordFilename('😀' * 50, format: WordFileFormat.csv),
        '${'😀' * 40}.csv',
      );
      expect(
        wordFilename('a${'😀' * 50}', format: WordFileFormat.csv),
        'a${'😀' * 39}.csv',
      );
    });

    // Swift にはテストがない：同じ名前に別の拡張子（パックファイルの `typle-pack.json`）。
    test('wordFilename は拡張子を選べる', () {
      expect(
        wordFilename('Linux', extension: 'typle-pack.json'),
        'Linux.typle-pack.json',
      );
      expect(
        wordFilename('...', extension: 'typle-pack.json'),
        'word-list.typle-pack.json',
      );
      expect(
        wordFilename('nul', extension: 'typle-pack.json'),
        '_nul.typle-pack.json',
      );
    });
  });
}
