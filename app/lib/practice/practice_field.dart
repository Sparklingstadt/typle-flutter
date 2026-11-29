import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'input_gate.dart';

/// 練習欄。変換中の文字は判定せず、確定したものだけを [onCommit] に渡す。
/// [onCommit] は判定したあとの判定済みの入力を同期で返し、欄はすぐそれに戻す（次の更新が来るまで
/// 待たない）。判定が入力を変えなくても（間違いなど）戻す。[judged] が親から変わったときも、変換中でなければ
/// 欄をそれに合わせる。
class PracticeField extends StatefulWidget {
  final String judged;
  final String Function(String committed) onCommit;
  final VoidCallback onEscape;
  final VoidCallback? onReturn;
  final void Function(bool composing) onComposingChange;
  final TextInputType? keyboardType;
  final FocusNode? focusNode;

  const PracticeField({
    super.key,
    required this.judged,
    required this.onCommit,
    required this.onEscape,
    this.onReturn,
    required this.onComposingChange,
    this.keyboardType,
    this.focusNode,
  });

  @override
  State<PracticeField> createState() => _PracticeFieldState();
}

class _PracticeFieldState extends State<PracticeField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.judged,
  );
  /// 判定済みの入力。[onCommit] の戻り値か、親から渡された [PracticeField.judged]。
  late String _judged = widget.judged;
  bool _wasComposing = false;
  bool _resetting = false;

  /// 直前に見た欄の文字列。選択だけが変わったときは判定しない。
  late String _lastText = widget.judged;

  @override
  void initState() {
    super.initState();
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
    if (widget.judged != oldWidget.judged) {
      _judged = widget.judged;
    }
    _syncToJudged();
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
          widget.onReturn!();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: TextField(
        controller: _controller,
        focusNode: widget.focusNode,
        keyboardType: widget.keyboardType,
        autocorrect: false,
        enableSuggestions: false,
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
