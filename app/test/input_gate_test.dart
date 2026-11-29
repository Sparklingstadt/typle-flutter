import 'package:flutter_test/flutter_test.dart';
import 'package:typle/practice/input_gate.dart';

void main() {
  test('変換中は待つ', () {
    expect(
      gate(judged: 'ab', text: 'abか', composing: true, wasComposing: true),
      isA<Wait>(),
    );
  });
  test('確定した1文字は判定に渡す', () {
    final a = gate(
      judged: 'ab',
      text: 'abc',
      composing: false,
      wasComposing: false,
    );
    expect((a as Judge).committed, 'abc');
  });
  test('変換の確定で複数文字が一度に増えても判定に渡す', () {
    expect(
      gate(judged: '', text: '漢字', composing: false, wasComposing: true),
      isA<Judge>(),
    );
  });
  test('変換を経ずに2文字以上増えたら拒む', () {
    expect(
      gate(judged: 'a', text: 'abcdef', composing: false, wasComposing: false),
      isA<Reject>(),
    );
  });
  test('削除は判定に渡す', () {
    expect(
      gate(judged: 'abc', text: 'ab', composing: false, wasComposing: false),
      isA<Judge>(),
    );
  });
  test('絵文字1つは1文字として数える', () {
    expect(
      gate(judged: '', text: '😀', composing: false, wasComposing: false),
      isA<Judge>(),
    );
  });
}
