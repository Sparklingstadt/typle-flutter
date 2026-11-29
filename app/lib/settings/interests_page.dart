import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/confirm.dart';
import '../design/widgets/page_layout.dart';
import '../design/widgets/toast.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../l10n/error_text.g.dart';
import '../state/providers.dart';
import '../design/widgets/dashed_box.dart';

/// 画面の最大の幅（Swift 版の `PageScroll(maxWidth: 896)`）。
const _maxWidth = 896.0;

/// 関心（Swift 版の `InterestsView`）：選ぶ関心（InterestSettings）と、それに合う公式パックのフォローとフォロー解除
/// （InterestPacks）。関心は押すとすぐ保存する。パックは「追加」か下のバーのボタンを待つ。
class InterestsPage extends ConsumerStatefulWidget {
  const InterestsPage({super.key});

  @override
  ConsumerState<InterestsPage> createState() => _InterestsPageState();
}

class _InterestsPageState extends ConsumerState<InterestsPage> {
  /// 保存は一度に 1 つ（Web 版の `saving`）。どのボタンもそれを待つ。
  var _saving = false;
  String? _error;

  /// 動かしたスイッチ（catalog id ごと）。ほかは、フォローしているかを出す。
  final _moved = <String, bool>{};

  /// チェックを付けたパックの catalog id。一覧から外れたパックは残るが、数えない。
  final _checked = <String>{};

  List<String> get _interests =>
      ref.read(workspaceProvider).value?.interests ?? defaultInterests;

  List<CatalogEntry> _entries(Library library, List<String> interests) => [
    for (final e in catalogEntries(library))
      if (matchesInterests(
        interests,
        category: e.entry.pack.category,
        tags: e.entry.pack.tags,
      ))
        e,
  ];

  bool _isOn(CatalogEntry item) =>
      _moved[item.entry.catalogId] ?? item.followed;

