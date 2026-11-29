import 'package:flutter/material.dart';

import '../typle_colors.dart';

/// 押すキー（Swift 版の `KeyCap`、Web 版の font-mono の `<kbd>`）。入力の画面の表や簡易入力のヒントに使う。
class KeyCap extends StatelessWidget {
  const KeyCap(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: c.muted,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: c.border),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontFamily: 'monospace',
          color: c.foreground,
        ),
      ),
    );
  }
}
