import 'dart:async';
import 'dart:ui' show Size;

import 'package:typle/platform/handwriting_recognizer.dart';
import 'package:typle_core/typle_core.dart';

/// テストの手書きの読み取り。モデルは [ready] のときある。読み取りは [pending] を完了するまで待つ。
class FakeRecognizer implements HandwritingRecognizer {
  bool ready = true;
  Completer<bool>? readyCompleter;
  final recognized = <List<InkStroke>>[];
  final pending = <Completer<List<String>>>[];
  final preparing = <Completer<void>>[];

  @override
  Future<bool> isModelReady(WritingLanguage language) =>
      readyCompleter?.future ?? Future.value(ready);

  @override
  Future<void> prepareModel(WritingLanguage language) {
    final c = Completer<void>();
    preparing.add(c);
    return c.future;
  }

  @override
  Future<List<String>> recognize(
    List<InkStroke> strokes, {
    required WritingLanguage language,
    required Size area,
  }) {
    recognized.add(List.of(strokes));
    final c = Completer<List<String>>();
    pending.add(c);
    return c.future;
  }
}
