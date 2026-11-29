import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'input_gate.dart';

/// 練習欄。変換中の文字は判定せず、確定したものだけを [onCommit] に渡す。
/// 判定のあと [judged]（判定済みの入力）が変わらなくても、欄を [judged] に戻す。
class PracticeField extends StatefulWidget {
  final String judged;
  final void Function(String committed) onCommit;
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
    _syncToJudged();
  }

  bool get _composing {
    final range = _controller.value.composing;
    return range.isValid && !range.isCollapsed;
  }

  /// 変換中は戻さない（変換が消える）。
  void _syncToJudged() {
    if (_composing || _controller.text == widget.judged) {
      return;
    }
    _resetting = true;
    _lastText = widget.judged;
    _controller.value = TextEditingValue(
      text: widget.judged,
      selection: TextSelection.collapsed(offset: widget.judged.length),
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
    _lastText = text;
    final action = gate(
      judged: widget.judged,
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
        widget.onCommit(committed);
        // 親が judged を変えなかったとき（間違いなど）も欄を戻す。
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _syncToJudged();
          }
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (!_composing) {
            widget.onEscape();
          }
        },
        const SingleActivator(LogicalKeyboardKey.enter): () {
          if (!_composing) {
            widget.onReturn?.call();
          }
        },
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
