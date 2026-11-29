import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'input_gate.dart';

/// 練習欄。変換中の文字は判定せず、確定したものだけを [onCommit] に渡す。
/// [onCommit] は判定したあとの判定済みの入力を同期で返し、欄はすぐそれに戻す（次の更新が来るまで
/// 待たない）。判定が入力を変えなくても（間違いなど）戻す。[judged] が親から変わったときは、変換中でも
/// 欄をそれに合わせ、変換は捨てる。[wordKey] が変わったときも同じ。Return は [onReturn] の1つの経路
/// （IME の done → `onSubmitted`）だけで受け、変換中は呼ばない。
class PracticeField extends StatefulWidget {
  final String judged;

  /// 練習中の単語を区別する値。変わったら、[judged] が同じでも欄を戻して変換を捨てる。
  final Object? wordKey;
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
    this.wordKey,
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

  /// 欄を戻して捨てた変換の文字列（捨てた欄の全体と、[_judged] に変換中の部分を足したもの）。
  /// 入力方式がこれをそのまま送り直す・確定してくるときは、新しい語の入力として判定しない。
  /// 送り直しは戻した直後に来るので、[_discardedWindow] だけ待つ。それ以降は、同じ文字を打ち直した
  /// ものとして普通に判定する（内容では送り直しと打ち直しを区別できない）。
  Set<String>? _discarded;
  Timer? _discardedTimer;
  static const _discardedWindow = Duration(milliseconds: 300);

  void _clearDiscarded() {
    _discarded = null;
    _discardedTimer?.cancel();
    _discardedTimer = null;
  }

  bool _resetting = false;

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
    _discardedTimer?.cancel();
    _controller.removeListener(_changed);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(PracticeField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 直前の判定の戻り値と同じなら、ただの反映。違えば親が判定済みの入力を変えた（やり直し・
    // 別の語など）ので、変換中でも欄を戻して変換を捨てる。古い入力が新しい語に判定されないように。
    // 単語だけが変わった（judged は同じ）ときも同じ。両方変わっても戻すのは1回。
    if (widget.judged != _judged || widget.wordKey != oldWidget.wordKey) {
      _judged = widget.judged;
      _resetField();
      return;
    }
    _syncToJudged();
  }

  /// 変換中でも欄を [_judged] に戻し、変換を捨てる。
  void _resetField() {
    final wasComposing = _wasComposing;
    if (wasComposing) {
      final value = _controller.value;
      _discarded = {
        value.text,
        _judged + value.composing.textInside(value.text),
      };
      _discardedTimer?.cancel();
      _discardedTimer = Timer(_discardedWindow, _clearDiscarded);
    } else {
      _clearDiscarded();
    }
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
    final discarded = _discarded;
    if (discarded != null) {
      if (discarded.contains(text)) {
        // 捨てた変換の送り直し（変換中のまま待つ）か確定。判定に渡さず、確定なら欄を戻す。
        _lastText = text;
        if (composing != _wasComposing) {
          _wasComposing = composing;
          widget.onComposingChange(composing);
        }
        if (!composing) {
          _clearDiscarded();
          _syncToJudged();
        }
        return;
      }
      // 選択だけの変化（欄が判定済みの入力のまま）では、まだ捨てた変換を待つ。
      if (text != _judged) {
        _clearDiscarded();
      }
    }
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
        // 変換中の Esc は入力方式のもの。握りつぶさず渡す。Return は扱わない（onSubmitted に
        // IME の確定の動作として来る。ハードウェアの Return も同じ経路）。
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
        // 入力方式の可否が変わったら作り直し、IME につなぎ直す。Android はつないだままの欄の種類
        // （候補なし＝表示するパスワード）を変えても Gboard に伝えないため。
        key: ValueKey(widget.allowInputMethod),
        controller: _controller,
        // 既定の done は欄のフォーカスを外すので、練習中は保つ。
        onEditingComplete: () {},
        onSubmitted: (_) {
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
