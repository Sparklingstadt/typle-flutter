import 'package:flutter_test/flutter_test.dart';
import 'package:typle/practice/practice_keyboard.dart';
import 'package:typle_core/typle_core.dart';

List<Word> words(List<String> inputs) => [
  for (final i in inputs) Word(display: i, input: i),
];

void main() {
  test('英字・数字・記号だけのリストは入力方式を使わない', () {
    expect(
      needsInputMethod(words(['apple', 'ls -la', 'git commit -m "x"'])),
      isFalse,
    );
  });

  test('アクセント付きのラテン文字だけなら入力方式を使わない', () {
    expect(needsInputMethod(words(['café', 'Straße', 'mañana'])), isFalse);
  });

  test('かな・漢字・中国語・キリル文字・ハングルを含むと入力方式を使う', () {
    expect(needsInputMethod(words(['apple', '漢字'])), isTrue);
    expect(needsInputMethod(words(['你好'])), isTrue);
    expect(needsInputMethod(words(['привет'])), isTrue);
    expect(needsInputMethod(words(['안녕'])), isTrue);
  });

  test('かなだけのリストはローマ字で打つので入力方式を使わない', () {
    expect(needsInputMethod(words(['しんかんせん', 'ちゃわん', 'がっこう'])), isFalse);
  });

  test('かなと漢字が混ざったリストは入力方式を使う', () {
    expect(needsInputMethod(words(['しんかんせん', '漢字'])), isTrue);
  });

  test('空のリストは入力方式を使わない', () {
    expect(needsInputMethod(const []), isFalse);
  });
}
