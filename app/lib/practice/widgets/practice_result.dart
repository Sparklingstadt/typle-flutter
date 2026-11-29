import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:typle_core/typle_core.dart';

import '../../design/typle_colors.dart';
import '../../design/widgets/badge.dart';
import '../../design/widgets/callout.dart';
import '../../design/widgets/status_message.dart';
import '../../design/widgets/typle_button.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/error_text.g.dart';
import '../../l10n/format.dart';
import '../practice_controller.dart';

/// 終えた練習の結果（Web 版の PracticeResult）。順位はベスト記録と同じ順なので、1 位だけを更新として
/// 見せる。比べるのは同じ語数の記録だけ。Enter か Esc でもう一度。復習（前の回で間違えた語だけ、またはリストの
/// 苦手な単語だけ）は何とも比べず、記録しない。
class PracticeResult extends StatelessWidget {
  const PracticeResult({
    super.key,
    required this.list,
    required this.session,
    required this.device,
    required this.record,
    required this.saveState,
    required this.saveError,
    required this.onRestart,
    required this.onRetry,
    required this.onChooseList,
    required this.onViewRecords,
    required this.onReview,
    this.mode = PracticeMode.normal,
    this.review,
  });

  final WordList list;
  final TypingSession session;
  final PracticeDevice? device;
  final StoredRecord? record;
  final SaveState saveState;
  final TypleError? saveError;
  final VoidCallback onRestart;
  final VoidCallback onRetry;
  final VoidCallback onChooseList;
  final VoidCallback onViewRecords;

  /// その回の語のうち、渡した語をもう一度練習する（復習）。
  final ValueChanged<List<Word>> onReview;

  /// 復習の回なら、何の復習か。
  final ReviewKind? review;

