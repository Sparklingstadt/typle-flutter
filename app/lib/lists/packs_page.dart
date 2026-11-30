import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/badge.dart';
import '../design/widgets/confirm.dart';
import '../design/widgets/page_layout.dart';
import '../design/widgets/toast.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../l10n/error_text.g.dart';
import '../l10n/format.dart';
import '../platform/file_open.dart';
import '../platform/file_share.dart';
import '../practice/practice_controller.dart';
import '../records/records_page.dart' show recordsListRequestProvider;
import '../state/providers.dart';
import 'pack_file_io.dart';
import 'pack_rows.dart';
import 'pack_toolbar.dart';

/// 保存したあとに指した行を緑にしておく時間（Swift 版の `PacksView.point`）。
const packHighlightDuration = Duration(milliseconds: 2400);

/// 行を指してから、そこまで動かすまでの間（行が開いて並ぶのを待つ）。
const _scrollDelay = Duration(milliseconds: 80);

/// 見出しの右の操作を、ページがこれより狭いと見出しの下に置く。
const _headerWrapBelow = 640.0;

/// パックの一覧で開いているパック（Swift 版の `AppModel.openPacks`）。リストやパックを編集しているあいだも開いた
/// ままにして、戻る行がそこにあるようにする。
final openPacksProvider = NotifierProvider<OpenPacks, Set<String>>(
  OpenPacks.new,
);

class OpenPacks extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void toggle(String id) =>
      state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};

  void open(Iterable<String> ids) => state = {...state, ...ids};
}

/// 単語パック（`/edit`。Swift 版の `PacksView`）：パックごとに開いて中のリストを見せ、検索・絞り込み・並び順と、
/// パックとリストの操作を持つ。[highlightPack]（`?pack=<id>`）と [highlightList]（`?list=<id>`）は保存したあとに
/// 指す行：そのパックを開き、行をしばらく緑にする。
class PacksPage extends ConsumerStatefulWidget {
  const PacksPage({super.key, this.highlightPack, this.highlightList});

  final String? highlightPack;
  final String? highlightList;

  @override
  ConsumerState<PacksPage> createState() => _PacksPageState();
}

class _PacksPageState extends ConsumerState<PacksPage> {
  final _query = TextEditingController();
  var _order = ListOrder.added;
  var _filter = const ListFilter();
  String? _pointedPack;
  String? _pointedList;
  String? _error;
  var _saving = false;

  /// 共有シートを出しているあいだ。もう一度押しても重ねて共有しない。
  var _exporting = false;

  Timer? _scrollTimer;
  Timer? _clearTimer;

  /// 指した行まで動かすための、行ごとのキー（`pack-<id>`・`list-<id>`）。
  final _rowKeys = <String, GlobalKey>{};

  GlobalKey _rowKey(String id) => _rowKeys.putIfAbsent(id, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    _schedulePoint();
  }

