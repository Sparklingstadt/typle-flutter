import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/page_layout.dart';
import '../l10n/app_localizations.dart';
import '../l10n/format.dart';
import '../state/providers.dart';
import 'ranking_detail.dart';
import 'records_page.dart' show FilterMenu;

/// 「すべての端末」を表す選択肢の値。
const _allDevices = '';

/// リストごとの自己ベスト（Swift 版の `RankingsView`）。リストを選ぶとそのリストの数字・推移・上位の記録に替わる。
/// 開いているリストは URL の `list`、最初のモードは `mode` で決まる。
class RankingsPage extends ConsumerStatefulWidget {
  const RankingsPage({super.key, this.listId, this.mode});

  final String? listId;
  final PracticeMode? mode;

  @override
  ConsumerState<RankingsPage> createState() => _RankingsPageState();
}

class _RankingsPageState extends ConsumerState<RankingsPage> {
  late PracticeMode _mode = widget.mode ?? PracticeMode.normal;
  RankOrder _order = RankOrder.accuracy;
  ListSort _sort = ListSort.recent;
  String _device = _allDevices;
  String _query = '';
  bool _showAll = false;

  @override
  void didUpdateWidget(RankingsPage old) {
    super.didUpdateWidget(old);
    if (widget.mode != old.mode && widget.mode != null) {
      _mode = widget.mode!;
    }
    if (widget.listId != old.listId) {
      _showAll = false;
    }
  }

  void _open(String? id) {
    final query = [
      if (id != null) 'list=${Uri.encodeQueryComponent(id)}',
      if (_mode != PracticeMode.normal) 'mode=${_mode.value}',
    ];
    context.go('/rankings${query.isEmpty ? '' : '?${query.join('&')}'}');
  }

  String _modeLabel(AppLocalizations l, PracticeMode mode) => switch (mode) {
    PracticeMode.normal => l.rankingsModeNormal,
    PracticeMode.recall => l.rankingsModeRecall,
    PracticeMode.writing => l.rankingsModeWriting,
  };

  String _sortLabel(AppLocalizations l, ListSort sort) => switch (sort) {
    ListSort.recent => l.rankingsListSortsRecent,
    ListSort.name => l.rankingsListSortsName,
    ListSort.count => l.rankingsListSortsCount,
  };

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
    final devices = deviceOptions([for (final x in lists) ...x.records]);
    final device = devices.any((o) => o.value == _device) ? _device : null;
    final selected = lists.where((x) => x.id == widget.listId).firstOrNull;

    final deviceLabel = device == null
        ? l.recordsFilterMenuAll
        : _deviceName(
            l,
            device,
            devices.where((o) => o.value == device).firstOrNull?.device,
          );

