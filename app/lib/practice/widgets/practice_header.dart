import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typle_core/typle_core.dart';

import '../../design/typle_colors.dart';
import '../../design/widgets/badge.dart';
import '../../design/widgets/segmented.dart';
import '../../design/widgets/typle_button.dart';
import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import 'device_menu.dart';
import '../../state/save_setting.dart';

/// カードの上：リストの切り替え、端末、思い出して打つ、ライブ指標の表示、やり直し。
class PracticeHeader extends ConsumerWidget {
  const PracticeHeader({
    super.key,
    required this.list,
    required this.device,
    required this.locked,
    required this.onOpenPicker,
    required this.onRestart,
    this.onToggleLiveStats,
    this.mode = PracticeMode.normal,
    this.recall = false,
    this.onSwitchRecall,
  });

  final WordList list;
  final PracticeDevice? device;
  final bool locked;
  final VoidCallback onOpenPicker;
  final VoidCallback onRestart;
  final VoidCallback? onToggleLiveStats;

  /// 今の回のモード。Handwriting のときは思い出して打つのボタンを出さない。
  final PracticeMode mode;

  /// 思い出して打つを選んでいるか（次の回から効く）。
  final bool recall;

  /// 思い出して打つの切り替え。リストを最初からやり直すので、練習中（[locked]）は押せない。
  final VoidCallback? onSwitchRecall;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final visible = ref.watch(
      settingsProvider.select((s) => s.liveStatsVisible),
    );
    void toggleLiveStats() {
      saveSetting(ref, l, (s) => s.setLiveStatsVisible(!visible));
      onToggleLiveStats?.call();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        runSpacing: 8,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Semantics(
              button: true,
              label: l.practiceHeaderSwitchList(list.name),
              excludeSemantics: true,
              onTap: onOpenPicker,
              child: InkWell(
                key: const Key('open-picker'),
                borderRadius: BorderRadius.circular(TypleRadius.md),
                onTap: onOpenPicker,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.list, size: 16, color: c.mutedForeground),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          list.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: c.foreground,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l.practiceHeaderWordCount(list.words.length),
                        style: TextStyle(
                          fontSize: 13,
                          color: c.mutedForeground,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.unfold_more,
                        size: 14,
                        color: c.mutedForeground,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              DeviceMenu(current: device, locked: locked),
              // Handwriting は思い出して打つと重ならないので、書いているあいだは出さない。
              if (mode != PracticeMode.writing)
                Tooltip(
                  message: l.practiceRecallToggle,
                  child: Semantics(
                    label: l.practiceRecallToggle,
                    value: recall ? l.commonOn : l.commonOff,
                    selected: recall,
                    enabled: !locked,
                    excludeSemantics: true,
                    button: true,
                    onTap: locked ? null : onSwitchRecall,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: recall ? c.accent : null,
                        borderRadius: BorderRadius.circular(TypleRadius.md),
                      ),
                      child: TypleButton(
                        key: const Key('toggle-recall'),
                        variant: TypleButtonVariant.ghost,
                        size: TypleButtonSize.iconLg,
                        onPressed: locked ? null : onSwitchRecall,
                        child: const Icon(Icons.psychology_outlined, size: 18),
                      ),
                    ),
                  ),
                ),
              Semantics(
                label: l.practiceHeaderLiveStats,
                value: visible ? l.commonOn : l.commonOff,
                excludeSemantics: true,
                button: true,
                onTap: toggleLiveStats,
                child: TypleButton(
                  key: const Key('toggle-live-stats'),
                  variant: TypleButtonVariant.ghost,
                  size: TypleButtonSize.iconLg,
                  onPressed: toggleLiveStats,
                  child: Icon(
                    visible
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 18,
                  ),
                ),
              ),
              Semantics(
                label: l.practiceHeaderRestart,
                button: true,
                excludeSemantics: true,
                onTap: onRestart,
                child: TypleButton(
                  key: const Key('restart'),
                  variant: TypleButtonVariant.ghost,
                  size: TypleButtonSize.lg,
                  onPressed: onRestart,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.replay, size: 16),
                      const SizedBox(width: 8),
                      Text(l.practiceHeaderRestartShort),
                      const SizedBox(width: 8),
                      const Kbd('Esc'),
                    ],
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

/// 手書きの印のあるリストの、タイピングか Handwriting か、どう書くか（Swift 版の `PracticeModeBar`）。
/// 印のないリストでは何も出さない。切り替えは親に頼む（練習中は確認を挟む）。
class PracticeModeBar extends StatelessWidget {
  const PracticeModeBar({
    super.key,
    required this.list,
    required this.writing,
    required this.method,
    required this.canvasUnavailable,
    required this.onRequestWriting,
    required this.onRequestMethod,
  });

  final WordList list;
  final bool writing;
  final WritingMethod method;

  /// モデルを入れられず、OS の手書き入力に替えている。書き方は OS の手書き入力だけにする
  /// （理由の文は練習の欄が出す）。
  final bool canvasUnavailable;
  final ValueChanged<bool> onRequestWriting;
  final ValueChanged<WritingMethod> onRequestMethod;

  @override
  Widget build(BuildContext context) {
    if (list.writing == null) {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            Segmented<bool>(
              values: const [false, true],
              selected: writing,
              onChanged: onRequestWriting,
              label: (w) => w ? l.practiceModeWriting : l.practiceModeTyping,
              semanticLabel: l.practiceModeLabel,
              keyOf: (w) => Key(w ? 'mode-writing' : 'mode-typing'),
            ),
            if (writing)
              Segmented<WritingMethod>(
                values: canvasUnavailable
                    ? const [WritingMethod.system]
                    : WritingMethod.values,
                selected: canvasUnavailable ? WritingMethod.system : method,
                onChanged: onRequestMethod,
                label: (m) => switch (m) {
                  WritingMethod.canvas => l.practiceWritingCanvas,
                  WritingMethod.system => l.practiceWritingSystem,
                },
                semanticLabel: l.practiceWritingMethodLabel,
                keyOf: (m) => Key('method-${m.name}'),
              ),
          ],
        ),
      ),
    );
  }
}

/// 進み具合：バーと「3 / 20」。
class PracticeProgressBar extends StatelessWidget {
  const PracticeProgressBar({
    super.key,
    required this.index,
    required this.total,
    required this.finished,
  });

  final int index;
  final int total;
  final bool finished;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final done = finished ? total : index;
    final current = finished ? total : index + 1;
    final value = l.practiceProgressValue(current, total);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Semantics(
        label: l.practiceProgressLabel,
        value: value,
        excludeSemantics: true,
        child: Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : done / total,
                  minHeight: 6,
                  backgroundColor: c.muted,
                  color: c.primary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: c.foreground,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
