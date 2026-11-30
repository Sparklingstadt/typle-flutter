import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typle_core/typle_core.dart';

import '../../design/typle_colors.dart';
import '../../design/widgets/badge.dart';
import '../../design/widgets/callout.dart';
import '../../design/widgets/typle_button.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/error_text.g.dart';
import '../../platform/handwriting_recognizer.dart';
import '../../state/providers.dart';
import '../practice_controller.dart';
import 'typing_practice.dart' show practiceWordSize;
import 'writing_canvas.dart';
import 'writing_field.dart';

/// その言語の手書きのモデルが端末に入っているか。入れたら `ref.invalidate` で読み直す。
final writingModelProvider = FutureProvider.family<bool, WritingLanguage>(
  (ref, language) =>
      ref.read(handwritingRecognizerProvider).isModelReady(language),
);

/// Handwriting の 1 語（Swift 版の `WritingPracticeView`）：書き写す語と、それを書く欄。
/// 書いたものが合えばすぐ次へ。判定（ボタン・Return）で合わないとミス、飛ばすのもミス。
/// 画面に書くときは、手を 0.8 秒止めると黙って読み、合ったときだけ次へ進む。
class WritingPractice extends ConsumerStatefulWidget {
  const WritingPractice({
    super.key,
    required this.list,
    required this.method,
    required this.onRestart,
    required this.onFocusChange,
    required this.onCanvasUnavailable,
    this.focusRequest = 0,
  });

  final WordList list;
  final WritingMethod method;

  /// 欄の Esc：リストの今のモードで最初からやり直す。
  final VoidCallback onRestart;

  /// OS の手書き入力の欄の焦点（外れたら親が時計を止める）。
  final ValueChanged<bool> onFocusChange;

  /// モデルを入れられず OS の手書き入力に替えたとき true、再試行で入れられたとき false。
  final ValueChanged<bool> onCanvasUnavailable;

  /// 親が焦点を戻したいときに増やす（Swift 版の `focusRequest`）。今の書き方の欄に焦点を入れる：
  /// OS の手書き入力なら欄、画面に書くなら Return を受ける欄。
  final int focusRequest;

  @override
  ConsumerState<WritingPractice> createState() => _WritingPracticeState();
}

class _WritingPracticeState extends ConsumerState<WritingPractice> {
  static const _idleDelay = Duration(milliseconds: 800);
  static const _canvasHeight = 200.0;

  List<InkStroke> _strokes = [];

  /// 線を変えるたびに数える。古い線の読み取りを捨てるため。
  var _generation = 0;
  Timer? _reading;

  /// 最後の線を書き終えた時刻。黙って合ったときはここから数える（読み終えた時刻ではなく）。
  double? _strokeEnded;

  /// 判定が読んでいる線。判定をもう一度押しても（Return の押しっぱなしも）1 回だけ数える。
  RecognitionToken? _checking;
  Size _canvasSize = const Size(600, _canvasHeight);

  /// OS の手書き入力の欄の、確定した文字。
  var _text = '';
  var _composing = false;

  final _fieldFocus = FocusNode();
  final _canvasFocus = FocusNode(debugLabel: 'writingCanvas');

  /// モデルをダウンロードしている言語と、入れられなかった言語（言語ごとに持つ）。
  final _downloading = <WritingLanguage>{};
  final _failures = <WritingLanguage, TypleError>{};

  /// 親に最後に知らせた「画面に書くが使えない」。
  var _reportedUnavailable = false;

  /// 画面に書く欄が出ていて Return で判定できるか（build で決める）。
  var _canvasShown = false;

  ProviderSubscription<PracticeState>? _subscription;

  @override
  void initState() {
    super.initState();
    _fieldFocus.addListener(_fieldFocusChanged);
    _subscription = ref.listenManual(practiceProvider, (previous, next) {
      if (previous == null) {
        return;
      }
      // 次の語・やり直し・最初に戻ったときは、書いたものを消す。
      if (previous.session.index != next.session.index ||
          previous.restartCount != next.restartCount ||
          (previous.session.startedAt != null &&
              next.session.startedAt == null)) {
        _clear();
      }
      // 言語が替わったら、その言語のモデルの状態を親に知らせ直す。
      if (previous.language != next.language) {
        _report(_unavailable(next.language));
      }
    });
  }