  /// すぐ保存する。失敗したら最後に保存した選びのまま、理由を上に出す。
  Future<void> _toggle(String id) async {
    final l = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      await ref
          .read(workspaceProvider.notifier)
          .setInterests(toggleInterest(_interests, id));
      if (mounted) {
        setState(() => _error = null);
      }
    } on TypleError catch (e) {
      if (mounted) {
        setState(() => _error = errorText(l, e));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  /// すぐ行う。フォローを外すパックがあれば先に確かめる。
  Future<void> _request(
    List<CatalogChoice> change,
    String label,
    List<CatalogEntry> entries,
  ) async {
    if (change.any((c) => !c.follow)) {
      final l = AppLocalizations.of(context);
      await showDeleteConfirm(
        context,
        title: l.interestsPacksConfirmTitle,
        description: l.interestsPacksConfirmDescription(
          _names(l, change, entries),
        ),
        confirmLabel: label,
        busyLabel: l.interestsPacksSaving,
        onConfirm: () => _apply(change),
      );
    } else {
      final failure = await _apply(change);
      if (failure != null && mounted) {
        setState(() => _error = failure);
      }
    }
  }

  String _names(
    AppLocalizations l,
    List<CatalogChoice> change,
    List<CatalogEntry> entries,
  ) => [
    for (final item in entries)
      if (change.any((c) => !c.follow && c.catalogId == item.entry.catalogId))
        '「${item.entry.pack.name}」',
  ].join(l.interestsPacksSeparator);

  /// 変更を保存する。失敗したら理由を返す。うまくいけば何をしたかを言い、行ったパックはフォローしているかを
  /// また出して、選択から外れる。
  Future<String?> _apply(List<CatalogChoice> change) async {
    final l = AppLocalizations.of(context);
    // 保存のあいだに画面が捨てられても知らせられるよう、await の前に取っておく。
    final toast = ref.read(toastProvider.notifier);
    setState(() => _saving = true);
    try {
      await ref
          .read(workspaceProvider.notifier)
          .updateLibrary((library) => applyCatalogChoices(library, change));
      final followed = change.where((c) => c.follow).length;
      final unfollowed = change.length - followed;
      final text = [
        if (followed > 0) l.interestsPacksDoneFollowed(followed),
        if (unfollowed > 0) l.interestsPacksDoneUnfollowed(unfollowed),
      ].join().trim();
      toast.show(text);
      final applied = {for (final c in change) c.catalogId};
      if (mounted) {
        setState(() {
          _error = null;
          _moved.removeWhere((id, _) => applied.contains(id));
          _checked.removeAll(applied);
        });
      }
      return null;
    } on TypleError catch (e) {
      return errorText(l, e);
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final document = ref.watch(workspaceProvider).value;
    final interests = document?.interests ?? defaultInterests;
    final entries = _entries(document?.library ?? Library.empty, interests);
    return Column(
      key: const Key('page-interests'),
      children: [
        Expanded(
          child: TyplePage(
            title: l.interestsTitle,
            description: l.interestsDescription,
            maxWidth: _maxWidth,
            children: [
              if (_error != null) _ErrorText(_error!),
              // Swift 版の VStack(spacing: 32)：選ぶ欄とパックの欄のあいだは 32。
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KeyedSubtree(
                    key: const Key('interests-choose'),
                    child: _settings(l, interests),
                  ),
                  const SizedBox(height: 32),
                  KeyedSubtree(
                    key: const Key('interests-packs'),
                    child: _packs(l, interests, entries),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (interests.isNotEmpty) _bar(l, entries),
      ],
    );
  }

  // MARK: InterestSettings

  Widget _settings(AppLocalizations l, List<String> interests) {
    final c = TypleColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in interestOptions)
              _chip(option.id, interestParentName(l, option.id), interests),
          ],
        ),
        for (final option in interestOptions)
          if (interests.contains(option.id)) ...[
            const SizedBox(height: 20),
            Semantics(
              key: Key('interest-children-${option.id}'),
              container: true,
              explicitChildNodes: true,
              label: l.interestsChildrenLabel(interestParentName(l, option.id)),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(TypleRadius.xl),
                  border: Border.all(color: c.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        interestParentName(l, option.id),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final child in option.children)
                          _chip(child.id, interestName(l, child.id), interests),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
      ],
    );
  }

  Widget _chip(String id, String label, List<String> interests) {
    final c = TypleColors.of(context);
    final on = interests.contains(id);
    final shape = StadiumBorder(
      side: BorderSide(color: on ? c.primary : c.border),
    );
    return Semantics(
      selected: on,
      button: true,
      child: Opacity(
        opacity: _saving ? 0.6 : 1,
        child: Material(
          color: on ? c.primary : c.card,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: Key('interest-chip-$id'),
            onTap: _saving ? null : () => _toggle(id),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: on ? c.primaryForeground : c.foreground,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // MARK: InterestPacks

  Widget _packs(
    AppLocalizations l,
    List<String> interests,
    List<CatalogEntry> entries,
  ) {
    final c = TypleColors.of(context);
    if (interests.isEmpty) {
      return _Note(l.interestsPacksPick);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l.interestsPacksTitle,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l.interestsPacksDescription,
          style: TextStyle(fontSize: 14, color: c.mutedForeground),
        ),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          _Note(l.interestsPacksNone)
        else
          Container(
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(TypleRadius.xl),
              border: Border.all(color: c.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, item) in entries.indexed) ...[
                  if (i > 0) Divider(height: 1, color: c.border),
                  _row(l, item),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _row(AppLocalizations l, CatalogEntry item) {
    final c = TypleColors.of(context);
    final entry = item.entry;
    final id = entry.catalogId;
    final words = entry.lists.fold<int>(0, (n, list) => n + list.words.length);
    final names = entry.lists
        .map((list) => list.name)
        .join(l.interestsPacksSeparator);
    return Padding(
      key: Key('interests-pack-$id'),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Semantics(
            label: l.interestsPacksSelect(entry.pack.name),
            child: _CheckBox(
              key: Key('interests-pack-check-$id'),
              state: _checked.contains(id) ? true : false,
              onTap: _saving
                  ? null
                  : () => setState(() {
                      if (!_checked.remove(id)) {
                        _checked.add(id);
                      }
                    }),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    entry.pack.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Semantics(
                  label: '${l.interestsPacksLists}: $names',
                  excludeSemantics: true,
                  child: Text(
                    names,
                    style: TextStyle(fontSize: 13, color: c.mutedForeground),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l.wordListsPackWordCount(words),
                  style: TextStyle(
                    fontSize: 13,
                    color: c.mutedForeground,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Semantics(
            label: l.interestsPacksSwitch(entry.pack.name),
            child: Switch(
              key: Key('interests-pack-switch-$id'),
              value: _isOn(item),
              activeTrackColor: c.primary,
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _moved[id] = value),
            ),
          ),
        ],
      ),
    );
  }

  /// 下のバー：すべて選択と、チェックしたパックをフォロー・フォロー解除するボタン、スイッチを行う「追加」。
  Widget _bar(AppLocalizations l, List<CatalogEntry> entries) {
    final c = TypleColors.of(context);
    final selected = [
      for (final e in entries)
        if (_checked.contains(e.entry.catalogId)) e,
    ];
    final toFollow = [
      for (final e in selected)
        if (!e.followed)
          CatalogChoice(catalogId: e.entry.catalogId, follow: true),
    ];
    final toUnfollow = [
      for (final e in selected)
        if (e.followed)
          CatalogChoice(catalogId: e.entry.catalogId, follow: false),
    ];
    final choices = [
      for (final e in entries)
        if (_isOn(e) != e.followed)
          CatalogChoice(catalogId: e.entry.catalogId, follow: !e.followed),
    ];
    final bool? all = selected.isEmpty
        ? false
        : selected.length == entries.length
        ? true
        : null;
    final selectAll = entries.isEmpty
        ? null
        : Semantics(
            button: true,
            label: l.interestsPacksSelectAll,
            value: l.interestsPacksSelected(selected.length),
            excludeSemantics: true,
            child: InkWell(
              key: const Key('interests-select-all'),
              onTap: _saving
                  ? null
                  : () => setState(() {
                      if (all == true) {
                        _checked.clear();
                      } else {
                        _checked.addAll(entries.map((e) => e.entry.catalogId));
                      }
                    }),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 36),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _CheckMark(state: all),
                    const SizedBox(width: 10),
                    Text(
                      l.interestsPacksSelectAll,
                      style: TextStyle(fontSize: 14, color: c.foreground),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      l.interestsPacksSelected(selected.length),
                      style: TextStyle(
                        fontSize: 14,
                        color: c.mutedForeground,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
    final buttons = Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.end,
      children: [
        TypleButton(
          key: const Key('interests-follow-selected'),
          variant: TypleButtonVariant.outline,
          onPressed: _saving || toFollow.isEmpty
              ? null
              : () =>
                    _request(toFollow, l.interestsPacksFollowSelected, entries),
          child: _Label(Icons.playlist_add, l.interestsPacksFollowSelected),
        ),
        TypleButton(
          key: const Key('interests-unfollow-selected'),
          variant: TypleButtonVariant.outline,
          onPressed: _saving || toUnfollow.isEmpty
              ? null
              : () => _request(
                  toUnfollow,
                  l.interestsPacksUnfollowSelected,
                  entries,
                ),
          child: _Label(
            Icons.playlist_remove,
            l.interestsPacksUnfollowSelected,
          ),
        ),
        TypleButton(
          key: const Key('interests-add'),
          onPressed: _saving || choices.isEmpty
              ? null
              : () => _request(choices, l.interestsPacksAdd, entries),
          child: _Label(Icons.add, l.interestsPacksAdd),
        ),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.card,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth - 64),
              // 「すべて選択」は左、ボタンは右。収まらなければボタンを下に回す。
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 640;
                  if (wide) {
                    return Row(children: [?selectAll, const Spacer(), buttons]);
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (selectAll != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: selectAll,
                        ),
                      const SizedBox(height: 8),
                      Align(alignment: Alignment.centerRight, child: buttons),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// チェックの印。null は一部だけ（すべて選択の途中）。
class _CheckMark extends StatelessWidget {
  const _CheckMark({required this.state});

  final bool? state;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return ExcludeSemantics(
      child: Icon(
        switch (state) {
          true => Icons.check_box,
          null => Icons.indeterminate_check_box,
          false => Icons.check_box_outline_blank,
        },
        size: 20,
        color: state == false ? c.mutedForeground : c.primary,
      ),
    );
  }
}

/// 押せるチェック（Web 版の accent-primary の checkbox）。
class _CheckBox extends StatelessWidget {
  const _CheckBox({super.key, required this.state, required this.onTap});

  final bool state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: state,
    button: true,
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 28,
        height: 28,
        child: Center(child: _CheckMark(state: state)),
      ),
    ),
  );
}

/// 破線の枠の案内。
class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return DashedBox(
      key: const Key('interests-note'),
      color: c.border,
      radius: TypleRadius.xl,
      background: c.card,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Text(
        text,
        style: TextStyle(fontSize: 14, color: c.mutedForeground),
      ),
    );
  }
}

/// 印と文字のボタンの中身。
class _Label extends StatelessWidget {
  const _Label(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16),
      const SizedBox(width: 6),
      Flexible(child: Text(text)),
    ],
  );
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Row(
      key: const Key('interests-error'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.error_outline, size: 15, color: c.destructive),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 13, color: c.destructive),
          ),
        ),
      ],
    );
  }
}

/// 関心の親の名前（`interests.parent.<id>`、Web 版の `interests.parents`）。知らない id はそのまま。
String interestParentName(AppLocalizations l, String id) => switch (id) {
  'language' => l.interestsParentLanguage,
  'programming' => l.interestsParentProgramming,
  _ => id,
};

/// 子の関心の名前。id の最後の部分で引く（`interests.name.<id>`、Web 版の `interests.children`）。
String interestName(AppLocalizations l, String id) =>
    switch (id.split('/').last) {
      'zh' => l.interestsNameZh,
      'ru' => l.interestsNameRu,
      'ko' => l.interestsNameKo,
      'en' => l.interestsNameEn,
      'es' => l.interestsNameEs,
      'fr' => l.interestsNameFr,
      'de' => l.interestsNameDe,
      'cs' => l.interestsNameCs,
      'ja' => l.interestsNameJa,
      'go' => l.interestsNameGo,
      'kotlin' => l.interestsNameKotlin,
      'java' => l.interestsNameJava,
      'typescript' => l.interestsNameTypescript,
      'php' => l.interestsNamePhp,
      'ruby' => l.interestsNameRuby,
      'sql' => l.interestsNameSql,
      'linux' => l.interestsNameLinux,
      'vim' => l.interestsNameVim,
      'test' => l.interestsNameTest,
      'node' => l.interestsNameNode,
      'shell' => l.interestsNameShell,
      'cloud' => l.interestsNameCloud,
      _ => id,
    };
