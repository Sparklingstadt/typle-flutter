import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'input_gate.dart';

/// 練習欄。変換中の文字は判定せず、確定したものだけを [onCommit] に渡す。
/// [onCommit] は判定したあとの判定済みの入力を同期で返し、欄はすぐそれに戻す（次の更新が来るまで
/// 待たない）。判定が入力を変えなくても（間違いなど）戻す。[judged] が親から変わったときは、変換中でも
/// 欄をそれに合わせ、変換は捨てる。
class PracticeField extends StatefulWidget {
  final String judged;
  final String Function(String committed) onCommit;
  final VoidCallback onEscape;
  final VoidCallback? onReturn;
  final void Function(bool composing) onComposingChange;
  final TextInputType? keyboardType;
  final FocusNode? focusNode;

  /// 日本語入力などの入力方式を使えるようにするか（`needsInputMethod` で決める）。false なら候補を切る。
  final bool allowInputMethod;

  const PracticeField({
    super.key,
    required this.judged,
    required this.onCommit,
    required this.onEscape,
    this.onReturn,
    required this.onComposingChange,
    this.keyboardType,
    this.focusNode,
    this.allowInputMethod = false,
  });

  @override
  State<PracticeField> createState() => _PracticeFieldState();
}

class _PracticeFieldState extends State<PracticeField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.judged,
  );

  /// 判定済みの入力。[onCommit] の戻り値か、親から渡された [PracticeField.judged]。
  late String _judged;
  bool _wasComposing = false;
  bool _resetting = false;

  /// 実機の Return を Focus で処理した時刻。同じ押下が onSubmitted にも来て二重に呼ばないため。
  DateTime? _returnHandledAt;

  /// 直前に見た欄の文字列。選択だけが変わったときは判定しない。
  late String _lastText;

  @override
  void initState() {
    super.initState();
    _judged = widget.judged;
    _lastText = widget.judged;
    _controller.addListener(_changed);
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(PracticeField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 直前の判定の戻り値と同じなら、ただの反映。違えば親が判定済みの入力を変えた（やり直し・
    // 別の語など）ので、変換中でも欄を戻して変換を捨てる。古い入力が新しい語に判定されないように。
    if (widget.judged != _judged) {
      _judged = widget.judged;
      _resetField();
      return;
    }
    _syncToJudged();
  }

  /// 変換中でも欄を [_judged] に戻し、変換を捨てる。
  void _resetField() {
    final wasComposing = _wasComposing;
    _resetting = true;
    _lastText = _judged;
    _wasComposing = false;
    _controller.value = TextEditingValue(
      text: _judged,
      selection: TextSelection.collapsed(offset: _judged.length),
    );
    _resetting = false;
    if (wasComposing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.onComposingChange(false);
        }
      });
    }
  }

  bool get _composing {
    final range = _controller.value.composing;
    return range.isValid && !range.isCollapsed;
  }

  /// 変換中は戻さない（変換が消える）。
  void _syncToJudged() {
    if (_composing || _controller.text == _judged) {
      return;
    }
    _resetting = true;
    _lastText = _judged;
    _controller.value = TextEditingValue(
      text: _judged,
      selection: TextSelection.collapsed(offset: _judged.length),
    );
    _resetting = false;
  }

  void _changed() {
    if (_resetting) {
      return;
    }
    final composing = _composing;
    final text = _controller.text;
    if (text == _lastText && composing == _wasComposing) {
      return;
    }
    final previous = _lastText;
    _lastText = text;
    // 欄は判定のたびに判定済みの入力に戻るので、直前の欄の文字列からの増加で貼り付けを見分ける。
    final action = gate(
      judged: previous,
      text: text,
      composing: composing,
      wasComposing: _wasComposing,
    );
    if (composing != _wasComposing) {
      _wasComposing = composing;
      widget.onComposingChange(composing);
    }
    switch (action) {
      case Wait():
        return;
      case Reject():
        _syncToJudged();
      case Judge(:final committed):
        _judged = widget.onCommit(committed);
        _syncToJudged();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (node, event) {
        // 変換中の Esc・Return は入力方式のもの。握りつぶさず渡す。
        if (_composing || event is! KeyDownEvent) {
          return KeyEventResult.ignored;
        }
        if (event.logicalKey == LogicalKeyboardKey.escape) {
          widget.onEscape();
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.enter &&
            widget.onReturn != null) {
          _returnHandledAt = DateTime.now();
          widget.onReturn!();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: TextField(
        // 入力方式の可否が変わったら作り直し、IME につなぎ直す。Android はつないだままの欄の種類
        // （候補なし＝表示するパスワード）を変えても Gboard に伝えないため。
        key: ValueKey(widget.allowInputMethod),
        controller: _controller,
        // 既定の done は欄のフォーカスを外すので、練習中は保つ。
        onEditingComplete: () {},
        onSubmitted: (_) {
          final at = _returnHandledAt;
          if (at != null &&
              DateTime.now().difference(at) <
                  const Duration(milliseconds: 100)) {
            return;
          }
          if (!_composing) {
            widget.onReturn?.call();
          }
        },
        focusNode: widget.focusNode,
        keyboardType: widget.keyboardType,
        autocorrect: false,
        enableSuggestions: widget.allowInputMethod,
        smartDashesType: SmartDashesType.disabled,
        smartQuotesType: SmartQuotesType.disabled,
        textCapitalization: TextCapitalization.none,
        enableInteractiveSelection: false,
        contextMenuBuilder: (context, state) => const SizedBox.shrink(),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 22),
        decoration: const InputDecoration(border: OutlineInputBorder()),
      ),
    );
  }
}
