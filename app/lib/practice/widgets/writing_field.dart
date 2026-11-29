import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/typle_colors.dart';
import '../../l10n/app_localizations.dart';

/// OS の手書き入力（iPad のスクリブル・Android のペン入力・手書きキーボード）で 1 語を書く欄。
/// 変換中の文字は判定に渡さず、確定した欄の文字だけを [onChanged] に渡す。Return は変換中でないときだけ
/// [onSubmitted]、Esc は変換中でないときだけ [onEscape]。[wordKey] が変わったら欄を空にする。
class WritingField extends StatefulWidget {
  const WritingField({
    super.key,
    required this.wordKey,
    required this.onChanged,
    required this.onSubmitted,
    required this.onComposingChange,
    required this.onEscape,
    this.focusNode,
    this.error = false,
  });

  final Object wordKey;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final ValueChanged<bool> onComposingChange;
  final VoidCallback onEscape;
  final FocusNode? focusNode;

  /// 判定で合わなかったあと、枠を赤にする。
  final bool error;

  @override
  State<WritingField> createState() => _WritingFieldState();
}

class _WritingFieldState extends State<WritingField> {
  final _controller = TextEditingController();
  var _lastText = '';
  var _wasComposing = false;
  var _resetting = false;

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
  void didUpdateWidget(WritingField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.wordKey != oldWidget.wordKey) {
      _reset();
    }
  }

  bool get _composing {
    final range = _controller.value.composing;
    return range.isValid && !range.isCollapsed;
  }

  /// 次の語に進んだので、変換中でも欄を空にする（古い文字が新しい語に判定されないように）。
  void _reset() {
    final wasComposing = _wasComposing;
    _resetting = true;
    _lastText = '';
    _wasComposing = false;
    _controller.value = TextEditingValue.empty;
    _resetting = false;
    if (wasComposing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.onComposingChange(false);
        }
      });
    }
  }

  void _changed() {
    if (_resetting) {
      return;
    }
    final composing = _composing;
    final text = _controller.text;
    if (composing != _wasComposing) {
      _wasComposing = composing;
      widget.onComposingChange(composing);
    } else if (text == _lastText) {
      // 選択だけが変わった。
      return;
    }
    if (composing) {
      return;
    }
    if (text != _lastText) {
      _lastText = text;
      widget.onChanged(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final error = TypleColors.of(context).destructive;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (node, event) {
        // 変換中の Esc は入力方式のもの。握りつぶさず渡す。
        if (_composing || event is! KeyDownEvent) {
          return KeyEventResult.ignored;
        }
        if (event.logicalKey == LogicalKeyboardKey.escape) {
          widget.onEscape();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: TextField(
        controller: _controller,
        focusNode: widget.focusNode,
        // 既定の done は欄のフォーカスを外すので、練習中は保つ。
        onEditingComplete: () {},
        onSubmitted: (_) {
          if (!_composing) {
            widget.onSubmitted(_controller.text);
          }
        },
        stylusHandwritingEnabled: true,
        autocorrect: false,
        // 手書きのキーボードも入力方式なので、候補は切らない。
        enableSuggestions: true,
        smartDashesType: SmartDashesType.disabled,
        smartQuotesType: SmartQuotesType.disabled,
        textCapitalization: TextCapitalization.none,
        enableInteractiveSelection: false,
        contextMenuBuilder: (context, state) => const SizedBox.shrink(),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 22),
        decoration: InputDecoration(
          hintText: l.practiceWritingInput,
          border: const OutlineInputBorder(),
          enabledBorder: widget.error
              ? OutlineInputBorder(borderSide: BorderSide(color: error))
              : null,
          focusedBorder: widget.error
              ? OutlineInputBorder(
                  borderSide: BorderSide(color: error, width: 2),
                )
              : null,
        ),
      ),
    );
  }
}