  /// その回の練習のモード。比べるのは同じモードの記録だけ。
  final PracticeMode mode;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final result = sessionResult(session);
    final compared = compareRun(
      record,
      list.records,
      wordCount: list.words.length,
      saved: saveState == SaveState.saved,
      mode: mode,
    );
    final writing = mode == PracticeMode.writing;
    final kind = compared.kind;
    final isBest = review == null && kind is BestRun;
    final faster = isBest && kind.difference < 0;
    final speed = typingSpeed(session, 0);
    final mistakes = [
      for (final m in session.wordMistakes)
        if (m.index >= 0 && m.index < list.words.length) m,
    ];
    final missed = [for (final m in mistakes) list.words[m.index]];
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            (event.logicalKey == LogicalKeyboardKey.enter ||
                event.logicalKey == LogicalKeyboardKey.numpadEnter ||
                event.logicalKey == LogicalKeyboardKey.escape)) {
          onRestart();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Semantics(
        container: true,
        label: l.practiceResultCompleted(list.name),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    l.practiceResultTitle,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: c.foreground,
                    ),
                  ),
                  if (mode == PracticeMode.recall)
                    Pill(
                      key: const Key('result-mode-recall'),
                      fill: c.primary.withValues(alpha: 0.1),
                      children: [
                        Icon(
                          Icons.psychology_outlined,
                          size: 14,
                          color: c.primary,
                        ),
                        Text(
                          l.practiceRecallResultHeading,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: c.primary,
                          ),
                        ),
                      ],
                    ),
                  if (writing)
                    Pill(
                      key: const Key('result-mode-writing'),
                      fill: c.muted,
                      children: [
                        Text(
                          l.practiceModeWriting,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: c.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  if (isBest)
                    Pill(
                      fill: c.amberSoft,
                      children: [
                        Icon(
                          Icons.emoji_events_outlined,
                          size: 14,
                          color: c.amber,
                        ),
                        Text(
                          l.practiceResultNewBest,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: c.amber,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 12.0;
                  // Handwriting は語ごとに判定するので、1 分あたりの打鍵数の欄がない。
                  final columns = constraints.maxWidth >= 560
                      ? (writing ? 3 : 4)
                      : 2;
                  final width =
                      (constraints.maxWidth - gap * (columns - 1)) / columns;
                  Widget tile(
                    String term,
                    String value,
                    String unit,
                    String note, {
                    bool good = false,
                    IconData? icon,
                    Key? key,
                  }) => SizedBox(
                    width: width,
                    child: _Tile(
                      key: key,
                      term: term,
                      value: value,
                      unit: unit,
                      note: note,
                      good: good,
                      icon: icon,
                    ),
                  );
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      tile(
                        l.practiceResultTime,
                        formatSeconds(result.time),
                        l.practiceResultSeconds,
                        review == null ? _note(l, kind) : '',
                        good: isBest,
                        icon: faster ? Icons.trending_down : null,
                        key: const Key('result-time'),
                      ),
                      tile(
                        l.practiceResultAccuracy,
                        formatNumber(result.accuracy, digits: 2),
                        '%',
                        writing
                            ? l.practiceResultWritingMistakes(result.mistakes)
                            : l.practiceResultMistakes(result.mistakes),
                        key: const Key('result-accuracy'),
                      ),
                      if (!writing)
                        tile(
                          l.practiceResultSpeed,
                          speed == null ? '—' : '$speed',
                          l.practiceResultSpeedUnit,
                          l.practiceResultCorrect(
                            session.attempts - session.mistakes,
                          ),
                          key: const Key('result-speed'),
                        ),
                      tile(
                        l.practiceResultMissedTile,
                        '${missed.length}',
                        l.practiceResultMissedOf(list.words.length),
                        formatDevice(l, device),
                        icon: Icons.keyboard_outlined,
                        key: const Key('result-missed'),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),
              _saveStatus(l, c, compared.rank),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  TypleButton(
                    key: const Key('result-again'),
                    size: TypleButtonSize.lg,
                    onPressed: onRestart,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.replay, size: 16),
                        const SizedBox(width: 8),
                        Text(l.practiceResultAgain),
                        const SizedBox(width: 8),
                        const Kbd('Enter'),
                      ],
                    ),
                  ),
                  if (missed.isNotEmpty)
                    TypleButton(
                      key: const Key('result-review'),
                      variant: TypleButtonVariant.outline,
                      size: TypleButtonSize.lg,
                      onPressed: () => onReview(missed),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.repeat, size: 16),
                          const SizedBox(width: 8),
                          Text(l.practiceResultMissedReview(missed.length)),
                        ],
                      ),
                    ),
                  TypleButton(
                    key: const Key('result-choose-list'),
                    variant: TypleButtonVariant.outline,
                    size: TypleButtonSize.lg,
                    onPressed: onChooseList,
                    child: Text(l.practiceResultChooseList),
                  ),
                  TypleButton(
                    key: const Key('result-view-records'),
                    variant: TypleButtonVariant.ghost,
                    size: TypleButtonSize.lg,
                    onPressed: onViewRecords,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(l.practiceResultViewRecords),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward, size: 14),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              MissedWordsView(
                words: list.words,
                mistakes: mistakes,
                writing: writing,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _saveStatus(AppLocalizations l, TypleColors c, int rank) {
    if (review != null && saveState != SaveState.failed) {
      return Text(
        review == ReviewKind.weak && mode != PracticeMode.writing
            ? l.practiceResultReviewNoteWeak
            : l.practiceResultReviewNote,
        key: const Key('result-review-note'),
        style: TextStyle(fontSize: 14, color: c.mutedForeground),
      );
    }
    switch (saveState) {
      case SaveState.failed:
        return Callout(
          tone: CalloutTone.destructive,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusMessage.error(l.practiceResultSaveFailed),
                if (saveError != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    errorText(l, saveError!),
                    style: TextStyle(fontSize: 12, color: c.mutedForeground),
                  ),
                ],
                const SizedBox(height: 10),
                TypleButton(
                  key: const Key('result-retry'),
                  variant: TypleButtonVariant.outline,
                  onPressed: onRetry,
                  child: Text(l.practiceResultRetry),
                ),
              ],
            ),
          ),
        );
      case SaveState.idle:
      case SaveState.saving:
        return Row(
          children: [
            Icon(Icons.sync, size: 14, color: c.mutedForeground),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                l.practiceResultSaving,
                style: TextStyle(fontSize: 14, color: c.mutedForeground),
              ),
            ),
          ],
        );
      case SaveState.saved:
        return StatusMessage.success(l.practiceResultSaved(rank));
    }
  }

  String _note(AppLocalizations l, RunComparisonKind kind) {
    switch (kind) {
      case BehindRun(:final previous):
        final time = formatSeconds(previous.time);
        final accuracy = previous.accuracy;
        return accuracy == null
            ? l.practiceResultBehindNoAccuracy(time)
            : l.practiceResultBehind(time, formatNumber(accuracy, digits: 2));
      case BestRun(:final difference):
        return difference < 0
            ? l.practiceResultFaster(formatSeconds(-difference))
            : l.practiceResultBestByAccuracy;
      case FirstAtCount():
        return l.practiceResultFirstAtCount(list.words.length);
      case FirstForList():
        return l.practiceResultFirstForList;
    }
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.term,
    required this.value,
    required this.unit,
    required this.note,
    this.good = false,
    this.icon,
  });

  final String term;
  final String value;
  final String unit;
  final String note;
  final bool good;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    final noteColor = good ? c.success : c.mutedForeground;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(TypleRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(term, style: TextStyle(fontSize: 12, color: c.mutedForeground)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: ValueWithUnit(value: value, unit: unit, size: 28),
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon != null) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(icon, size: 11, color: noteColor),
                ),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  note,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: good ? FontWeight.w500 : FontWeight.w400,
                    color: noteColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// その回で間違えた単語（Web 版の MissedWords.tsx）：単語・意味・最初にどう間違えたか・回数。間違えた単語が
