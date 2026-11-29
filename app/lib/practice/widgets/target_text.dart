import 'package:flutter/material.dart';
import 'package:typle_core/typle_core.dart';

import '../../design/typle_colors.dart';

/// 打つ文字を、打った分だけ色分けして見せる（Web 版の TargetText）。合っていれば緑、次の文字には下線、
/// 最初の間違いから先は赤、残りは灰色。余分に打った文字は取り消し線で後ろに付ける。
/// `concealed`（思い出して打つ）では、まだ打っていない文字を「＿」にして、答えの長さだけを見せる。
class TargetText extends StatelessWidget {
  const TargetText({
    super.key,
    required this.comparison,
    required this.size,
    this.concealed = false,
  });

  final InputComparison comparison;
  final double size;
  final bool concealed;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    final style = TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w500,
      height: 1.25,
    );
    final characters = comparison.characters;
    final shown = concealed
        ? concealCharacters(characters, comparison.states)
        : characters;
    // 隠した答えは見えるとおりに読み上げ、答えを明かさない。
    return Semantics(
      label: shown.join(),
      excludeSemantics: true,
      child: Wrap(
        alignment: WrapAlignment.center,
        runSpacing: size * 0.15,
        children: [
          for (var i = 0; i < characters.length; i++)
            // 「＿」には少し間をあけ、隠れた答えの文字数を数えられるようにする。
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: shown[i] == characters[i] ? 0 : size * 0.08,
              ),
              child: _character(shown[i], comparison.states[i], style, c),
            ),
          for (final extra in comparison.extra)
            DecoratedBox(
              decoration: BoxDecoration(
                color: c.destructiveSoft,
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(
                extra,
                style: style.copyWith(
                  color: c.destructive,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _character(
    String text,
    CharacterState state,
    TextStyle style,
    TypleColors c,
  ) {
    switch (state) {
      case CharacterState.done:
        return Text(text, style: style.copyWith(color: c.success));
      case CharacterState.pending:
        return Text(text, style: style.copyWith(color: c.pending));
      case CharacterState.error:
        return DecoratedBox(
          decoration: BoxDecoration(
            color: c.destructiveSoft,
            borderRadius: BorderRadius.circular(3),
          ),
          child: Text(text, style: style.copyWith(color: c.destructive)),
        );
      case CharacterState.current:
      case CharacterState.currentError:
        final ok = state == CharacterState.current;
        return DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: ok ? c.foreground : c.destructive,
                width: size * 0.06 < 3 ? 3 : size * 0.06,
              ),
            ),
          ),
          child: Text(
            text,
            style: style.copyWith(color: ok ? c.foreground : c.pending),
          ),
        );
    }
  }
}