    return TyplePage(
      key: const Key('page-rankings'),
      title: l.rankingsTitle,
      description: l.rankingsIntro,
      maxWidth: 1088,
      children: [
        // 通常・思い出す・Handwriting の記録は別々に順位をつける。
        Align(
          alignment: Alignment.centerLeft,
          child: Segmented<PracticeMode>(
            keyPrefix: 'rankings-mode',
            label: l.rankingsModeLabel,
            options: [
              for (final m in PracticeMode.values) (m, _modeLabel(l, m)),
            ],
            selected: _mode,
            onSelected: (m) => setState(() => _mode = m),
          ),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilterMenu<String>(
              menuKey: const Key('rankings-filter-device'),
              name: l.rankingsFilterDevice,
              value: deviceLabel,
              selected: device ?? _allDevices,
              items: [
                (
                  key: const Key('device-opt-all'),
                  value: _allDevices,
                  label: l.rankingsFilterAllDevices,
                ),
                for (final o in devices)
                  (
                    key: Key('device-opt-${o.value}'),
                    value: o.value,
                    label: _deviceName(l, o.value, o.device),
                  ),
              ],
              onSelected: (v) => setState(() => _device = v),
            ),
            Segmented<RankOrder>(
              keyPrefix: 'rankings-order',
              label: l.rankingsDetailTopTitle,
              options: [
                (RankOrder.accuracy, l.rankingsOrderAccuracy),
                (RankOrder.speed, l.rankingsOrderSpeed),
              ],
              selected: _order,
              onSelected: (o) => setState(() => _order = o),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.info_outline, size: 12, color: c.mutedForeground),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    _order == RankOrder.accuracy
                        ? l.rankingsOrderNotesAccuracy
                        : l.rankingsOrderNotesSpeed,
                    style: TextStyle(fontSize: 12, color: c.mutedForeground),
                  ),
                ),
              ],
            ),
          ],
        ),
        if (selected != null)
          RankingDetail(
            ranking: listRanking(
              selected,
              device: device,
              order: _order,
              includeOthers: _showAll,
              mode: _mode,
            ),
            order: _order,
            showAll: _showAll,
            onToggleAll: () => setState(() => _showAll = !_showAll),
            onBack: () => _open(null),
          )
        else
          _buildLists(context, lists, device),
      ],
    );
  }

  Widget _buildLists(
    BuildContext context,
    List<WordList> lists,
    String? device,
  ) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final rankings = sortRankings([
      for (final x in lists)
        listRanking(x, device: device, order: _order, mode: _mode),
    ], sort: _sort).where((r) => matchesName(r.list, _query)).toList();
    final practised = [
      for (final r in rankings)
        if (r.records.isNotEmpty) r,
    ];
    final unpractised = [
      for (final r in rankings)
        if (r.records.isEmpty) r,
    ];

    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(TypleRadius.xl),
        border: Border.all(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 384),
                  child: TextField(
                    key: const Key('rankings-search'),
                    onChanged: (v) => setState(() => _query = v),
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      hintText: l.rankingsListSearch,
                      prefixIcon: const Icon(Icons.search, size: 18),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(TypleRadius.md),
                        borderSide: BorderSide(color: c.input),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(TypleRadius.md),
                        borderSide: BorderSide(color: c.input),
                      ),
                    ),
                  ),
                ),
                PopupMenuButton<ListSort>(
                  key: const Key('rankings-sort'),
                  tooltip: l.rankingsListSortLabel(_sortLabel(l, _sort)),
                  initialValue: _sort,
                  onSelected: (s) => setState(() => _sort = s),
                  itemBuilder: (context) => [
                    for (final s in ListSort.values)
                      CheckedPopupMenuItem(
                        key: Key('sort-${s.value}'),
                        value: s,
                        checked: s == _sort,
                        child: Text(_sortLabel(l, s)),
                      ),
                  ],
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _sortLabel(l, _sort),
                        style: TextStyle(
                          fontSize: 13,
                          color: c.mutedForeground,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.expand_more,
                        size: 14,
                        color: c.mutedForeground,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: c.border),
          for (final (i, r) in practised.indexed) ...[
            if (i > 0) Divider(height: 1, color: c.border),
            _RankingRow(ranking: r, onTap: () => _open(r.list.id)),
          ],
          if (unpractised.isNotEmpty) ...[
            if (practised.isNotEmpty) Divider(height: 1, color: c.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: Text(
                device == null
                    ? l.rankingsListNoRecords(unpractised.length)
                    : l.rankingsListNoDeviceRecords(unpractised.length),
                style: TextStyle(fontSize: 12, color: c.mutedForeground),
              ),
            ),
            for (final r in unpractised)
              InkWell(
                key: Key('unpractised-${r.list.id}'),
                onTap: () => _open(r.list.id),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 38),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          r.list.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            color: c.mutedForeground,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l.rankingsListWords(r.list.words.length),
                        style: TextStyle(
                          fontSize: 12,
                          color: c.mutedForeground,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right,
                        size: 14,
                        color: c.mutedForeground,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
          ],
          if (rankings.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l.rankingsListNoMatch(_query),
                style: TextStyle(fontSize: 14, color: c.mutedForeground),
              ),
            ),
        ],
      ),
    );
  }
}

/// 練習したリストの 1 行：ベストの時間と正確率、最近更新したか、最後に練習した日と回数。
class _RankingRow extends StatelessWidget {
  const _RankingRow({required this.ranking, required this.onTap});

  final ListRanking ranking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final best = ranking.best;
    final last = ranking.lastPracticed;
    return InkWell(
      key: Key('ranking-${ranking.list.id}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ranking.list.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (best != null) ...[
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Icon(
                          Icons.emoji_events_outlined,
                          size: 12,
                          color: c.amber,
                        ),
                        Text(
                          '${formatSeconds(best.time)}${l.formatSecondsUnit}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          formatAccuracy(best.accuracy),
                          style: TextStyle(
                            fontSize: 13,
                            color: c.mutedForeground,
                          ),
                        ),
                        if (ranking.improved)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.trending_up,
                                size: 12,
                                color: c.success,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                l.rankingsListImproved,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: c.success,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  last == null ? '' : formatDay(l, last),
                  style: TextStyle(fontSize: 12, color: c.mutedForeground),
                ),
                const SizedBox(height: 3),
                Text(
                  l.rankingsListRuns(ranking.records.length),
                  style: TextStyle(fontSize: 12, color: c.mutedForeground),
                ),
              ],
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, size: 16, color: c.mutedForeground),
          ],
        ),
      ),
    );
  }
}

/// 角の丸い切り替え（Swift 版の `SegmentedPills`）。選択肢の鍵は `<keyPrefix>-<value>`。
class Segmented<T extends Object> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.keyPrefix,
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final String keyPrefix;
  final String label;
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  String _name(T value) => value is PracticeMode
      ? value.value
      : value is RankOrder
      ? value.value
      : value.toString();

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Semantics(
      container: true,
      label: label,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: c.muted,
          borderRadius: BorderRadius.circular(40),
        ),
        child: Wrap(
          children: [
            for (final (value, text) in options)
              InkWell(
                key: Key('$keyPrefix-${_name(value)}'),
                borderRadius: BorderRadius.circular(40),
                onTap: () => onSelected(value),
                child: Container(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: value == selected ? c.card : null,
                    borderRadius: BorderRadius.circular(40),
                    border: value == selected
                        ? Border.all(color: c.border)
                        : null,
                  ),
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: value == selected
                          ? c.foreground
                          : c.mutedForeground,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
