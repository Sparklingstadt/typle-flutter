import 'dart:async';

import 'package:flutter/material.dart';

import '../../design/typle_colors.dart';

/// 自分で打ち込まれていく見出し（Swift 版の `TypedHeading`）。読み上げは全文。動きを減らす設定のときは、
/// 最初から全部出す。1 文字ずつ進め、打ち終わるとタイマーは止まる（画面が落ち着き、UI テストが押せる）。
class TypedHeading extends StatefulWidget {
  const TypedHeading({super.key, required this.text});

  final String text;

  @override
  State<TypedHeading> createState() => _TypedHeadingState();
}

class _TypedHeadingState extends State<TypedHeading> {
  Timer? _timer;

  /// 出している文字の数。最初の 1 文字はすぐに出す。
  int _count = 1;

  List<int> get _runes => widget.text.runes.toList();

  /// 一文字ごとの時間：40ms。長い文は全体で 1 秒に収める。
  Duration get _step {
    final n = _runes.length;
    final ms = n == 0 ? 40.0 : (1000 / n < 40 ? 1000 / n : 40.0);
    return Duration(microseconds: (ms * 1000).round());
  }

  int _shown(bool reduced) {
    final n = _runes.length;
    return reduced || _count > n ? n : _count;
  }

  bool _reduced() => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _sync() {
    _timer?.cancel();
    _timer = null;
    if (_reduced() || _count >= _runes.length) {
      return;
    }
    _timer = Timer.periodic(_step, (_) {
      setState(() => _count++);
      if (_count >= _runes.length) {
        _timer?.cancel();
        _timer = null;
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(TypedHeading old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) {
      _count = 1;
      _sync();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    final runes = _runes;
    final shown = _shown(_reduced());
    return Semantics(
      header: true,
      label: widget.text,
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: c.foreground,
            height: 1.25,
          ),
          children: [
            TextSpan(text: String.fromCharCodes(runes.take(shown))),
            // 残りは色で隠して、行の折り返しが打つ間に変わらないようにする。
            TextSpan(
              text: String.fromCharCodes(runes.skip(shown)),
              style: const TextStyle(color: Colors.transparent),
            ),
            TextSpan(
              text: '▏',
              style: TextStyle(color: c.primary),
            ),
          ],
        ),
      ),
    );
  }
}