  @override
  void didUpdateWidget(PacksPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.highlightPack != widget.highlightPack ||
        oldWidget.highlightList != widget.highlightList) {
      _schedulePoint();
    }
  }

  @override
  void dispose() {
    _scrollTimer?.cancel();
    _clearTimer?.cancel();
    _query.dispose();
    super.dispose();
  }

  // MARK: 行を指す

  /// 作り終えてから指す（作っているあいだは、開いているパックを変えられない）。
  void _schedulePoint() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _point();
      }
    });
  }

  /// 道筋が指すパック（またはリストのパック）を開き、その行まで動かして、2.4 秒緑にする。
  void _point() {
    final highlightList = widget.highlightList;
    final library = ref.read(workspaceProvider).value?.library;
    final listPack = highlightList == null
        ? null
        : library?.lists
              .where((l) => l.id == highlightList)
              .firstOrNull
              ?.packId;
    final packId = widget.highlightPack ?? listPack;
    if (packId == null) {
      return;
    }
    ref.read(openPacksProvider.notifier).open([packId, ?listPack]);
    _scrollTimer?.cancel();
    _clearTimer?.cancel();
    setState(() {
      _pointedPack = highlightList == null ? packId : null;
      _pointedList = highlightList;
    });
    _scrollTimer = Timer(_scrollDelay, () {
      final target = highlightList == null
          ? 'pack-$packId'
          : 'list-$highlightList';
      if (_rowKeys[target]?.currentContext case final row?) {
        Scrollable.ensureVisible(
          row,
          alignment: 0.5,
          duration: const Duration(milliseconds: 300),
        );
      }
      _clearTimer = Timer(packHighlightDuration, () {
        if (mounted) {
          setState(() {
            _pointedPack = null;
            _pointedList = null;
          });
        }
      });
    });
  }

  /// この画面で作ったりコピーしたりした行を指す。見えるように、検索と絞り込みは外す。
  void _show({String? pack, String? list}) {
    setState(() {
      _query.clear();
      _filter = const ListFilter();
    });
    context.go(
      Uri(
        path: '/edit',
        queryParameters: {'pack': ?pack, 'list': ?list},
      ).toString(),
    );
  }

  // MARK: 操作

  void _notify(String text) => ref.read(toastProvider.notifier).show(text);

  String _suffix(AppLocalizations l, int n) =>
      n == 1 ? l.listsCopySuffix : l.listsCopySuffixNumbered(n);

  /// 変更を保存して、したことをトーストで言う。失敗したら理由を返す（確かめの画面が出す）。
  Future<String?> _change(String done, Future<void> Function() action) async {
    final l = AppLocalizations.of(context);
    // 保存のあいだに画面が捨てられても知らせられるよう、await の前に取っておく。
    final toast = ref.read(toastProvider.notifier);
    setState(() => _saving = true);
    try {
      await action();
      toast.show(done);
      if (mounted) {
        setState(() => _error = null);
      }
      return null;
    } on TypleError catch (e) {
      return errorText(l, e);
    } catch (_) {
      // TypleError でない失敗でも、確かめの画面を押せないまま残さず、理由を出す（Swift の errorText と同じ）。
      return errorText(l, const TypleError('saveFailed'));
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  /// 保存してできたものを返す。失敗したら一覧の上に理由を出して null。
  Future<T?> _create<T>(Future<T> Function() action) async {
    final l = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      final made = await action();
      if (mounted) {
        setState(() => _error = null);
      }
      return made;
    } on TypleError catch (e) {
      if (mounted) {
        setState(() => _error = errorText(l, e));
      }
      return null;
    } catch (_) {
      if (mounted) {
        setState(() => _error = errorText(l, const TypleError('saveFailed')));
      }
      return null;
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _copyPack(PackOverview item) async {
    final l = AppLocalizations.of(context);
    final pack = await _create(
      () => ref
          .read(workspaceProvider.notifier)
          .copyPack(item.pack.id, suffix: (n) => _suffix(l, n)),
    );
    if (pack != null && mounted) {
      _notify(l.wordListsPageCreated(pack.name));
      _show(pack: pack.id);
    }
  }

  Future<void> _copyList(WordList list) async {
    final l = AppLocalizations.of(context);
    final copy = await _create(
      () => ref
          .read(workspaceProvider.notifier)
          .duplicateList(list.id, suffix: (n) => _suffix(l, n)),
    );
    if (copy != null && mounted) {
      _notify(l.wordListsPageCreated(copy.name));
      _show(list: copy.id);
    }
  }

  /// [fileName] の [text] を共有シートに渡す。失敗したら一覧の上に理由を出し、理由を返す。
  Future<String?> _share(String fileName, String text, Rect origin) async {
    if (_exporting) {
      return null;
    }
    _exporting = true;
    final l = AppLocalizations.of(context);
    final sharer = ref.read(fileSharerProvider);
    String? failure;
    try {
      await sharer.shareText(fileName: fileName, text: text, origin: origin);
    } on TypleError catch (e) {
      failure = errorText(l, e);
    } catch (_) {
      // Exception でも Error でも、保存の失敗として出す。
      failure = errorText(l, const TypleError('saveFailed'));
    } finally {
      _exporting = false;
    }
    if (mounted) {
      setState(() => _error = failure);
    }
    return failure;
  }

  Future<String?> _exportCsv(WordList list, Rect origin) => _share(
    wordFilename(list.name, format: WordFileFormat.csv),
    encodeWordCsv(list.words),
    origin,
  );

  /// パックを `<パック名>.typle-pack.json` にして共有する。JSON は押したときに作る（組み立てのたびに全パックを
  /// 書かない）。書き出せなければ一覧の上に理由を出す。
  void _exportPack(PackOverview item, Rect origin) {
    final library = ref.read(workspaceProvider).value?.library;
    if (library == null) {
      return;
    }
    final ({String fileName, String text}) export;
    try {
      export = packFileExport(library, item.pack);
    } on TypleError catch (e) {
      setState(() => _error = errorText(AppLocalizations.of(context), e));
      return;
    } catch (_) {
      setState(
        () => _error = errorText(
          AppLocalizations.of(context),
          const TypleError('saveFailed'),
        ),
      );
      return;
    }
    _share(export.fileName, export.text, origin);
  }

  /// パックファイルを選んで、新しいパックとして足す（Swift 版の `PacksView.importFile`）。読めない・大きすぎる・
  /// 規則に反すれば理由を出し、何も保存しない。足せたら知らせて、その行を指す。
  Future<void> _importPack() async {
    if (_saving) {
      return;
    }
    final l = AppLocalizations.of(context);
    final toast = ref.read(toastProvider.notifier);
    setState(() {
      _error = null;
      _saving = true;
    });
    final WordPack pack;
    try {
      final file = await pickPackFile(ref.read(fileOpenerProvider));
      if (file == null) {
        return;
      }
      pack = await ref.read(workspaceProvider.notifier).importPack(file);
    } on TypleError catch (e) {
      if (mounted) {
        setState(() => _error = errorText(l, e));
      }
      return;
    } catch (_) {
      // ファイルを読めなかった（ディスクや権限の誤りなど）。
      if (mounted) {
        setState(() => _error = l.wordListsImportReadFailed);
      }
      return;
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
    // 取り込めたあとの知らせと移動は try の外：ここでの誤りを「読み込めませんでした」にしない。
    toast.show(l.wordListsPageCreated(pack.name));
    if (mounted) {
      _show(pack: pack.id);
    }
  }

  void _practice(String id) {
    ref.read(practiceRequestProvider.notifier).request(id);
    context.go('/practice');
  }

  void _showRecords(String id) {
    ref.read(recordsListRequestProvider.notifier).request(id);
    context.go('/records');
  }

  void _showRankings(String id) => context.go(
    Uri(path: '/rankings', queryParameters: {'list': id}).toString(),
  );

  Future<void> _deletePack(PackOverview item) {
    final l = AppLocalizations.of(context);
    return showDeleteConfirm(
      context,
      title: l.wordListsDeletePackTitle(item.pack.name),
      description: l.wordListsDeletePackDescription(
        item.lists.length,
        item.practiceCount,
      ),
      onConfirm: () => _change(
        l.wordListsPagePackDeleted(item.pack.name),
        () => ref.read(workspaceProvider.notifier).deletePack(item.pack.id),
      ),
    );
  }

  /// フォローを外すと、パックは記録ごと消える（Swift 版の `UnfollowSheet`）。
  Future<void> _unfollow(WordPack pack) {
    final l = AppLocalizations.of(context);
    return showDeleteConfirm(
      context,
      title: l.wordListsFollowTitle(pack.name),
      description: l.wordListsFollowDescription(pack.name),
      confirmLabel: l.wordListsFollowConfirm,
      busyLabel: l.wordListsFollowConfirming,
      onConfirm: () => _change(
        l.wordListsFollowDone(pack.name),
        () => ref.read(workspaceProvider.notifier).deletePack(pack.id),
      ),
    );
  }

  Future<void> _deleteList(Library library, ListOverview item) {
    final l = AppLocalizations.of(context);
    final lonePack = loneListPack(library, item.list.packId);
    final description = [
      item.practiceCount > 0
          ? l.wordListsDeleteWithRecords
          : l.wordListsDeleteListOnly,
      if (lonePack != null) l.wordListsDeleteLastInPack(lonePack.name),
    ].join(' ');
    return showDeleteConfirm(
      context,
      title: l.wordListsDeleteTitle(item.list.name),
      description: description,
      details: _DeleteListDetails(
        item: item,
        onExport: (origin) => _exportCsv(item.list, origin),
      ),
      onConfirm: () => _change(
        l.wordListsPageDeleted(item.list.name),
        () => ref.read(workspaceProvider.notifier).deleteList(item.list.id),
      ),
    );
  }

  // MARK: 画面

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final document = ref.watch(workspaceProvider).value;
    final narrow = MediaQuery.sizeOf(context).width < _headerWrapBelow;
    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        TypleButton(
          key: const Key('packs-catalog'),
          variant: TypleButtonVariant.outline,
          onPressed: () => context.go('/packs/catalog'),
          child: _Label(
            Icons.collections_bookmark_outlined,
            l.wordListsPageCatalog,
          ),
        ),
        const StorageBadge(),
      ],
    );
    return TyplePage(
      key: const Key('page-packs'),
      title: l.wordListsPageTitle,
      description: l.wordListsPageDescription,
      trailing: narrow ? null : actions,
      children: [
        if (narrow) actions,
        if (document == null)
          const SizedBox.shrink()
        else if (document.lists.isEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _EmptyPacks(onImport: _saving ? null : _importPack),
              if (_error case final error?) ...[
                const SizedBox(height: 12),
                _ErrorText(error),
              ],
            ],
          )
        else
          _manager(context, document),
      ],
    );
  }

  Widget _manager(BuildContext context, WorkspaceDocument document) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final library = document.library;
    final all = packOverviews(library);
    final locale = Localizations.localeOf(context).languageCode;
    final labels = packLabels(document.packs, locale: locale);
    final query = _query.text;
    final narrowed = jsTrim(query).isNotEmpty || _filter.isFiltered;
    final shown = sortPacks(
      [
        for (final o in all)
          if (matchesPackQuery(o, query) &&
              matchesLabels(
                _filter,
                category: o.pack.category,
                tags: o.pack.tags,
              ))
            o,
      ],
      order: _order,
      locale: locale,
    );
    final ownCount = ownListCount(library);
    final followedCount = followedPackCount(library.packs);
    final full = ownCount >= maxLists;
    final open = ref.watch(openPacksProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heading(
          l,
          ownCount: ownCount,
          followedCount: followedCount,
          full: full,
        ),
        if (full) ...[
          const SizedBox(height: 12),
          Text(
            l.wordListsManagerFull(maxLists),
            key: const Key('packs-full'),
            style: TextStyle(fontSize: 14, color: c.mutedForeground),
          ),
        ],
        if (_error case final error?) ...[
          const SizedBox(height: 12),
          _ErrorText(error),
        ],
        const SizedBox(height: 12),
        PackToolbar(
          query: _query,
          onQuery: (_) => setState(() {}),
          filter: _filter,
          onFilter: (f) => setState(() => _filter = f),
          order: _order,
          onOrder: (o) => setState(() => _order = o),
          labels: labels,
          shownCount: shown.length,
          totalCount: all.length,
          narrowed: narrowed,
        ),
        const SizedBox(height: 12),
        if (shown.isEmpty)
          _NoMatch(
            query: jsTrim(query),
            filtered: _filter.isFiltered,
            onClear: () => setState(() {
              _query.clear();
              _filter = const ListFilter();
            }),
          )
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
                for (final (i, item) in shown.indexed) ...[
                  if (i > 0) Divider(height: 1, color: c.border),
                  _packRow(
                    library,
                    item,
                    query: query,
                    open: narrowed || open.contains(item.pack.id),
                    full: full,
                    ownCount: ownCount,
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 12),
        Text(
          l.wordListsManagerCsvNote,
          style: TextStyle(fontSize: 12, color: c.mutedForeground),
        ),
      ],
    );
  }

  Widget _heading(
    AppLocalizations l, {
    required int ownCount,
    required int followedCount,
    required bool full,
  }) {
    final limit = l.wordListsManagerLimitTitle(maxLists, maxFollowedPacks);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Semantics(
          header: true,
          child: Text(
            l.wordListsManagerHeading,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        Tooltip(
          message: limit,
          child: CountBadge(
            l.wordListsManagerOwnCount(ownCount, maxLists),
            key: const Key('packs-own-count'),
          ),
        ),
        Tooltip(
          message: limit,
          child: CountBadge(
            l.wordListsManagerFollowedCount(followedCount, maxFollowedPacks),
            key: const Key('packs-followed-count'),
          ),
        ),
        TypleButton(
          key: const Key('packs-import'),
          variant: TypleButtonVariant.outline,
          onPressed: _saving ? null : _importPack,
          child: _Label(
            Icons.file_upload_outlined,
            l.wordListsManagerImportFile,
          ),
        ),
        TypleButton(
          key: const Key('packs-create-pack'),
          variant: TypleButtonVariant.outline,
          onPressed: () => context.go('/packs/create'),
          child: _Label(Icons.add, l.wordListsManagerCreatePack),
        ),
        TypleButton(
          key: const Key('packs-create-list'),
          onPressed: full ? null : () => context.go('/create'),
          child: _Label(Icons.add, l.wordListsManagerCreateList),
        ),
      ],
    );
  }

  Widget _packRow(
    Library library,
    PackOverview item, {
    required String query,
    required bool open,
    required bool full,
    required int ownCount,
  }) {
    final pack = item.pack;
    final followed = pack.isFollowed;
    final rows = visibleListRows(item, query);
    return KeyedSubtree(
      key: _rowKey('pack-${pack.id}'),
      child: PackRow(
        item: item,
        open: open,
        highlight: _pointedPack == pack.id,
        disabled: _saving,
        followed: followed,
        onToggle: () => ref.read(openPacksProvider.notifier).toggle(pack.id),
        onPractice: _practice,
        onEditPack: () =>
            context.go('/packs/edit/${Uri.encodeComponent(pack.id)}'),
        onAddList: full
            ? null
            : () => context.go(
                Uri(
                  path: '/create',
                  queryParameters: {'pack': pack.id},
                ).toString(),
              ),
        onCopy: ownCount + item.lists.length > maxLists
            ? null
            : () => _copyPack(item),
        onExport: (origin) => _exportPack(item, origin),
        onDelete: followed ? () => _unfollow(pack) : () => _deletePack(item),
        lists: [
          for (final row in rows)
            KeyedSubtree(
              key: _rowKey('list-${row.list.id}'),
              child: ListRow(
                item: row,
                highlight: _pointedList == row.list.id,
                disabled: _saving,
                canCopy: !full,
                readOnly: followed,
                onPractice: () => _practice(row.list.id),
                onEdit: () => context.go(
                  '/edit/list/${Uri.encodeComponent(row.list.id)}',
                ),
                onRankings: () => _showRankings(row.list.id),
                onRecords: () => _showRecords(row.list.id),
                onExport: (origin) => _exportCsv(row.list, origin),
                onCopy: () => _copyList(row.list),
                onDelete: () => _deleteList(library, row),
              ),
            ),
        ],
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
      key: const Key('packs-error'),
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

/// パックがまだないときの案内と、始め方（Swift 版の `emptyLists`）。
class _EmptyPacks extends StatelessWidget {
  const _EmptyPacks({required this.onImport});

  /// ファイルから取り込む。保存しているあいだは null。
  final VoidCallback? onImport;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    return _DashedBox(
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
      child: Column(
        children: [
          const IconTile(Icons.playlist_add, size: 48),
          const SizedBox(height: 16),
          Text(
            l.wordListsEmptyPackTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Text(
              l.wordListsEmptyPackDescription,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: c.mutedForeground),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              TypleButton(
                key: const Key('empty-catalog'),
                onPressed: () => context.go('/packs/catalog'),
                child: _Label(
                  Icons.collections_bookmark_outlined,
                  l.wordListsEmptyCatalogLink,
                ),
              ),
              TypleButton(
                key: const Key('empty-create'),
                variant: TypleButtonVariant.outline,
                onPressed: () => context.go('/create'),
                child: _Label(Icons.add, l.wordListsManagerCreateList),
              ),
              TypleButton(
                key: const Key('empty-import'),
                variant: TypleButtonVariant.outline,
                onPressed: onImport,
                child: _Label(
                  Icons.file_upload_outlined,
                  l.wordListsManagerImportFile,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 検索と絞り込みで何も残らないとき。
class _NoMatch extends StatelessWidget {
  const _NoMatch({
    required this.query,
    required this.filtered,
    required this.onClear,
  });

  final String query;
  final bool filtered;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    return _DashedBox(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        children: [
          Text(
            query.isEmpty
                ? l.wordListsFilterNoMatch
                : l.wordListsManagerNoMatch(query),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: c.mutedForeground),
          ),
          const SizedBox(height: 12),
          TypleButton(
            key: const Key('packs-clear-search'),
            variant: TypleButtonVariant.outline,
            onPressed: onClear,
            child: Text(
              filtered
                  ? l.wordListsFilterClearAll
                  : l.wordListsManagerClearSearch,
            ),
          ),
        ],
      ),
    );
  }
}

/// 角の丸い枠の箱（Web 版の破線の枠）。
class _DashedBox extends StatelessWidget {
  const _DashedBox({required this.padding, required this.child});

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(TypleRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: child,
    );
  }
}

/// 消すリストが持つものと、単語を残すための CSV（Swift 版の `DeleteListDetails`）。
class _DeleteListDetails extends StatefulWidget {
  const _DeleteListDetails({required this.item, required this.onExport});

  final ListOverview item;

  /// 書き出して、失敗したら理由を返す。理由は確かめの中に出す（後ろの一覧の上では見えない）。
  final Future<String?> Function(Rect origin) onExport;

  @override
  State<_DeleteListDetails> createState() => _DeleteListDetailsState();
}

class _DeleteListDetailsState extends State<_DeleteListDetails> {
  String? _failure;

  Future<void> _export(Rect origin) async {
    final failure = await widget.onExport(origin);
    if (mounted) {
      setState(() => _failure = failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final last = item.lastPracticed;
    final usage = last == null
        ? l.wordListsDeleteNoRecords
        : l.wordListsDeleteRecords(
            item.practiceCount,
            formatDay(
              l,
              DateTime.fromMillisecondsSinceEpoch(last.toInt(), isUtc: true),
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: c.muted.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(TypleRadius.lg),
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.list.name,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${l.wordListsDeleteWordCount(item.list.words.length)} · $usage',
                style: TextStyle(fontSize: 13, color: c.mutedForeground),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              l.wordListsDeleteExportHint,
              style: TextStyle(fontSize: 13, color: c.mutedForeground),
            ),
            Builder(
              builder: (anchor) => TypleButton(
                key: const Key('delete-export'),
                variant: TypleButtonVariant.outline,
                size: TypleButtonSize.lg,
                onPressed: () {
                  final box = anchor.findRenderObject() as RenderBox;
                  _export(box.localToGlobal(Offset.zero) & box.size);
                },
                child: _Label(Icons.ios_share, l.wordListsDeleteExport),
              ),
            ),
          ],
        ),
        if (_failure case final failure?) ...[
          const SizedBox(height: 8),
          Text(
            failure,
            key: const Key('delete-export-failure'),
            style: TextStyle(fontSize: 13, color: c.destructive),
          ),
        ],
      ],
    );
  }
}
