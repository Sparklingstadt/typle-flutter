import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_digital_ink_recognition/google_mlkit_digital_ink_recognition.dart'
    as mlkit;
import 'package:typle_core/typle_core.dart';

/// 書いた線の 1 点。[t] はミリ秒の時刻（ML Kit の StrokePoint が整数のミリ秒を取る）。
class InkPoint {
  final double x;
  final double y;
  final int t;

  const InkPoint(this.x, this.y, this.t);
}

/// 1 画（指やペンを置いてから離すまで）。
class InkStroke {
  final List<InkPoint> points;

  const InkStroke(this.points);
}

/// ML Kit の言語タグ（対応表は app 側に置く）。
String mlKitLanguageTag(WritingLanguage language) => switch (language) {
  WritingLanguage.en => 'en',
  WritingLanguage.ja => 'ja',
  WritingLanguage.zhHans => 'zh-Hani-CN',
  WritingLanguage.zhHant => 'zh-Hani-TW',
  WritingLanguage.ko => 'ko',
  WritingLanguage.fr => 'fr',
  WritingLanguage.de => 'de',
  WritingLanguage.es => 'es',
  WritingLanguage.ru => 'ru',
  WritingLanguage.cs => 'cs',
};

/// 画を ML Kit の `Ink` に写す。
mlkit.Ink toMlKitInk(List<InkStroke> strokes) {
  final ink = mlkit.Ink();
  ink.strokes = [
    for (final stroke in strokes)
      mlkit.Stroke()
        ..points = [
          for (final p in stroke.points)
            mlkit.StrokePoint(x: p.x, y: p.y, t: p.t),
        ],
  ];
  return ink;
}

/// 手書きを端末の中で読む入口。テストで差し替える。
abstract interface class HandwritingRecognizer {
  /// その言語のモデルが端末に入っているか。
  Future<bool> isModelReady(WritingLanguage language);

  /// モデルを確かめて、なければ入れる。できなければ `TypleError('writingModelUnavailable')`。
  Future<void> prepareModel(WritingLanguage language);

  /// よい順の候補（`writingCandidates` を通した形）。何も読めない・失敗したときは `[]`。
  Future<List<String>> recognize(
    List<InkStroke> strokes, {
    required WritingLanguage language,
    required Size area,
  });
}

class MlKitHandwritingRecognizer implements HandwritingRecognizer {
  final _manager = mlkit.DigitalInkRecognizerModelManager();
  final _recognizers = <WritingLanguage, mlkit.DigitalInkRecognizer>{};

  /// 閉じたあと。届いた読み取りの依頼で、閉じない認識器を作り直さない。
  var _disposed = false;

  @override
  Future<bool> isModelReady(WritingLanguage language) async {
    try {
      return await _manager.isModelDownloaded(mlKitLanguageTag(language));
    } on Object {
      return false;
    }
  }

  @override
  Future<void> prepareModel(WritingLanguage language) async {
    try {
      final tag = mlKitLanguageTag(language);
      if (await _manager.isModelDownloaded(tag)) {
        return;
      }
      if (!await _manager.downloadModel(tag, isWifiRequired: false)) {
        throw const TypleError('writingModelUnavailable');
      }
    } on TypleError {
      rethrow;
    } on Object {
      throw const TypleError('writingModelUnavailable');
    }
  }

  @override
  Future<List<String>> recognize(
    List<InkStroke> strokes, {
    required WritingLanguage language,
    required Size area,
  }) async {
    if (_disposed) {
      return [];
    }
    try {
      final recognizer = _recognizers.putIfAbsent(
        language,
        () => mlkit.DigitalInkRecognizer(
          languageCode: mlKitLanguageTag(language),
        ),
      );
      final candidates = await recognizer.recognize(
        toMlKitInk(strokes),
        context: mlkit.DigitalInkRecognitionContext(
          writingArea: mlkit.WritingArea(
            width: area.width,
            height: area.height,
          ),
        ),
      );
      return writingCandidates([
        [for (final c in candidates) c.text],
      ]);
    } on Object {
      return [];
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    final recognizers = _recognizers.values.toList();
    _recognizers.clear();
    for (final r in recognizers) {
      try {
        await r.close();
      } on Object {
        // 閉じられなくても続ける。
      }
    }
  }
}

final handwritingRecognizerProvider = Provider<HandwritingRecognizer>((ref) {
  final recognizer = MlKitHandwritingRecognizer();
  ref.onDispose(recognizer.dispose);
  return recognizer;
});
