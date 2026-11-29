import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/badge.dart';
import '../design/widgets/page_layout.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../l10n/format.dart';
import '../platform/links.dart';
import '../practice/practice_controller.dart';
import '../state/providers.dart';
import 'delta.dart';
import 'trend_card.dart';

/// ホーム（Swift 版の `HomeView`）。今週のまとめ・次に練習するリスト・苦手な単語・リスト別の推移。
/// 記録がまだないときは、始め方（Web 版のガイドとアプリの紹介）と、1 週間分の練習がある見本のダッシュボードを出す。
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lists = ref.watch(workspaceProvider).value?.lists ?? const [];
    final now = ref.watch(clockProvider)().toUtc();
    final hasRecords = lists.any((x) => x.records.isNotEmpty);

    if (hasRecords) {
      return TyplePage(
        key: const Key('page-home'),
        title: l.dashboardTitle,
        description: l.dashboardSourceLocal,
        maxWidth: 1088,
        children: [_StartButtons(), ..._sections(context, lists, now)],
      );
    }
    return TyplePage(
      key: const Key('page-home'),
      title: l.homeWelcomeTitle,
      description: l.homeWelcomeDescription,
      maxWidth: 1088,
      children: [
        _StartButtons(),
        const _HelpCards(),
        _Preview(now: now),
      ],
    );
  }
}

class _StartButtons extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          TypleButton(
            key: const Key('home-start-practice'),
            size: TypleButtonSize.lg,
            onPressed: () => context.go('/practice'),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.keyboard_outlined, size: 16),
                const SizedBox(width: 6),
                Text(l.dashboardPractice),
              ],
            ),
          ),
          TypleButton(
            key: const Key('home-create'),
            variant: TypleButtonVariant.outline,
            size: TypleButtonSize.lg,
            onPressed: () => context.go('/create'),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.add, size: 16),
                const SizedBox(width: 6),
                Text(l.dashboardCreate),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HelpCards extends StatelessWidget {
  const _HelpCards();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(l.homeHelpTitle, style: const TextStyle(fontSize: 18)),
        ),
        const SizedBox(height: 12),
        _Grid(
          children: [
            _HelpCard(
              key: const Key('home-help-guide'),
              icon: Icons.menu_book_outlined,
              title: l.homeHelpGuideTitle,
              text: l.homeHelpGuideText,
              url: guideUrl,
            ),
            _HelpCard(
              key: const Key('home-help-about'),
              icon: Icons.info_outline,
              title: l.homeHelpAboutTitle,
              text: l.homeHelpAboutText,
              url: aboutUrl,
            ),
          ],
        ),
      ],
    );
  }
}

class _HelpCard extends ConsumerWidget {
  const _HelpCard({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    required this.url,
  });

  final IconData icon;
  final String title;
  final String text;
  final String url;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = TypleColors.of(context);
    return Semantics(
      button: true,
      link: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(TypleRadius.xl),
        onTap: () => ref.read(linkOpenerProvider)(Uri.parse(url)),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(TypleRadius.xl),
            border: Border.all(color: c.border),
          ),
          child: Row(
            children: [
              IconTile(icon),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      text,
                      style: TextStyle(fontSize: 13, color: c.mutedForeground),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(Icons.north_east, size: 14, color: c.mutedForeground),
            ],
          ),
        ),
      ),
    );
  }
}

