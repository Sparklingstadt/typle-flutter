import 'package:flutter/material.dart';
import 'package:typle_core/typle_core.dart';

import '../../design/typle_colors.dart';
import '../../design/widgets/typle_button.dart';
import '../../l10n/app_localizations.dart';

/// カードの下の「次の単語」。開くと全部の単語を、済み・今・これからで色分けして見せる。
class UpcomingWords extends StatefulWidget {
  const UpcomingWords({
    super.key,
    required this.words,
    required this.index,
    this.onToggle,
  });

  final List<Word> words;
  final int index;

  /// 開閉のあと。欄にフォーカスを戻すのに使う。
  final VoidCallback? onToggle;

  @override
  State<UpcomingWords> createState() => _UpcomingWordsState();
}

enum _ChipState { done, current, pending }

class _UpcomingWordsState extends State<UpcomingWords> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final words = widget.words;
    final index = widget.index;
    final next = words.skip(index + 1).take(3).toList();
    final remaining = words.length - index - 1 - next.length;
    final small = TextStyle(fontSize: 12, color: c.mutedForeground);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(l.practiceUpcomingNext, style: small),
                    for (final word in next) _chip(c, word.display),
                    if (next.isEmpty)
                      Text(l.practiceUpcomingLast, style: small),
                    if (remaining > 0)
                      Text(
                        l.practiceUpcomingMore(remaining),
                        style: small.copyWith(color: c.pending),
                      ),
                  ],
                ),
              ),
              TypleButton(
                variant: TypleButtonVariant.ghost,
                size: TypleButtonSize.lg,
                onPressed: () {
                  setState(() => _showAll = !_showAll);
                  widget.onToggle?.call();
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l.practiceUpcomingShowAll),
                    const SizedBox(width: 6),
                    Icon(
                      _showAll ? Icons.expand_less : Icons.expand_more,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_showAll)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.only(top: 10),
              constraints: const BoxConstraints(maxHeight: 176),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: SingleChildScrollView(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (var i = 0; i < words.length; i++)
                        _chip(
                          c,
                          words[i].display,
                          state: i < index
                              ? _ChipState.done
                              : i == index
                              ? _ChipState.current
                              : _ChipState.pending,
                          l: l,
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _chip(
    TypleColors c,
    String text, {
    _ChipState state = _ChipState.pending,
    AppLocalizations? l,
  }) {
    final foreground = switch (state) {
      _ChipState.current => c.primaryForeground,
      _ChipState.done => c.success,
      _ChipState.pending => c.mutedForeground,
    };
    final label = l == null
        ? text
        : switch (state) {
            _ChipState.done => text + l.practiceUpcomingDone,
            _ChipState.current => text + l.practiceUpcomingCurrent,
            _ChipState.pending => text,
          };
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: switch (state) {
            _ChipState.current => c.primary,
            _ChipState.done => c.successSoft,
            _ChipState.pending => null,
          },
          borderRadius: BorderRadius.circular(28),
          border: state == _ChipState.pending
              ? Border.all(color: c.border)
              : null,
        ),
        child: Text(
          text,
          maxLines: 1,
          style: TextStyle(fontSize: 13, color: foreground),
        ),
      ),
    );
  }
}
