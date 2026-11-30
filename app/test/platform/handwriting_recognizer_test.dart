import 'package:flutter/services.dart';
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

  group('ML Kit の口は Error でも落ちない（プラグインが null を返したとき）', () {
    const channel = MethodChannel('google_mlkit_digital_ink_recognizer');

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async => null);
    });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('recognize は null の結果（NoSuchMethodError）でも [] を返す', () async {
      final recognizer = MlKitHandwritingRecognizer();
      expect(
        await recognizer.recognize(
          const [
            InkStroke([InkPoint(1, 2, 0)]),
          ],
          language: WritingLanguage.en,
          area: const Size(100, 50),
        ),
        isEmpty,
      );
    });

    test('isModelReady は null の結果（TypeError）でも false', () async {
      expect(
        await MlKitHandwritingRecognizer().isModelReady(WritingLanguage.en),
        isFalse,
      );
    });

    test('prepareModel は Error でも writingModelUnavailable にする', () async {
      await expectLater(
        MlKitHandwritingRecognizer().prepareModel(WritingLanguage.en),
        throwsA(
          isA<TypleError>().having(
            (e) => e.key,
            'key',
            'writingModelUnavailable',
          ),
        ),
      );
    });
  });

  test('dispose のあとの recognize は認識器を作り直さず、[] を返す', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('google_mlkit_digital_ink_recognizer');
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    final recognizer = MlKitHandwritingRecognizer();
    await recognizer.dispose();
    expect(
      await recognizer.recognize(
        const [
          InkStroke([InkPoint(1, 2, 0)]),
        ],
        language: WritingLanguage.en,
        area: const Size(100, 50),
      ),
      isEmpty,
    );
    expect(calls, isEmpty);
  });
}
