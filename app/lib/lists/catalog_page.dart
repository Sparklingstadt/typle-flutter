import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/confirm.dart';
import '../design/widgets/page_layout.dart';
import '../design/widgets/toast.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../l10n/error_text.g.dart';
import '../state/providers.dart';
import 'pack_rows.dart';
import '../design/widgets/dashed_box.dart';

/// 行の名前の右にボタンを並べられない幅。狭ければボタンは名前の下に回す。
const _rowWrapBelow = 560.0;

/// 公式パック（Swift 版の `CatalogView`）：すべての公式パックを、フォロー・開く・フォロー解除できるように並べる。
/// 関心があれば、合うパックを先に別の節に出す。フォローしてもこの画面に残り、続けてフォローできる。
class CatalogPage extends ConsumerStatefulWidget {
  const CatalogPage({super.key});

  @override
  ConsumerState<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends ConsumerState<CatalogPage> {
  String? _error;
  var _saving = false;

  Future<void> _follow(OfficialPack entry) async {
    final l = AppLocalizations.of(context);
    // 保存を待つあいだに画面が捨てられても知らせられるよう、await の前に取っておく。
    final toast = ref.read(toastProvider.notifier);
    setState(() => _saving = true);
    try {
      final pack = await ref.read(workspaceProvider.notifier).follow(entry);
      toast.show(l.wordListsCatalogFollowed(pack.name));
      if (mounted) {
        setState(() => _error = null);
      }
    } on TypleError catch (e) {
      if (mounted) {
        setState(() => _error = errorText(l, e));
      }
    } catch (_) {
      // TypleError でない失敗でも理由を出す（Swift の errorText(error) と同じ）。
      if (mounted) {
        setState(() => _error = errorText(l, const TypleError('saveFailed')));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  /// フォローを外すと、パックは記録ごと消えるので確かめる（Swift 版の `UnfollowSheet`）。
  Future<void> _unfollow(WordPack pack) {
    final l = AppLocalizations.of(context);
    final toast = ref.read(toastProvider.notifier);
    final workspace = ref.read(workspaceProvider.notifier);
    return showDeleteConfirm(
      context,
      title: l.wordListsFollowTitle(pack.name),
      description: l.wordListsFollowDescription(pack.name),
      confirmLabel: l.wordListsFollowConfirm,
      busyLabel: l.wordListsFollowConfirming,
      onConfirm: () async {
        try {
          await workspace.deletePack(pack.id);
          toast.show(l.wordListsFollowDone(pack.name));
          return null;
        } on TypleError catch (e) {
          return errorText(l, e);
        } catch (_) {
          // TypleError でない失敗でも確かめを止めない（ほかの 2 か所のフォロー解除と同じ）。
          return errorText(l, const TypleError('saveFailed'));
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final document = ref.watch(workspaceProvider).value;
    final library = document?.library ?? Library.empty;
    final interests = document?.interests ?? defaultInterests;
    final entries = catalogEntries(library);
    bool matches(CatalogEntry e) => matchesInterests(
      interests,
      category: e.entry.pack.category,
      tags: e.entry.pack.tags,
    );
    final full = followedPackCount(library.packs) >= maxFollowedPacks;
    Widget cards(List<CatalogEntry> items) =>
        _Cards(items: items, library: library, full: full, page: this);

    return TyplePage(
      key: const Key('page-catalog'),
      title: l.wordListsCatalogTitle,
      description: l.wordListsCatalogDescription,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Transform.translate(
            offset: const Offset(-8, 0),
            child: TypleButton(
              key: const Key('catalog-back'),
              variant: TypleButtonVariant.ghost,
              onPressed: () => context.go('/edit'),
              child: _Label(
                Icons.arrow_back,
                l.wordListsCatalogBack,
                color: c.mutedForeground,
              ),
            ),
          ),
        ),
        if (_error != null) _ErrorText(_error!),
        if (interests.isEmpty)
          cards(entries)
        else ...[
          Column(
            key: const Key('catalog-matching'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: _SectionTitle(l.wordListsCatalogMatching)),
                  const SizedBox(width: 12),
                  InkWell(
                    key: const Key('catalog-change-interests'),
                    onTap: () => context.go('/interests'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        l.wordListsCatalogChangeInterests,
                        style: const TextStyle(
                          fontSize: 14,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (entries.where(matches).isEmpty)
                _NoMatching(l.wordListsCatalogNoMatching)
              else
                cards(entries.where(matches).toList()),
            ],
          ),
          if (entries.any((e) => !matches(e)))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                key: const Key('catalog-others'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SectionTitle(l.wordListsCatalogOthers),
                  const SizedBox(height: 12),
                  cards(entries.where((e) => !matches(e)).toList()),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

/// パックのカードを枠の中に区切り線で並べる。
class _Cards extends StatelessWidget {
  const _Cards({
    required this.items,
    required this.library,
    required this.full,
    required this.page,
  });

  final List<CatalogEntry> items;
  final Library library;
  final bool full;
  final _CatalogPageState page;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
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
          for (final (i, item) in items.indexed) ...[
            if (i > 0) Divider(height: 1, color: c.border),
            _card(context, item),
          ],
        ],
      ),
    );
  }

  Widget _card(BuildContext context, CatalogEntry item) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final entry = item.entry;
    final id = entry.catalogId;
    // フォローはフォローしたパックの上限を 1 つ使う（リストは maxLists に数えない）。
    final owned = item.followed
        ? (library.packs
                  .where((p) => p.origin?.catalogId == entry.catalogId)
                  .firstOrNull ??
              library.packs.where((p) => p.id == entry.catalogId).firstOrNull)
        : null;
    final words = entry.lists.fold<int>(0, (n, list) => n + list.words.length);
    final saving = page._saving;
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            entry.pack.name,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: labelChips(
            context,
            category: entry.pack.category,
            tags: entry.pack.tags,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${l.wordListsPackLists(entry.lists.length)} · '
          '${l.wordListsPackWordCount(words)}',
          style: TextStyle(
            fontSize: 13,
            color: c.mutedForeground,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (!item.followed && full) ...[
          const SizedBox(height: 6),
          Text(
            l.wordListsCatalogFull(maxFollowedPacks),
            style: TextStyle(fontSize: 13, color: c.mutedForeground),
          ),
        ],
      ],
    );
    final buttons = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (owned != null)
          TypleButton(
            key: Key('catalog-open-$id'),
            variant: TypleButtonVariant.outline,
            onPressed: () => context.go(
              Uri(
                path: '/edit',
                queryParameters: {'pack': owned.id},
              ).toString(),
            ),
            child: _Label(Icons.open_in_new, l.wordListsCatalogOpen),
          ),
        if (item.followed) ...[
          TypleButton(
            key: Key('catalog-following-$id'),
            onPressed: null,
            child: _Label(Icons.check, l.wordListsCatalogFollowing),
          ),
          if (owned != null)
            Semantics(
              label: l.wordListsCatalogUnfollowPack(entry.pack.name),
              button: true,
              excludeSemantics: true,
              onTap: saving ? null : () => page._unfollow(owned),
              child: TypleButton(
                key: Key('catalog-unfollow-$id'),
                variant: TypleButtonVariant.outline,
                onPressed: saving ? null : () => page._unfollow(owned),
                child: _Label(
                  Icons.person_remove_outlined,
                  l.wordListsFollowUnfollow,
                ),
              ),
            ),
        ] else
          Semantics(
            label: l.wordListsCatalogFollowPack(entry.pack.name),
            button: true,
            excludeSemantics: true,
            enabled: !(full || saving),
            onTap: full || saving ? null : () => page._follow(entry),
            child: TypleButton(
              key: Key('catalog-follow-$id'),
              onPressed: full || saving ? null : () => page._follow(entry),
              child: _Label(Icons.add, l.wordListsCatalogFollow),
            ),
          ),
      ],
    );
    return Padding(
      key: Key('catalog-pack-$id'),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth < _rowWrapBelow
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [info, const SizedBox(height: 12), buttons],
              )
            : Row(
                children: [
                  Expanded(child: info),
                  const SizedBox(width: 16),
                  buttons,
                ],
              ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
  );
}

/// 合うパックがないときの、破線の枠の案内。
class _NoMatching extends StatelessWidget {
  const _NoMatching(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return DashedBox(
      key: const Key('catalog-no-matching'),
      color: c.border,
      radius: TypleRadius.xl,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 14, color: c.mutedForeground),
      ),
    );
  }
}

/// 印と文字のボタンの中身。
class _Label extends StatelessWidget {
  const _Label(this.icon, this.text, {this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: color),
      const SizedBox(width: 6),
      Flexible(
        child: Text(text, style: TextStyle(color: color)),
      ),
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
      key: const Key('catalog-error'),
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
