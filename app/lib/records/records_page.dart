import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/badge.dart';
import '../design/widgets/page_layout.dart';
import '../design/widgets/status_message.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../l10n/error_text.g.dart';
import '../l10n/format.dart';
import '../state/providers.dart';
import 'record_row.dart';

/// すべての記録を新しい順に日ごとにまとめ、リストと端末で絞り込む（Swift 版の `RecordsView`）。
class RecordsPage extends ConsumerStatefulWidget {
  const RecordsPage({super.key});

  @override
  ConsumerState<RecordsPage> createState() => _RecordsPageState();
}

/// 「すべて」を表す選択肢の値。
const _all = '';

class _RecordsPageState extends ConsumerState<RecordsPage> {
  String _list = _all;
  String _device = _all;
  ({String text, bool failed})? _status;

  Future<void> _delete(RecordRow row) async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.recordsDeleteTitle),
        content: Text(
          '${l.recordsDeleteDescription(row.list.name)}\n'
          '${formatDate(l, row.record.date)} · '
          '${formatDuration(l, row.record.time)}',
        ),
        actions: [
          TypleButton(
            variant: TypleButtonVariant.outline,
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.commonFormCancel),
          ),
          TypleButton(
            variant: TypleButtonVariant.destructive,
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.commonDeleteConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    String text;
    var failed = false;
    try {
      await ref
          .read(workspaceProvider.notifier)
          .deleteRecord(row.record, listId: row.list.id);
      text = l.recordsDeleteDone(row.list.name, formatDate(l, row.record.date));
    } on TypleError catch (e) {
      text = errorText(l, e);
      failed = true;
    }
    if (mounted) {
      setState(() => _status = (text: text, failed: failed));
    }
  }

  String _dayHeading(AppLocalizations l, DateTime day) {
    final dated = formatDateWithWeekday(l, day);
    return switch (dayKind(day)) {
      DayKind.today ||
      DayKind.yesterday => l.recordsDayHeading(formatDay(l, day), dated),
      _ => dated,
    };
  }

  String _deviceName(
    AppLocalizations l,
    String value,
    PracticeDevice? device,
  ) => value == noDevice ? l.formatNoDeviceRecorded : formatDevice(l, device);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final lists = ref.watch(workspaceProvider).value?.lists ?? const [];
    final all = recordRows(lists);
    // 消えたリストを選んだままにしない。
    final listFilter = lists.any((x) => x.id == _list && x.records.isNotEmpty)
        ? _list
        : _all;
    final options = deviceOptions([
      for (final r in all)
        if (listFilter == _all || r.list.id == listFilter) r.record,
    ]);
    // 選択肢にない端末（別のリストへ移った、記録を消した）は「すべて」に戻す。
    final deviceFilter = options.any((o) => o.value == _device)
        ? _device
        : _all;
    final rows = filterRows(
      all,
      list: listFilter == _all ? null : listFilter,
      device: deviceFilter == _all ? null : deviceFilter,
    );
    final days = groupByDay(rows);
    final filtering = listFilter != _all || deviceFilter != _all;

    final listLabel = listFilter == _all
        ? l.recordsFilterMenuAll
        : lists.firstWhere((x) => x.id == listFilter).name;
    final deviceLabel = deviceFilter == _all
        ? l.recordsFilterMenuAll
        : _deviceName(
            l,
            deviceFilter,
            options.where((o) => o.value == deviceFilter).firstOrNull?.device,
          );

    return TyplePage(
      key: const Key('page-records'),
      title: l.recordsTitle,
      description: l.recordsIntro,
      children: [
        if (_status case final status?)
          Align(
            alignment: Alignment.centerLeft,
            child: status.failed
                ? StatusMessage.error(status.text)
                : StatusMessage.success(status.text),
          ),
        if (all.isEmpty)
          _Empty(
            title: l.recordsEmptyTitle,
            description: l.recordsEmptyDescription,
            action: TypleButton(
              key: const Key('records-empty-practice'),
              onPressed: () => context.go('/practice'),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.keyboard_outlined, size: 16),
                  const SizedBox(width: 6),
                  Text(l.recordsEmptyPractice),
                ],
              ),
            ),
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilterMenu<String>(
                    menuKey: const Key('records-filter-list'),
                    name: l.recordsFilterList,
                    value: listLabel,
                    selected: listFilter,
                    items: [
                      (
                        key: const Key('list-opt-all'),
                        value: _all,
                        label: l.recordsFilterAllLists,
                      ),
                      for (final x in lists)
                        if (x.records.isNotEmpty)
                          (
                            key: Key('list-opt-${x.id}'),
                            value: x.id,
                            label: l.recordsFilterMenuOption(
                              x.name,
                              x.records.length,
                            ),
                          ),
                    ],
                    onSelected: (v) => setState(() => _list = v),
                  ),
                  FilterMenu<String>(
                    menuKey: const Key('records-filter-device'),
                    name: l.recordsFilterDevice,
                    value: deviceLabel,
                    selected: deviceFilter,
                    items: [
                      (
                        key: const Key('device-opt-all'),
                        value: _all,
                        label: l.recordsFilterAllDevices,
                      ),
                      for (final o in options)
                        (
                          key: Key('device-opt-${o.value}'),
                          value: o.value,
                          label: l.recordsFilterMenuOption(
                            _deviceName(l, o.value, o.device),
                            o.count,
                          ),
                        ),
                    ],
                    onSelected: (v) => setState(() => _device = v),
                  ),
                  if (filtering)
                    TypleButton(
                      key: const Key('records-filter-clear'),
                      variant: TypleButtonVariant.ghost,
                      onPressed: () => setState(() {
                        _list = _all;
                        _device = _all;
                      }),
                      child: Text(l.recordsFilterClear),
                    ),
                  Text(
                    rows.length == all.length
                        ? l.recordsFilterCount(all.length)
                        : l.recordsFilterFilteredCount(rows.length, all.length),
                    style: TextStyle(fontSize: 14, color: c.mutedForeground),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (rows.isEmpty)
                _Empty(
                  title: l.recordsFilteredEmptyTitle,
                  description: l.recordsFilteredEmptyDescription,
                )
              else ...[
                for (final day in days) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _dayHeading(l, day.day),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          l.recordsDaySummary(
                            day.rows.length,
                            formatTotal(l, day.seconds),
                          ),
                          style: TextStyle(
                            fontSize: 12,
                            color: c.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: c.card,
                      borderRadius: BorderRadius.circular(TypleRadius.xl),
                      border: Border.all(color: c.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (final (i, row) in day.rows.indexed) ...[
                          if (i > 0) Divider(height: 1, color: c.border),
                          RecordRowTile(
                            key: Key('row-${row.id}'),
                            row: row,
                            onDelete: () => _delete(row),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  l.recordsNote,
                  style: TextStyle(fontSize: 12, color: c.mutedForeground),
                ),
              ],
            ],
          ),
      ],
    );
  }
}

/// 「リスト」「端末」のような絞り込みの選び方：名前と今の選択を見せるボタンから開く。
class FilterMenu<T> extends StatelessWidget {
  const FilterMenu({
    super.key,
    required this.menuKey,
    required this.name,
    required this.value,
    required this.selected,
    required this.items,
    required this.onSelected,
  });

  final Key menuKey;
  final String name;
  final String value;
  final T selected;
  final List<({Key key, T value, String label})> items;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return PopupMenuButton<T>(
      key: menuKey,
      tooltip: name,
      initialValue: selected,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final item in items)
          CheckedPopupMenuItem<T>(
            key: item.key,
            value: item.value,
            checked: item.value == selected,
            child: Text(item.label),
          ),
      ],
      child: Container(
        height: 40,
        constraints: const BoxConstraints(maxWidth: 320),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(TypleRadius.md),
          border: Border.all(color: c.input),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              name,
              style: TextStyle(fontSize: 14, color: c.mutedForeground),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.expand_more, size: 16, color: c.mutedForeground),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.title, required this.description, this.action});

  final String title;
  final String description;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(TypleRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          const IconTile(Icons.history),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: c.mutedForeground),
          ),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}
