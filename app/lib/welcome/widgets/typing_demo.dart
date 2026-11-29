import 'dart:async';

import 'package:flutter/material.dart';
import 'package:typle_core/typle_core.dart';

import '../../practice/widgets/target_text.dart';
import '../../practice/widgets/typing_practice.dart' show practiceWordSize;

/// 最初の単語を、練習と同じ見た目で何度も打つ見本（Swift 版の `TypingDemo`）。飾りなので読み上げには出さない。
/// 動きを減らす設定のときは、打ち終わった形で止まる。
class TypingDemo extends StatefulWidget {
  const TypingDemo({super.key, required this.word});

  final Word word;

  @override
  State<TypingDemo> createState() => _TypingDemoState();
}

class _TypingDemoState extends State<TypingDemo> {
  /// 1 文字を打つ間（ms）と、打ち終わった形で止まる間（Swift 版と同じ）。
  static const _perCharacter = 120;
  static const _pause = 1200;

  Timer? _timer;

  /// 打った文字の数。0 から単語の長さまで進み、止まったあとで 0 に戻る。
  int _count = 0;

  bool _reduced() => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  int get _length => widget.word.input.runes.length;

  /// 1 文字ごとに 1 回だけ起きて進める（Swift 版の `.task` と同じ）。あいだは何もしない。
  void _schedule() {
    _timer?.cancel();
    _timer = null;
    if (_reduced()) {
      return;
    }
    _timer = Timer(
      Duration(milliseconds: _count >= _length ? _pause : _perCharacter),
      () {
        if (!mounted) {
          return;
        }
        setState(() => _count = _count >= _length ? 0 : _count + 1);
        _schedule();
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _schedule();
  }

  @override
  void didUpdateWidget(TypingDemo old) {
    super.didUpdateWidget(old);
    if (old.word.input != widget.word.input) {
      _count = 0;
      _schedule();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final word = widget.word;
    final typed = _reduced()
        ? word.input
        : demoProgress(
            word.input,
            elapsed: (_count * _perCharacter).toDouble(),
            perCharacter: _perCharacter.toDouble(),
          );
    final comparison = compareInput(target: word.input, typed: typed);
    final withDisplay = word.display != word.input && word.inputType != 'code';
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (withDisplay) ...[
              Text(
                word.display,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: practiceWordSize(word.display),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              TargetText(comparison: comparison, size: 30),
            ] else
              TargetText(
                comparison: comparison,
                size: practiceWordSize(word.input),
              ),
          ],
        ),
      ),
    );
  }
}