  @override
  void didUpdateWidget(WritingPractice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.method != widget.method) {
      _clear();
    }
    if (oldWidget.focusRequest != widget.focusRequest) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _focusInput());
    }
  }

  void _focusInput() {
    if (!mounted) {
      return;
    }
    final system =
        widget.method == WritingMethod.system || _unavailable(_language);
    (system ? _fieldFocus : _canvasFocus).requestFocus();
  }

  @override
  void dispose() {
    _reading?.cancel();
    _subscription?.close();
    _fieldFocus.removeListener(_fieldFocusChanged);
    _fieldFocus.dispose();
    _canvasFocus.dispose();
    super.dispose();
  }

  double _now() => ref.read(clockProvider)().millisecondsSinceEpoch.toDouble();

  int _clock() => ref.read(clockProvider)().millisecondsSinceEpoch;

  PracticeController get _controller => ref.read(practiceProvider.notifier);

  void _fieldFocusChanged() => widget.onFocusChange(_fieldFocus.hasFocus);

  RecognitionToken get _token {
    final state = ref.read(practiceProvider);
    return RecognitionToken(
      run: state.restartCount,
      index: state.session.index,
      generation: _generation,
    );
  }

  void _setState(VoidCallback fn) {
    if (mounted) {
      setState(fn);
    } else {
      fn();
    }
  }

  void _clear() {
    _reading?.cancel();
    _setState(() {
      _strokes = [];
      _text = '';
      _generation++;
    });
  }

  // 画面に書く。

  void _strokeStart(InkPoint point) {
    _canvasFocus.requestFocus();
    _reading?.cancel();
    setState(() {
      _generation++;
      _strokes = [
        ..._strokes,
        InkStroke([point]),
      ];
    });
    _controller.beginWriting(now: _now());
  }

  void _strokeUpdate(InkPoint point) {
    if (_strokes.isEmpty) {
      return;
    }
    setState(() {
      _strokes = [
        ..._strokes.take(_strokes.length - 1),
        InkStroke([..._strokes.last.points, point]),
      ];
    });
  }

  void _strokeEnd() {
    _generation++;
    _strokeEnded = _now();
    _readLater();
  }

  /// 手を止めてしばらくしたら読む。書き足すと待ちはやり直し。
  void _readLater() {
    _reading?.cancel();
    _reading = Timer(_idleDelay, () => _read(explicit: false));
  }

  Future<void> _read({required bool explicit}) async {
    final started = _token;
    final pressed = _now();
    if (_strokes.isEmpty) {
      if (explicit) {
        _controller.judgeWritten(
          const [],
          list: widget.list,
          explicit: true,
          now: pressed,
        );
      }
      return;
    }
    if (explicit) {
      if (_checking == started) {
        return;
      }
      _checking = started;
    }
    final language = ref.read(practiceProvider).language;
    final candidates = await ref
        .read(handwritingRecognizerProvider)
        .recognize(List.of(_strokes), language: language, area: _canvasSize);
    if (!mounted || started != _token) {
      return;
    }
    // 黙って合ったときは書き終えた時刻、判定は押した時刻で数える。
    _controller.judgeWritten(
      candidates,
      list: widget.list,
      explicit: explicit,
      now: explicit ? pressed : (_strokeEnded ?? pressed),
    );
  }

  void _undo() {
    if (_strokes.isEmpty) {
      return;
    }
    _reading?.cancel();
    setState(() {
      _strokes = _strokes.sublist(0, _strokes.length - 1);
      _generation++;
    });
    if (_strokes.isNotEmpty) {
      _readLater();
    }
  }

  void _check(WritingMethod method) {
    switch (method) {
      case WritingMethod.canvas:
        _reading?.cancel();
        unawaited(_read(explicit: true));
      case WritingMethod.system:
        // 変換中の文字はまだ書いていない（欄の Return も確定を待つ）。
        if (_composing) {
          return;
        }
        _controller.judgeWritten(
          [_text],
          list: widget.list,
          explicit: true,
          now: _now(),
        );
    }
  }

  void _skip() {
    _reading?.cancel();
    _controller.skip(list: widget.list, now: _now());
  }

  // OS の手書き入力。

  void _fieldChanged(String value) {
    _text = value;
    if (value.isNotEmpty) {
      _controller.beginWriting(now: _now());
    }
    _controller.judgeWritten(
      [value],
      list: widget.list,
      explicit: false,
      now: _now(),
    );
  }

  void _fieldSubmitted(String value) {
    _text = value;
    _controller.judgeWritten(
      [value],
      list: widget.list,
      explicit: true,
      now: _now(),
    );
  }

  void _composingChanged(bool composing) {
    _composing = composing;
    _controller.setComposing(composing);
  }

  // モデル。

  WritingLanguage get _language => ref.read(practiceProvider).language;

  bool _unavailable(WritingLanguage language) =>
      widget.method == WritingMethod.canvas && _failures.containsKey(language);

  void _report(bool unavailable) {
    if (unavailable == _reportedUnavailable) {
      return;
    }
    _reportedUnavailable = unavailable;
    widget.onCanvasUnavailable(unavailable);
  }

  /// モデルを入れる。入れられなければ OS の手書き入力に替え、再試行で入れられたら画面に書くに戻す。
  /// 結果が届いたときに別の言語を練習していれば、その言語の画面には触らない（状態だけ残す）。
  Future<void> _download(WritingLanguage language) async {
    if (_downloading.contains(language)) {
      return;
    }
    setState(() => _downloading.add(language));
    TypleError? error;
    try {
      await ref.read(handwritingRecognizerProvider).prepareModel(language);
    } on TypleError catch (e) {
      error = e;
    } on Object {
      error = const TypleError('writingModelUnavailable');
    }
    if (!mounted) {
      return;
    }
    if (error == null) {
      // 入ったと確かめ直し終えるまで「ダウンロード中」のままにする。先に外すと、古い「入っていない」で
      // 案内とボタンが一瞬出る。
      ref.invalidate(writingModelProvider(language));
      try {
        await ref.read(writingModelProvider(language).future);
      } on Object {
        // 確かめられなければ、欄の側が案内に戻す。
      }
      if (!mounted) {
        return;
      }
    }
    final current = _language == language;
    final wasUnavailable = current && _unavailable(language);
    setState(() {
      _downloading.remove(language);
      if (error == null) {
        _failures.remove(language);
      } else {
        _failures[language] = error;
      }
    });
    if (!current) {
      return;
    }
    final unavailable = _unavailable(language);
    if (unavailable != wasUnavailable) {
      // 書き方が替わるので、書いたものを消す。
      _clear();
    }
    _report(unavailable);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final state = ref.watch(practiceProvider);
    final words = widget.list.words;
    final word = words[state.session.index.clamp(0, words.length - 1)];
    final language = state.language;

    final failed = _unavailable(language);
    final method = failed ? WritingMethod.system : widget.method;
    final model = widget.method == WritingMethod.canvas && !failed
        ? ref.watch(writingModelProvider(language))
        : null;
    final canvasReady = model?.value == true;
    _canvasShown = method == WritingMethod.canvas && canvasReady;

    final Widget input;
    if (method == WritingMethod.system) {
      input = Column(
        children: [
          if (failed) ...[_failure(l, c, language), const SizedBox(height: 12)],
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: WritingField(
              wordKey:
                  '${widget.list.id}:${state.session.index}:'
                  '${state.restartCount}',
              focusNode: _fieldFocus,
              error: state.writingFeedback != null,
              onChanged: _fieldChanged,
              onSubmitted: _fieldSubmitted,
              onComposingChange: _composingChanged,
              onEscape: widget.onRestart,
            ),
          ),
        ],
      );
    } else if (model == null || model.isLoading && !model.hasValue) {
      input = const SizedBox(
        height: _canvasHeight,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    } else if (!canvasReady) {
      input = _downloadCard(l, c, language);
    } else {
      input = ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: SizedBox(
          height: _canvasHeight,
          child: LayoutBuilder(
            builder: (context, constraints) {
              _canvasSize = Size(constraints.maxWidth, _canvasHeight);
              return WritingCanvas(
                strokes: _strokes,
                onStrokeStart: _strokeStart,
                onStrokeUpdate: _strokeUpdate,
                onStrokeEnd: _strokeEnd,
                clock: _clock,
                error: state.writingFeedback != null,
              );
            },
          ),
        ),
      );
    }

    final body = Column(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 160),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (word.annotation.isNotEmpty) ...[
                    Text(
                      word.annotation,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: c.foreground),
                    ),
                    const SizedBox(height: 14),
                  ],
                  Semantics(
                    container: true,
                    label: l.practiceWritingCopyThis(word.display),
                    excludeSemantics: true,
                    child: Text(
                      word.display,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: practiceWordSize(word.display),
                        fontWeight: FontWeight.w500,
                        color: c.foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
          child: Column(
            children: [
              input,
              const SizedBox(height: 12),
              _buttons(l, method),
              const SizedBox(height: 12),
              _feedback(l, c, state.writingFeedback, method),
            ],
          ),
        ),
      ],
    );

    if (method != WritingMethod.canvas) {
      return body;
    }
    // 画面に書くときは Return で判定する（OS の手書き入力の欄は Return を自分で受ける）。
    return Focus(
      focusNode: _canvasFocus,
      autofocus: true,
      // 欄全体を 1 つの読み上げにまとめない。
      includeSemantics: false,
      onKeyEvent: (node, event) {
        // 欄が出ていて、ボタンなどほかの子に焦点がないときだけ。焦点のあるボタンの Enter はそのボタンのもの。
        if (event is KeyUpEvent || !_canvasShown || !node.hasPrimaryFocus) {
          return KeyEventResult.ignored;
        }
        final key = event.logicalKey;
        if (key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter) {
          _check(WritingMethod.canvas);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: body,
    );
  }

  Widget _buttons(AppLocalizations l, WritingMethod method) {
    Widget label(IconData icon, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [Icon(icon, size: 16), const SizedBox(width: 6), Text(text)],
    );
    // 欄がまだ出ていない（モデルの案内のあいだ）は、判定も飛ばすも効かせない（Return と同じ）。
    final blocked = method == WritingMethod.canvas && !_canvasShown;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        if (method == WritingMethod.canvas) ...[
          TypleButton(
            key: const Key('writingUndo'),
            variant: TypleButtonVariant.outline,
            onPressed: _strokes.isEmpty ? null : _undo,
            child: label(Icons.undo, l.practiceWritingUndo),
          ),
          TypleButton(
            key: const Key('writingClear'),
            variant: TypleButtonVariant.outline,
            onPressed: _strokes.isEmpty ? null : _clear,
            child: label(
              Icons.cleaning_services_outlined,
              l.practiceWritingClear,
            ),
          ),
        ],
        TypleButton(
          key: const Key('writingCheck'),
          onPressed: blocked ? null : () => _check(method),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.practiceWritingCheck),
              const SizedBox(width: 8),
              const Kbd('Return'),
            ],
          ),
        ),
        TypleButton(
          key: const Key('writingSkip'),
          variant: TypleButtonVariant.ghost,
          onPressed: blocked ? null : _skip,
          child: label(Icons.fast_forward_outlined, l.practiceWritingSkip),
        ),
      ],
    );
  }

  Widget _feedback(
    AppLocalizations l,
    TypleColors c,
    WritingFeedback? feedback,
    WritingMethod method,
  ) {
    Widget error(String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.error_outline, size: 14, color: c.destructive),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: c.destructive,
            ),
          ),
        ),
      ],
    );
    final child = switch (feedback) {
      WritingRead(:final text) => error(l.practiceWritingRead(text)),
      WritingUnreadable() => error(l.practiceWritingUnreadable),
      null => Text(
        method == WritingMethod.canvas
            ? l.practiceWritingCanvasHint
            : l.practiceWritingSystemHint,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: c.mutedForeground,
        ),
      ),
    };
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 20),
      child: Semantics(liveRegion: true, child: child),
    );
  }

  Widget _downloadCard(
    AppLocalizations l,
    TypleColors c,
    WritingLanguage language,
  ) {
    final downloading = _downloading.contains(language);
    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: 720,
        minHeight: _canvasHeight,
      ),
      child: Callout(
        tone: CalloutTone.muted,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l.practiceWritingModelDescription,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: c.foreground),
                ),
                const SizedBox(height: 16),
                if (downloading)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Column(
                      children: [
                        // ML Kit は進み具合を返さないので、終わりのない進み表示。
                        const LinearProgressIndicator(),
                        const SizedBox(height: 8),
                        Text(
                          l.practiceWritingModelDownloading,
                          style: TextStyle(
                            fontSize: 13,
                            color: c.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  TypleButton(
                    key: const Key('writingModelDownload'),
                    onPressed: () => _download(language),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.download, size: 16),
                        const SizedBox(width: 6),
                        Text(l.practiceWritingModelDownload),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _failure(AppLocalizations l, TypleColors c, WritingLanguage language) {
    final error = _failures[language];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Callout(
        tone: CalloutTone.destructive,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Text(
                l.practiceWritingModelFailed,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: c.foreground,
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 4),
                Text(
                  errorText(l, error),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: c.destructive),
                ),
              ],
              const SizedBox(height: 10),
              if (_downloading.contains(language))
                const SizedBox(width: 240, child: LinearProgressIndicator())
              else
                TypleButton(
                  key: const Key('writingModelRetry'),
                  variant: TypleButtonVariant.outline,
                  size: TypleButtonSize.sm,
                  onPressed: () => _download(language),
                  child: Text(l.practiceWritingModelRetry),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