/// なければ 1 行でそう書く。
class MissedWordsView extends StatelessWidget {
  const MissedWordsView({
    super.key,
    required this.words,
    required this.mistakes,
    required this.writing,
  });

  final List<Word> words;
  final List<WordMistake> mistakes;
  final bool writing;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    if (mistakes.isEmpty) {
      return Text(
        l.practiceResultMissedNone,
        style: TextStyle(fontSize: 14, color: c.mutedForeground),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            l.practiceResultMissedTitle,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: c.foreground,
            ),
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 560;
            return Column(
              children: [
                Divider(height: 1, color: c.border),
                for (var i = 0; i < mistakes.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: c.border),
                  _row(
                    l,
                    c,
                    i,
                    mistakes[i],
                    words[mistakes[i].index],
                    wide,
                    constraints.maxWidth,
                  ),
                ],
                Divider(height: 1, color: c.border),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _row(
    AppLocalizations l,
    TypleColors c,
    int i,
    WordMistake mistake,
    Word word,
    bool wide,
    double width,
  ) {
    final meaning = word.annotation.isEmpty
        ? ''
        : wordMeaning(display: word.display, annotation: word.annotation);
    final wordText = Text.rich(
      _wordSpan(c, mistake, word),
      key: Key('missed-word-$i'),
    );
    final meaningText = Text(
      meaning,
      style: TextStyle(fontSize: 14, color: c.mutedForeground),
    );
    final howText = Text(
      _how(l, mistake),
      style: TextStyle(fontSize: 13, color: c.mutedForeground),
    );
    final countText = Text(
      mistake.count > 0 ? l.practiceResultMissedCount(mistake.count) : '',
      textAlign: TextAlign.right,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: c.destructive,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    // 狭い幅（スマホ）では、単語と回数の行の下に意味と間違え方を並べる。
    final content = wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              SizedBox(width: 224, child: wordText),
              const SizedBox(width: 16),
              Expanded(child: meaningText),
              const SizedBox(width: 16),
              // ふだんは文の幅だけ取り、残りは意味の欄に回す（回数は右端）。長い読み取りは、単語と回数の
              // 欄を除いた幅の半分まで広がって折り返す（Swift 版の HStack の Text と同じ）。
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: math.max(0, (width - 224 - 64 - 16 * 3) / 2),
                ),
                child: howText,
              ),
              const SizedBox(width: 16),
              SizedBox(width: 64, child: countText),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(child: wordText),
                  const SizedBox(width: 12),
                  countText,
                ],
              ),
              if (meaning.isNotEmpty) ...[
                const SizedBox(height: 4),
                meaningText,
              ],
              const SizedBox(height: 4),
              howText,
            ],
          );
    return MergeSemantics(
      key: Key('missed-row-$i'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: content,
      ),
    );
  }

  /// 打つ文字と違えば表示の文字、そのあとに打つ文字。最初の誤打で打つはずだった文字に赤い下線を引く
  /// （Handwriting は表示の文字だけ）。
  TextSpan _wordSpan(TypleColors c, WordMistake mistake, Word word) {
    final plain = TextStyle(fontSize: 18, color: c.foreground);
    final mono = plain.copyWith(fontFamily: 'monospace');
    final differs = word.display != word.input;
    final display = differs
        ? TextSpan(text: '${word.display} ', style: plain)
        : null;
    if (writing) {
      return TextSpan(
        children: [
          ?display,
          if (!differs) TextSpan(text: word.input, style: mono),
        ],
      );
    }
    final characters = [
      for (final rune in word.input.runes) String.fromCharCode(rune),
    ];
    final position = mistake.position;
    if (position == null || position < 0 || position >= characters.length) {
      return TextSpan(
        children: [
          ?display,
          TextSpan(text: word.input, style: mono),
        ],
      );
    }
    return TextSpan(
      children: [
        ?display,
        TextSpan(text: characters.sublist(0, position).join(), style: mono),
        TextSpan(
          text: characters[position],
          style: mono.copyWith(
            color: c.destructive,
            decoration: TextDecoration.underline,
            decorationColor: c.destructive,
          ),
        ),
        TextSpan(text: characters.sublist(position + 1).join(), style: mono),
      ],
    );
  }

  String _how(AppLocalizations l, WordMistake mistake) {
    if (mistake.skipped) {
      return l.practiceResultMissedSkipped;
    }
    if (mistake.revealed) {
      return l.practiceResultMissedRevealed;
    }
    final typed = mistake.typed;
    if (typed == null) {
      return '';
    }
    if (writing) {
      return l.practiceResultMissedWrote(typed);
    }
    // 空白などの見えないキーは名前で書く。
    final runes = typed.runes.toList();
    final key = runes.length == 1 && _isWhitespace(runes.first)
        ? l.practiceResultMissedSpace
        : typed;
    return l.practiceResultMissedTyped((mistake.position ?? 0) + 1, key);
  }

  static bool _isWhitespace(int rune) =>
      String.fromCharCode(rune).trim().isEmpty;
}
