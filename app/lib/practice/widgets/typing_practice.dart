import 'package:flutter/material.dart';
import 'package:typle_core/typle_core.dart';

import '../../design/typle_colors.dart';
import '../../design/widgets/badge.dart';
import '../../design/widgets/typle_button.dart';
import '../../l10n/app_localizations.dart';
import '../practice_controller.dart';
import '../practice_field.dart';
import '../practice_keyboard.dart';
import 'target_text.dart';

/// 打つ単語の大きさ。短いほど大きく、24 文字を超えたら文章の大きさ。
double practiceWordSize(String text) {
  final length = text.runes.length;
  if (length > 24) {
    return 26;
  }
  return length > 10 ? 44 : 64;
}

/// 打つ単語（打った分だけ色分け）と、それを打つ欄。
class TypingPractice extends StatelessWidget {
  const TypingPractice({
    super.key,
    required this.list,
    required this.state,
    required this.focusNode,
    required this.showResume,
    required this.onResume,
    required this.onCommit,
    required this.onEscape,
    required this.onComposingChange,
  });

  final WordList list;
  final PracticeState state;
  final FocusNode focusNode;

  /// 欄がフォーカスを失っているので、再開ボタンを重ねる。
  final bool showResume;
  final VoidCallback onResume;
  final String Function(String committed) onCommit;
  final VoidCallback onEscape;
  final void Function(bool composing) onComposingChange;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final words = list.words;
    final session = state.session;
    final word = words[session.index.clamp(0, words.length - 1)];
    final comparison = compareInput(target: word.input, typed: session.input);
    final guide = romajiGuide(
      word.input,
      position: session.input.runes.length,
      typed: session.romajiTyped,
      pending: session.pendingKana,
    );
    return Column(
      children: [
        Stack(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 208),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (word.annotation.isNotEmpty) ...[
                        Text(
                          word.annotation,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16, color: c.foreground),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (word.display == word.input)
                        TargetText(
                          comparison: comparison,
                          size: practiceWordSize(word.display),
                        )
                      else ...[
                        Text(
                          word.display,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: practiceWordSize(word.display),
                            fontWeight: FontWeight.w500,
                            color: c.foreground,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 10,
                          runSpacing: 6,
                          children: [
                            Pill(
                              height: 22,
                              children: [
                                Text(
                                  l.practiceWordTypeThis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.mutedForeground,
                                  ),
                                ),
                              ],
                            ),
                            TargetText(comparison: comparison, size: 30),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (showResume)
              Positioned.fill(
                child: ColoredBox(
                  color: c.card.withValues(alpha: 0.7),
                  child: Center(
                    child: TypleButton(
                      key: const Key('resume'),
                      size: TypleButtonSize.lg,
                      onPressed: onResume,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.play_arrow, size: 16),
                          const SizedBox(width: 6),
                          Text(l.practiceWordResume),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
          child: Column(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: PracticeField(
                  judged: session.input,
                  wordKey: '${list.id}:${session.index}:${state.restartCount}',
                  focusNode: focusNode,
                  allowInputMethod: needsInputMethod(words),
                  onCommit: onCommit,
                  onEscape: onEscape,
                  onComposingChange: onComposingChange,
                ),
              ),
              if (guide != null) ...[
                const SizedBox(height: 10),
                Semantics(
                  label: '${l.practiceWordRomaji} ${guide.typed}${guide.rest}',
                  excludeSemantics: true,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: guide.typed,
                          style: TextStyle(
                            color: c.mutedForeground.withValues(alpha: 0.7),
                          ),
                        ),
                        TextSpan(
                          text: guide.rest,
                          style: TextStyle(color: c.foreground),
                        ),
                      ],
                      style: const TextStyle(
                        fontSize: 16,
                        fontFamily: 'monospace',
                        letterSpacing: 0.5,
                      ),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              _feedback(l, c, comparison),
            ],
          ),
        ),
      ],
    );
  }

  Widget _feedback(AppLocalizations l, TypleColors c, InputComparison cmp) {
    final session = state.session;
    final errorIndex =
        cmp.errorIndex ?? (session.missed ? session.input.runes.length : null);
    final style = TextStyle(fontSize: 12, color: c.mutedForeground);
    final Widget child;
    if (errorIndex != null) {
      child = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 14, color: c.destructive),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              l.practiceFeedbackMismatch(errorIndex + 1),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: c.destructive,
              ),
            ),
          ),
        ],
      );
    } else if (state.composing) {
      child = Text(l.practiceFeedbackComposing, style: style);
    } else {
      child = Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 6,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Kbd('Backspace'),
              const SizedBox(width: 6),
              Text(l.practiceFeedbackBackspace, style: style),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Kbd('Esc'),
              const SizedBox(width: 6),
              Text(l.practiceFeedbackRestart, style: style),
            ],
          ),
        ],
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 20),
      child: Semantics(liveRegion: true, child: child),
    );
  }
}
