import 'package:flutter/material.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../l10n/app_localizations.dart';
import '../l10n/format.dart';

/// 画面の幅がこれより狭いと、表の列を縦に並べ替える。
const recordsTableMinWidth = 720.0;

/// 練習記録の 1 行（Swift 版の `RecordRowView`）。
class RecordRowTile extends StatelessWidget {
  const RecordRowTile({super.key, required this.row, required this.onDelete});

  final RecordRow row;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final record = row.record;
    final perWord = secondsPerWord(record);
    final lowAcc = (record.accuracy ?? 100) < lowAccuracy;

    final badges = [
      if (row.mode != PracticeMode.normal)
        _Badge(
          text: row.mode == PracticeMode.writing
              ? l.recordsWritingBadge
              : l.recordsRecallBadge,
          color: c.mutedForeground,
          fill: c.muted,
        ),
      if (row.best)
        _Badge(
          text: l.recordsRowBest,
          color: c.amber,
          fill: c.amberSoft,
          icon: Icons.emoji_events_outlined,
        ),
    ];
    final detail = [
      if (record.wordCount case final n?) l.recordsRowWords(n),
      formatDevice(l, record.device),
    ].join(l.wordListsRowSeparator);

    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              row.list.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16),
            ),
            ...badges,
          ],
        ),
        const SizedBox(height: 2),
        Text(
          detail,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13, color: c.mutedForeground),
        ),
      ],
    );

    final duration = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        for (final (value, unit) in formatDurationParts(l, record.time)) ...[
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          Text(unit, style: TextStyle(fontSize: 11, color: c.mutedForeground)),
        ],
      ],
    );
    final accuracy = Text(
      record.accuracy == null ? '—' : '${formatNumber(record.accuracy!)}%',
      style: TextStyle(
        fontSize: 14,
        color: lowAcc ? c.destructive : c.foreground,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    final perWordText = perWord == null
        ? const Text('—', style: TextStyle(fontSize: 14))
        : Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                formatSeconds(perWord),
                style: const TextStyle(fontSize: 14),
              ),
              Text(
                l.recordsRowPerWordUnit,
                style: TextStyle(fontSize: 11, color: c.mutedForeground),
              ),
            ],
          );
    final mistakes = Text(
      record.mistakes?.toString() ?? '—',
      style: const TextStyle(fontSize: 14),
    );
    final time = Text(
      formatClock(record.date),
      style: TextStyle(
        fontSize: 14,
        color: c.mutedForeground,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    final delete = IconButton(
      key: Key('delete-${row.id}'),
      tooltip: l.recordsRowDeleteLabel(
        row.list.name,
        formatDate(l, record.date),
      ),
      onPressed: onDelete,
      icon: Icon(Icons.delete_outline, size: 16, color: c.mutedForeground),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= recordsTableMinWidth) {
          return Container(
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                SizedBox(width: 52, child: time),
                const SizedBox(width: 16),
                Expanded(child: title),
                const SizedBox(width: 16),
                SizedBox(
                  width: 90,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: duration,
                  ),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  width: 70,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: accuracy,
                  ),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  width: 104,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: perWordText,
                  ),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  width: 44,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: mistakes,
                  ),
                ),
                const SizedBox(width: 16),
                SizedBox(width: 32, child: delete),
              ],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        time,
                        const SizedBox(width: 12),
                        Flexible(child: duration),
                      ],
                    ),
                    const SizedBox(height: 6),
                    title,
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      children: [
                        accuracy,
                        perWordText,
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${l.recordsColumnsMistakes} ',
                              style: TextStyle(
                                fontSize: 12,
                                color: c.mutedForeground,
                              ),
                            ),
                            mistakes,
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              delete,
            ],
          ),
        );
      },
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.text,
    required this.color,
    required this.fill,
    this.icon,
  });

  final String text;
  final Color color;
  final Color fill;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    height: 22,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
        ],
        Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    ),
  );
}
