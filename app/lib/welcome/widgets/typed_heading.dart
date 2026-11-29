import 'dart:async';

import 'package:flutter/material.dart';

import '../../design/typle_colors.dart';

/// 自分で打ち込まれていく見出し（Swift 版の `TypedHeading`）。読み上げは全文。動きを減らす設定のときは、
/// 最初から全部出す。打ち終わるとタイマーは止まる。
class TypedHeading extends StatefulWidget {
  const TypedHeading({super.key, required this.text});

  final String text;

  @override
  State<TypedHeading> createState() => _TypedHeadingState();
}

class _TypedHeadingState extends State<TypedHeading> {
  static const _period = 20;

  Timer? _timer;
  int _ticks = 0;

  List<int> get _runes => widget.text.runes.toList();

  /// 一文字ごとの時間（ミリ秒）。長い文は全体で 1 秒に収める。
  double get _perCharacter {
    final n = _runes.length;
    return n == 0 ? 40 : (1000 / n < 40 ? 1000 / n : 40);
  }

  int _shown(bool reduced) {
    final n = _runes.length;
    if (reduced) {
      return n;
    }
    final k = (_ticks * _period / _perCharacter).floor() + 1;
    return k < n ? k : n;
  }

  bool _reduced() => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _sync() {
    _timer?.cancel();
    _timer = null;
    if (_reduced() || _shown(false) >= _runes.length) {
      return;
    }
    _timer = Timer.periodic(const Duration(milliseconds: _period), (_) {
      setState(() => _ticks++);
      if (_shown(false) >= _runes.length) {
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
      _ticks = 0;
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