/// 最初の記録の前の、見本のダッシュボード。見るだけで、押せない。読み上げは見出しと説明だけ。
class _Preview extends StatelessWidget {
  const _Preview({required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final sample = sampleLists(now: now, weekStart: startOfWeek(now));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          container: true,
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(l.homePreviewTitle, style: const TextStyle(fontSize: 20)),
              Pill(height: 22, children: [Text(l.homePreviewBadge)]),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l.homePreviewText,
          style: TextStyle(fontSize: 14, color: c.mutedForeground),
        ),
        const SizedBox(height: 16),
        ExcludeSemantics(
          child: IgnorePointer(
            key: const Key('home-preview'),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, w) in _sections(context, sample, now).indexed)
                    Padding(
                      padding: EdgeInsets.only(top: i == 0 ? 0 : 44),
                      child: w,
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 今週のまとめ・次に練習するリスト・苦手な単語・リスト別の推移。[lists] は本物か、見本のもの。
List<Widget> _sections(
  BuildContext context,
  List<WordList> lists,
  DateTime now,
) {
  final l = AppLocalizations.of(context);
  const calendar = LocalDayCalendar();
  final summary = summarize(lists, now: now, calendar: calendar);
  final weekEnd = calendar.addDays(summary.weekStart, 6);
  final accuracy = summary.accuracy;
  return [
    _Section(
      title: l.dashboardWeekTitle,
      description: l.dashboardWeekDescription(
        formatDateWithWeekday(l, summary.weekStart),
        formatDateWithWeekday(l, weekEnd),
      ),
      child: _Grid(
        children: [
          _Stat(
            key: const Key('home-stat-count'),
            label: l.dashboardWeekCount,
            parts: [
              (
                '${summary.weekCount}',
                l.dashboardWeekCountUnit(summary.weekCount),
              ),
            ],
            delta: _weekDelta(
              l,
              summary.weekCount,
              summary.previousWeekCount,
              (n) => l.dashboardWeekTimes(n),
            ),
          ),
          _Stat(
            key: const Key('home-stat-streak'),
            label: l.dashboardWeekStreak,
            parts: [
              ('${summary.streak}', l.dashboardWeekStreakUnit(summary.streak)),
            ],
            delta: summary.practicedToday
                ? Delta(
                    icon: Icons.check,
                    good: true,
                    text: l.dashboardWeekPractisedToday,
                  )
                : Delta(
                    icon: Icons.keyboard_outlined,
                    good: false,
                    text: l.dashboardWeekStreakNext(summary.streak + 1),
                  ),
          ),
          _Stat(
            key: const Key('home-stat-accuracy'),
            label: l.dashboardWeekAccuracy(accuracy?.recentCount ?? 10),
            parts: accuracy == null
                ? [('—', '')]
                : [(accuracy.recent.toStringAsFixed(1), '%')],
            delta: accuracy?.change == null
                ? Delta(
                    icon: Icons.remove,
                    good: false,
                    text: accuracy == null
                        ? l.dashboardWeekNoAccuracy
                        : l.dashboardWeekNoComparison,
                  )
                : changeDelta(
                    l,
                    accuracy!.change!,
                    lowerIsBetter: false,
                    describe: (d) => pointDifference(l, d),
                    namedRecent: false,
                  ),
          ),
          _Stat(
            key: const Key('home-stat-time'),
            label: l.dashboardWeekTime,
            parts: formatTotalParts(l, summary.weekSeconds),
            delta: _weekDelta(
              l,
              summary.weekSeconds.round(),
              summary.previousWeekSeconds.round(),
              (n) => formatTotal(l, n.toDouble()),
            ),
          ),
        ],
      ),
    ),
    _Section(
      title: l.dashboardNextTitle,
      description: l.dashboardNextDescription(staleDays, lowAccuracy.toInt()),
      child: _NextLists(lists: lists, now: now),
    ),
    _Section(
      title: l.dashboardWeakTitle,
      description: l.dashboardWeakDescription(weakRuns),
      child: _WeakWordLists(lists: lists),
    ),
    _Section(
      title: l.dashboardTrendsTitle,
      description: l.dashboardTrendsDescription,
      child: _Grid(
        children: [
          for (final t in listTrends(lists))
            TrendCard(key: ValueKey(t.list.id), trend: t, now: now),
        ],
      ),
    ),
  ];
}

Delta _weekDelta(
  AppLocalizations l,
  int current,
  int previous,
  String Function(int) format,
) {
  if (current == previous) {
    return Delta(
      icon: Icons.remove,
      good: false,
      text: l.dashboardWeekSameAsLastWeek,
    );
  }
  final more = current > previous;
  final amount = format((current - previous).abs());
  return Delta(
    icon: more ? Icons.trending_up : Icons.trending_down,
    good: more,
    text: more
        ? l.dashboardWeekMoreThanLastWeek(amount)
        : l.dashboardWeekLessThanLastWeek(amount),
  );
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.description,
    required this.child,
  });

  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: const TextStyle(fontSize: 20)),
        ),
        const SizedBox(height: 4),
        Text(
          description,
          style: TextStyle(fontSize: 14, color: c.mutedForeground),
        ),
        const SizedBox(height: 16),
        child,
      ],
    );
  }
}

