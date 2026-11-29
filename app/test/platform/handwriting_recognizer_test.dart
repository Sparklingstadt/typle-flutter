import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/platform/handwriting_recognizer.dart';
import 'package:typle_core/typle_core.dart';

class _Fake implements HandwritingRecognizer {
  @override
  Future<bool> isModelReady(WritingLanguage language) async => true;

  @override
  Future<void> prepareModel(WritingLanguage language) async {}

  @override
  Future<List<String>> recognize(
    List<InkStroke> strokes, {
    required WritingLanguage language,
    required Size area,
  }) async => ['あ'];
}

void main() {
  test('mlKitLanguageTag は全言語に表のとおりのタグを返す', () {
    const expected = {
      WritingLanguage.en: 'en',
      WritingLanguage.ja: 'ja',
      WritingLanguage.zhHans: 'zh-Hani-CN',
      WritingLanguage.zhHant: 'zh-Hani-TW',
      WritingLanguage.ko: 'ko',
      WritingLanguage.fr: 'fr',
      WritingLanguage.de: 'de',
      WritingLanguage.es: 'es',
      WritingLanguage.ru: 'ru',
      WritingLanguage.cs: 'cs',
    };
    expect(expected.keys.toSet(), WritingLanguage.values.toSet());
    for (final language in WritingLanguage.values) {
      expect(mlKitLanguageTag(language), expected[language]);
    }
  });

  test('toMlKitInk は画と点をそのまま写す', () {
    final ink = toMlKitInk(const [
      InkStroke([InkPoint(1.5, 2.5, 0), InkPoint(3, 4, 16)]),
      InkStroke([InkPoint(5, 6, 100)]),
    ]);
    expect(ink.strokes.length, 2);
    expect(ink.strokes[0].points.map((p) => (p.x, p.y, p.t)), [
      (1.5, 2.5, 0),
      (3.0, 4.0, 16),
    ]);
    expect(ink.strokes[1].points.map((p) => (p.x, p.y, p.t)), [
      (5.0, 6.0, 100),
    ]);
  });

  test('handwritingRecognizerProvider は差し替えられる', () async {
    final container = ProviderContainer(
      overrides: [handwritingRecognizerProvider.overrideWithValue(_Fake())],
    );
    addTearDown(container.dispose);
    final recognizer = container.read(handwritingRecognizerProvider);
    expect(
      await recognizer.recognize(
        const [],
        language: WritingLanguage.ja,
        area: const Size(100, 50),
      ),
      ['あ'],
    );
  });
}
