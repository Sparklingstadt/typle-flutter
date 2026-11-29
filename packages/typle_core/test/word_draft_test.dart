import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

// tests/wordDraft.test.cjs の draftProblems と、エディタがそのまわりで頼る振る舞い。
Word word(String display, [String input = '']) =>
    Word(display: display, input: input);
({K key, Word word}) row<K>(K key, Word word) => (key: key, word: word);

void main() {
  test('testListsTheNameFirstThenOneProblemPerWord', () {
    final problems = draftProblems(
      name: ' ',
      words: [
        row('a', word(' ')),
        row('b', word('ls', '  ')),
        row('c', word('ls')),
      ],
    );
    expect(problems, [
      const DraftProblem<String>.name(),
      const DraftProblem.display('a'),
      const DraftProblem.input('b'),
    ]);
  });

  test('testAWordWithAnEmptyDisplayIsOnlyADisplayProblem', () {
    // display を先に見る。空白だけの input は重ねて数えない。
    expect(draftProblems(name: 'list', words: [row(1, word('', ' '))]), [
      const DraftProblem.display(1),
    ]);
  });

  test('testAnEmptyInputMeansTheDisplayAndIsNoProblem', () {
    expect(draftProblems(name: 'list', words: [row(1, word('ls'))]), isEmpty);
  });

  test('testNewlinesCountAsWhitespace', () {
    expect(
      draftProblems(
        name: '\n',
        words: [row(1, word('\t\n')), row(2, word('ls', '\n'))],
      ),
      [
        const DraftProblem<int>.name(),
        const DraftProblem.display(1),
        const DraftProblem.input(2),
      ],
    );
  });

  test('testWhitespaceAroundAWordIsKept', () {
    // 空欄だけが問題。単語は、入力するつもりの空白で始まる・終わることがある。
    expect(
      draftProblems(name: ' list ', words: [row(1, word(' ls ', ' -la'))]),
      isEmpty,
    );
  });
}