/// 幅が広ければ 2 列、狭ければ 1 列に並べる。高さは中身まかせで、上にそろえる。
class _Grid extends StatelessWidget {
  const _Grid({required this.children});

  final List<Widget> children;

  static const _gap = 16.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 560 ? 2 : 1;
        final width = (constraints.maxWidth - _gap * (columns - 1)) / columns;
        return Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    super.key,
    required this.label,
    required this.parts,
    required this.delta,
  });

  final String label;
  final List<(String, String)> parts;
  final Delta delta;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(TypleRadius.xl),
          border: Border.all(color: c.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 13, color: c.mutedForeground),
            ),
            const SizedBox(height: 8),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 6,
              children: [
                for (final (value, unit) in parts)
                  ValueWithUnit(
                    value: value,
                    unit: unit,
                    size: 26,
                    weight: FontWeight.w600,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            DeltaText(delta),
          ],
        ),
      ),
    );
  }
}

class _NextLists extends ConsumerWidget {
  const _NextLists({required this.lists, required this.now});

  final List<WordList> lists;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final items = nextLists(
      lists,
      now: now,
      calendar: const LocalDayCalendar(),
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(TypleRadius.xl),
        border: Border.all(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: items.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  l.dashboardNextAllPractised,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            )
          : Column(
              children: [
                for (final (i, item) in items.indexed) ...[
                  if (i > 0) Divider(height: 1, color: c.border),
                  _NextRow(item: item, now: now),
                ],
              ],
            ),
    );
  }
}

class _NextRow extends ConsumerWidget {
  const _NextRow({required this.item, required this.now});

  final NextList item;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final (icon, label) = switch (item.reason) {
      NextListNew() => (Icons.auto_awesome, l.dashboardNextNew),
      NextListStale(:final days) => (
        Icons.schedule,
        l.dashboardNextStale(days),
      ),
      NextListAccuracy(:final accuracy, :final count) => (
        Icons.gps_fixed,
        l.dashboardNextLowAccuracy(count, accuracy.toStringAsFixed(1)),
      ),
    };
    final last = item.lastPracticed;
    final button = TypleButton(
      key: Key('home-next-practice-${item.list.id}'),
      variant: TypleButtonVariant.outline,
      size: TypleButtonSize.lg,
      onPressed: () {
        ref.read(practiceRequestProvider.notifier).request(item.list.id);
        context.go('/practice');
      },
      child: Text(l.dashboardNextPractice),
    );
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.list.name,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 2),
        Text(
          '${l.dashboardNextWords(item.list.words.length)} · '
          '${last == null ? l.dashboardNextNoRecords : l.dashboardNextLastPracticed(formatDay(l, last, now: now))}',
          style: TextStyle(fontSize: 13, color: c.mutedForeground),
        ),
        const SizedBox(height: 8),
        Wrap(
          children: [
            Pill(
              height: 24,
              children: [
                Icon(icon, size: 10),
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
              ],
            ),
          ],
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth < 480
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [info, const SizedBox(height: 12), button],
              )
            : Row(
                children: [
                  Expanded(child: info),
                  const SizedBox(width: 16),
                  button,
                ],
              ),
      ),
    );
  }
}

