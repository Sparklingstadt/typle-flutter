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
  static const _period = 40;
  static const _perCharacter = 120.0;

  Timer? _timer;
  int _ticks = 0;

  bool _reduced() => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _sync() {
    _timer?.cancel();
    _timer = null;
    if (_reduced()) {
      return;
    }
    _timer = Timer.periodic(const Duration(milliseconds: _period), (_) {
      setState(() => _ticks++);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(TypingDemo old) {
    super.didUpdateWidget(old);
    if (old.word.input != widget.word.input) {
      _ticks = 0;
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
    final cycle = word.input.runes.length * _perCharacter + 1200;
    final typed = _reduced()
        ? word.input
        : demoProgress(
            word.input,
            elapsed: (_ticks * _period) % cycle,
            perCharacter: _perCharacter,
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
