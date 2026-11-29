import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

// Swift の RecallPromptTests（typle-r の tests/recallPrompt.test.cjs）を写したもの。
void main() {
  test('testRecallPrompt', () {
    const cases = [
      ('apple', 'apple', 'apple / りんご', 'りんご'),
      ('苹果', 'pingguo', 'píngguǒ / りんご', 'りんご'),
      ('阿富汗', 'afuhan', 'Āfùhàn / アフガニスタン', 'アフガニスタン'),
      ('cp -r src dst', 'cp -r src dst', 'cp：ファイルをコピー', '＿＿：ファイルをコピー'),
      ('git status', 'git status', 'Git の状態を見る', '＿＿ の状態を見る'),
      ('42601', '42601', 'syntax_error：構文エラー', 'syntax_error：構文エラー'),
      ('ls', 'ls', 'ls', ''),
      ('hello', 'hello', '', ''),
    ];
    for (final (display, input, annotation, expected) in cases) {
      expect(
        recallPrompt(
          Word(display: display, input: input, annotation: annotation),
        ),
        expected,
        reason: annotation,
      );
    }
  });

  test('testLongerCandidateWinsAndAccentsAreKeptWhereNotReplaced', () {
    expect(
      recallPrompt(
        const Word(
          display: 'cp',
          input: 'cp -r src dst',
          annotation: 'cp -r src dst と cp を使う',
        ),
      ),
      '＿＿ と ＿＿ を使う',
    );
    expect(
      recallPrompt(const Word(display: 'x', input: 'x', annotation: 'Éx は x')),
      'Éx は x',
    );
  });

  test('testAccentedTextIsReplacedWholeWithItsMarks', () {
    // The answer is found in the folded text and replaced in the original, accents and all.
    expect(
      recallPrompt(
        const Word(display: 'x', input: 'cafe', annotation: 'Café au lait'),
      ),
      '＿＿ au lait',
    );
    expect(
      recallPrompt(
        const Word(display: 'x', input: 'pingguo', annotation: 'píngguǒ：りんご'),
      ),
      '＿＿：りんご',
    );
  });

  test('testRecallDisplayHint', () {
    expect(
      recallDisplayHint(const Word(display: '苹果', input: 'pingguo')),
      '苹果',
    );
    expect(
      recallDisplayHint(
        const Word(display: 'java - version', input: 'java -version'),
      ),
      '',
    );
    expect(recallDisplayHint(const Word(display: 'apple', input: 'apple')), '');
    expect(
      recallDisplayHint(
        const Word(display: '苹果', input: 'pingguo', inputType: 'code'),
      ),
      '',
    );
  });

  // Dart には正規化がないので、NFD の代わりに表（nfcPairs）から分解する。Latin 以外も畳めること。
  test('かなの濁点とキリル文字の記号も、分解して記号を除いて探す', () {
    expect(
      recallPrompt(const Word(display: 'x', input: 'かく', annotation: 'がく：学')),
      '＿＿：学',
    );
    expect(
      recallPrompt(
        const Word(display: 'x', input: 'иди', annotation: 'йди / go'),
      ),
      'go',
    );
  });

  // Swift の NFD はハングルの音節を字母に分ける。
  test('ハングルの音節も字母に分けて探し、元の音節ごと置き換える', () {
    expect(
      recallPrompt(const Word(display: '물', input: '물', annotation: '물：水')),
      '＿＿：水',
    );
    expect(
      recallPrompt(
        const Word(display: 'x', input: '밥', annotation: '밥 / rice'),
      ),
      'rice',
    );
    expect(
      recallPrompt(const Word(display: 'x', input: '사가', annotation: '사각형')),
      '＿＿형',
    );
  });
}