/// 苦手な単語（Swift 版の `weakWordLists`）：苦手な単語のあるリストごとに、直近の練習でよく間違えた単語と、
/// その語だけを練習するボタン（復習なので記録しない）。
class _WeakWordLists extends StatelessWidget {
  const _WeakWordLists({required this.lists});

  final List<WordList> lists;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final items = weakLists(lists);
    if (items.isEmpty) {
      return Container(
        key: const Key('home-weak-none'),
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(TypleRadius.xl),
          border: Border.all(color: c.border),
        ),
        child: Text(l.dashboardWeakNone, style: const TextStyle(fontSize: 14)),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, item) in items.indexed) ...[
          if (i > 0) const SizedBox(height: 16),
          _WeakCard(key: Key('home-weak-list-${item.list.id}'), item: item),
        ],
      ],
    );
  }
}

class _WeakCard extends ConsumerWidget {
  const _WeakCard({super.key, required this.item});

  final WeakList item;

  /// 1 つのリストに出す語の数。残りは「ほか n 語」。
  static const _shown = 6;
  static const _gap = 8.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final list = item.list;
    final count = item.words.length;
    final rest = count - _shown;
    void practise() {
      ref
          .read(practiceRequestProvider.notifier)
          .request(list.id, review: ReviewKind.weak);
      context.go('/practice');
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(TypleRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            list.name,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 12),
          Semantics(
            container: true,
            label: l.dashboardWeakWordsOf(list.name),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Swift 版（iPad）はいつも 3 列。iPad にない狭い幅（スマホ）だけ、欄の幅で 2 列・1 列にする。
                final tablet = MediaQuery.sizeOf(context).width >= 600;
                final columns = tablet || constraints.maxWidth >= 600
                    ? 3
                    : constraints.maxWidth >= 360
                    ? 2
                    : 1;
                final width =
                    (constraints.maxWidth - _gap * (columns - 1)) / columns;
                final words = item.words.take(_shown).toList();
                // 段ごとに、いちばん高い語に高さをそろえる（Swift 版の LazyVGrid）。
                return Column(
                  children: [
                    for (var start = 0; start < words.length; start += columns)
                      Padding(
                        padding: EdgeInsets.only(top: start == 0 ? 0 : _gap),
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (
                                var i = start;
                                i < start + columns && i < words.length;
                                i++
                              ) ...[
                                if (i > start) const SizedBox(width: _gap),
                                SizedBox(
                                  key: Key('home-weak-word-${list.id}-$i'),
                                  width: width,
                                  child: _WeakWord(weak: words[i]),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          if (rest > 0) ...[
            const SizedBox(height: 12),
            Text(
              l.dashboardWeakMore(rest),
              style: TextStyle(fontSize: 13, color: c.mutedForeground),
            ),
          ],
          const SizedBox(height: 12),
          Semantics(
            label: l.dashboardWeakPracticeList(list.name, count),
            excludeSemantics: true,
            button: true,
            onTap: practise,
            child: TypleButton(
              key: Key('home-weak-practice-${list.id}'),
              variant: TypleButtonVariant.outline,
              size: TypleButtonSize.lg,
              onPressed: practise,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.repeat, size: 16),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      l.dashboardWeakPractice(count),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 苦手な単語 1 語：打つ文字（表示が違えば表示も）・意味・間違えた回数。
class _WeakWord extends StatelessWidget {
  const _WeakWord({required this.weak});

  final WeakWord weak;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final word = weak.word;
    final meaning = word.annotation.isEmpty
        ? ''
        : wordMeaning(display: word.display, annotation: word.annotation);
    // 語・意味・回数を 1 つの読み上げにまとめる（Swift 版の `.accessibilityElement(children: .combine)`）。
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(TypleRadius.lg),
          border: Border.all(color: c.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    word.display == word.input
                        ? word.input
                        : '${word.display} ${word.input}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontFamily: 'monospace',
                    ),
                  ),
                  if (meaning.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      meaning,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: c.mutedForeground),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              l.dashboardWeakRuns(weak.runs),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: c.destructive,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
