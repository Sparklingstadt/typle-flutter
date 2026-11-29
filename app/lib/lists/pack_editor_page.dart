import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/confirm.dart';
import '../design/widgets/page_layout.dart';
import '../design/widgets/screen_notice.dart';
import '../design/widgets/toast.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../l10n/error_text.g.dart';
import '../state/providers.dart';
import 'editor_guard.dart';

/// パックを作成（`/packs/create`、[packId] なし）とパックの編集（`/packs/edit/<id>`）。Swift 版の
/// `PackEditorView`。パックは保存済みのリストでできていて、選んだリストはそこへ動く。今あるパックは項目と
/// リストの順番を変える。フォローしているパックには編集の欄を出さない：複製するかフォローを外す。
class PackEditorPage extends ConsumerWidget {
  const PackEditorPage({super.key, this.packId});

  final String? packId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final document = ref.watch(workspaceProvider).value;
    if (document == null) {
      return const _Frame(children: []);
    }
    final packId = this.packId;
    if (packId != null) {
      final pack = document.packs.where((p) => p.id == packId).firstOrNull;
      if (pack == null) {
        return _Frame(
          children: [
            ScreenNotice(
              text: errorText(l, const TypleError('packDeleted')),
              link: l.wordListsPageTitle,
              onLink: () => context.go('/edit'),
            ),
          ],
        );
      }
      if (pack.isFollowed) {
        return _FollowedPack(pack: pack);
      }
      return _PackForm(key: ValueKey('pack-form-${pack.id}'), pack: pack);
    }
    if (_ownLists(document).isEmpty) {
      return _Frame(
        children: [
          ScreenNotice(
            text: l.wordListsPackEditorNoLists,
            link: l.wordListsPackEditorCreateList,
            onLink: () => context.go('/create'),
          ),
        ],
      );
    }
    // 離れるたびに代が進み、次に開くときは新しい下書きになる。
    final generation = ref.watch(packCreateGenerationProvider);
    return _PackForm(key: ValueKey('pack-create-$generation'), pack: null);
  }
}

/// 新しいパックにまとめられるリスト：フォローしているパックのリストはカタログのもので、動かせない。
List<WordList> _ownLists(WorkspaceDocument document) {
  final own = {for (final p in ownPacks(document.packs)) p.id};
  return [
    for (final l in document.lists)
      if (own.contains(l.packId)) l,
  ];
}

String _packsPath([String? pack]) => Uri(
  path: '/edit',
  queryParameters: pack == null ? null : {'pack': pack},
).toString();

// MARK: フォロー中

/// フォローしているパック：名前と、編集の欄がない理由と、その先（戻る・複製・フォロー解除）。
class _FollowedPack extends ConsumerStatefulWidget {
  const _FollowedPack({required this.pack});

  final WordPack pack;

  @override
  ConsumerState<_FollowedPack> createState() => _FollowedPackState();
}

class _FollowedPackState extends ConsumerState<_FollowedPack> {
  String? _copyError;
  var _saving = false;

  Future<void> _copy() async {
    final l = AppLocalizations.of(context);
    final toast = ref.read(toastProvider.notifier);
    setState(() => _saving = true);
    try {
      final copy = await ref
          .read(workspaceProvider.notifier)
          .copyPack(
            widget.pack.id,
            suffix: (n) =>
                n == 1 ? l.listsCopySuffix : l.listsCopySuffixNumbered(n),
          );
      toast.show(l.wordListsPageCreated(copy.name));
      if (mounted) {
        context.go(_packsPath(copy.id));
      }
    } on TypleError catch (e) {
      if (mounted) {
        setState(() => _copyError = errorText(l, e));
      }
    } catch (_) {
      // TypleError でなくても理由を出す（Swift の errorText(error) と同じ）。
      if (mounted) {
        setState(
          () => _copyError = errorText(l, const TypleError('saveFailed')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  /// フォローを外すと、パックは記録ごと消える（Swift 版の `UnfollowSheet`）。外したら一覧へ。
  Future<void> _unfollow() async {
    final l = AppLocalizations.of(context);
    final pack = widget.pack;
    // 外すとこの画面は消えるので、移る先とトーストは先に持っておく。
    final router = GoRouter.of(context);
    final toast = ref.read(toastProvider.notifier);
    final workspace = ref.read(workspaceProvider.notifier);
    var unfollowed = false;
    await showDeleteConfirm(
      context,
      title: l.wordListsFollowTitle(pack.name),
      description: l.wordListsFollowDescription(pack.name),
      confirmLabel: l.wordListsFollowConfirm,
      busyLabel: l.wordListsFollowConfirming,
      onConfirm: () async {
        try {
          await workspace.deletePack(pack.id);
        } on TypleError catch (e) {
          return errorText(l, e);
        } catch (_) {
          return errorText(l, const TypleError('saveFailed'));
        }
        toast.show(l.wordListsFollowDone(pack.name));
        unfollowed = true;
        return null;
      },
    );
    if (unfollowed) {
      router.go('/edit');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final pack = widget.pack;
    final library = ref.watch(workspaceProvider).value?.library;
    final mine = library?.lists.where((x) => x.packId == pack.id).length ?? 0;
    final room = library != null && ownListCount(library) + mine <= maxLists;
    return _Frame(
      children: [
        Text(
          pack.name,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: c.foreground,
          ),
        ),
        if (_copyError case final error?) _FieldError(error),
        ScreenNotice(text: errorText(l, const TypleError('packFollowed'))),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            TypleButton(
              key: const Key('followed-back'),
              variant: TypleButtonVariant.outline,
              onPressed: () => context.go(_packsPath(pack.id)),
              child: _Label(Icons.arrow_back, l.wordListsCatalogBack),
            ),
            TypleButton(
              key: const Key('followed-copy'),
              onPressed: _saving || !room ? null : _copy,
              child: _Label(Icons.copy_outlined, l.wordListsPackCopy),
            ),
            TypleButton(
              key: const Key('followed-unfollow'),
              variant: TypleButtonVariant.destructive,
              onPressed: _saving ? null : _unfollow,
              child: _Label(
                Icons.person_remove_outlined,
                l.wordListsFollowUnfollow,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// MARK: 編集の欄

/// 項目の比べ：説明・カテゴリ・タグは、ないことと空を同じに見る（samePackInput）。
bool _sameInput(PackInput a, PackInput b) =>
    a.name == b.name &&
    (a.description ?? '') == (b.description ?? '') &&
    (a.category ?? '') == (b.category ?? '') &&
    _sameStrings(a.tags ?? const [], b.tags ?? const []);

bool _sameStrings(List<String> a, List<String> b) {
  if (a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}

/// PackEditor の欄：パックの項目、そのあとに（作るなら）まとめるリスト、（編集なら）リストの順番、保存の帯。
/// 保存していない変更があれば、離れる前に確かめる。
class _PackForm extends ConsumerStatefulWidget {
  const _PackForm({super.key, required this.pack});

  final WordPack? pack;

  @override
  ConsumerState<_PackForm> createState() => _PackFormState();
}

class _PackFormState extends ConsumerState<_PackForm> {
  late final EditorGuard _guard;

  /// 見えている枝にあるか。隠れているあいだは確認（[EditorGuard]）に触らない。
  var _active = true;
  late PackInput _initialFields;
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _category = TextEditingController();
  final _tagDraft = TextEditingController();
  final _query = TextEditingController();
  final _nameFocus = FocusNode();
  List<String> _tags = const [];
  List<String> _storedOrder = const [];
  List<String> _initialOrder = const [];
  List<String> _chosen = const [];
  var _saving = false;

  /// 断られた名前（キーと、そのときの名前）。名前が変わるまで、名前の欄に出す。
  ({String key, String name})? _failure;
  String? _serverError;

  /// 新しいパックの id。保存を何度やり直しても同じ。
  final _newPackId = randomId();

  WordPack? get _pack => widget.pack;

  @override
  void initState() {
    super.initState();
    _guard = ref.read(editorGuardProvider);
    final fields = packFieldsOf(_pack);
    _name.text = fields.name;
    _description.text = fields.description ?? '';
    _category.text = fields.category ?? '';
    _tags = fields.tags ?? const [];
    _initialFields = _fields;
    final document = ref.read(workspaceProvider).value;
    if (_pack != null && document != null) {
      _storedOrder = [for (final l in _lists(document)) l.id];
      _initialOrder = _storedOrder;
    }
  }

  @override
  void dispose() {
    if (_active) {
      _guard.dirty = false;
    }
    _name.dispose();
    _description.dispose();
    _category.dispose();
    _tagDraft.dispose();
    _query.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  PackInput get _fields => PackInput(
    name: _name.text,
    description: _description.text,
    category: _category.text,
    tags: _tags,
  );

  /// 作るなら選べるリスト、編集ならパックのリスト（保存された順）。
  List<WordList> _lists(WorkspaceDocument document) {
    final pack = _pack;
    if (pack == null) {
      return _ownLists(document);
    }
    return [
      for (final l in document.lists)
        if (l.packId == pack.id) l,
    ];
  }

  List<String> _order(List<WordList> lists) => _pack != null
      ? reconcileOrder(_storedOrder, lists)
      : [
          for (final l in lists)
            if (_chosen.contains(l.id)) l.id,
        ];

  bool _dirty(List<WordList> lists) =>
      !_sameInput(_fields, _initialFields) ||
      !_sameStrings(
        _order(lists),
        _pack != null ? reconcileOrder(_initialOrder, lists) : const [],
      );

  String? _nameError(AppLocalizations l) {
    final failure = _failure;
    if (failure == null || failure.name != _name.text) {
      return null;
    }
    return errorText(l, TypleError(failure.key));
  }

  /// 表に出ている順番の [target] の位置へ、リストを動かす。
  void _move(List<String> order, String id, int target) {
    final from = order.indexOf(id);
    if (_saving || from < 0 || target < 0 || target >= order.length) {
      return;
    }
    if (target == from) {
      return;
    }
    final next = [...order]..removeAt(from);
    next.insert(target, id);
    setState(() => _storedOrder = next);
  }

  /// 一覧へ戻る。作成の下書きは捨てる（この枝は離れても残るので、次に開くときは新しい下書きにする）。
  void _leave([String? path]) {
    final pack = _pack;
    _guard.dirty = false;
    context.go(path ?? (pack == null ? '/edit' : _packsPath(pack.id)));
    if (pack == null) {
      ref.read(packCreateGenerationProvider.notifier).next();
    }
  }

  Future<void> _cancel(bool dirty) async {
    if (!dirty || await confirmDiscard(context)) {
      if (mounted) {
        _leave();
      }
    }
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final l = AppLocalizations.of(context);
    final document = ref.read(workspaceProvider).value;
    if (document == null) {
      return;
    }
    final fields = _fields;
    final order = _order(_lists(document));
    final pack = _pack;
    final id = _newPackId;
    // 保存のあいだにサイドバーで「破棄して移動」されても、保存は取り消せずにパックができる。Swift 版と同じく、
    // できたことを知らせてそのパックを開く。そのためトーストと移る先は await の前に持っておく。
    final toast = ref.read(toastProvider.notifier);
    final router = GoRouter.of(context);
    setState(() {
      _serverError = null;
      _failure = null;
      _saving = true;
    });
    try {
      final notifier = ref.read(workspaceProvider.notifier);
      if (pack != null) {
        await notifier.updateLibrary(
          (library) => reorderPackLists(
            updatePack(library, fields, packId: pack.id),
            order,
            packId: pack.id,
          ),
        );
      } else {
        await notifier.updateLibrary(
          (library) =>
              createPackFromLists(library, fields, listIds: order, packId: id),
        );
      }
    } on TypleError catch (e) {
      if (mounted) {
        setState(() {
          if (e.key == 'packNameRequired' || e.key == 'packNameDuplicate') {
            _failure = (key: e.key, name: fields.name);
            _nameFocus.requestFocus();
          } else {
            _serverError = errorText(l, e);
          }
          _saving = false;
        });
      }
      return;
    } catch (_) {
      // TypleError でない失敗でも「保存中…」のまま止めない（Swift の errorText(error) と同じ）。
      if (mounted) {
        setState(() {
          _serverError = errorText(l, const TypleError('saveFailed'));
          _saving = false;
        });
      }
      return;
    }
    final name = jsTrim(fields.name);
    toast.show(
      pack != null
          ? l.wordListsPackEditorUpdated(name)
          : l.wordListsPackEditorCreated(name),
    );
    final path = _packsPath(pack?.id ?? id);
    if (!mounted) {
      router.go(path);
      return;
    }
    setState(() => _saving = false);
    _leave(path);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final document = ref.watch(workspaceProvider).value;
    final lists = document == null ? const <WordList>[] : _lists(document);
    final order = _order(lists);
    final dirty = _dirty(lists);
    // 隠れている枝（離れたあとの作成の画面）は、ほかの画面の確認を動かさない。
    _active = TickerMode.valuesOf(context).enabled;
    if (_active) {
      _guard.dirty = dirty;
    }
    final pack = _pack;

    // パックの編集（`/packs/edit/<id>`）は道筋の BackToPacks が戻るを受ける（確かめが二度出ないよう、ここでは
    // 受けない）。作成（`/packs/create`）はサイドバーの行き先なので、変更がなければほかの行き先と同じくシステムに
    // 渡し、変更があれば確かめて、破棄すれば「キャンセル」と同じく一覧へ（Swift の leave()）。
    return PopScope(
      canPop: pack != null || !dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop &&
            pack == null &&
            await confirmDiscard(context) &&
            context.mounted) {
          _leave();
        }
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter, meta: true): _save,
          const SingleActivator(LogicalKeyboardKey.enter, control: true): _save,
        },
        child: _Frame(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                key: const Key('back'),
                onTap: () => _cancel(dirty),
                borderRadius: BorderRadius.circular(TypleRadius.sm),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.chevron_left,
                        size: 16,
                        color: c.mutedForeground,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        l.wordListsPageTitle,
                        style: TextStyle(
                          fontSize: 14,
                          color: c.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            PageHeader(
              title: pack == null
                  ? l.wordListsPackEditorCreateTitle
                  : l.wordListsPackEditorEditTitle,
              description: pack == null
                  ? l.wordListsPackEditorCreateDescription
                  : l.wordListsPackEditorEditDescription,
            ),
            _Card(child: _fieldsCard(l, c, document)),
            if (pack == null)
              _Card(child: _choices(l, c, lists, document))
            else
              _Card(child: _listOrder(l, c, order, lists)),
            _footer(l, c, dirty),
          ],
        ),
      ),
    );
  }

  // MARK: 項目

  Widget _fieldsCard(
    AppLocalizations l,
    TypleColors c,
    WorkspaceDocument? document,
  ) {
    final nameError = _nameError(l);
    final suggestions = packLabels(document?.packs ?? const []);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FieldLabel(l.wordListsPackEditorName, required: true),
        const SizedBox(height: 8),
        TextField(
          key: const Key('pack-name'),
          controller: _name,
          focusNode: _nameFocus,
          enabled: !_saving,
          inputFormatters: [LengthLimitingTextInputFormatter(maxPackName)],
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 14),
          decoration: _decoration(c, invalid: nameError != null),
        ),
        if (nameError != null) ...[
          const SizedBox(height: 8),
          _FieldError(nameError, key: const Key('pack-name-error')),
        ],
        const SizedBox(height: 8),
        _Help(l.wordListsPackEditorNameHelp),
        const SizedBox(height: 16),
        _FieldLabel(l.wordListsPackEditorDescriptionLabel),
        const SizedBox(height: 8),
        TextField(
          key: const Key('pack-description'),
          controller: _description,
          enabled: !_saving,
          minLines: 3,
          maxLines: 8,
          inputFormatters: [
            LengthLimitingTextInputFormatter(maxPackDescription),
          ],
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 14),
          decoration: _decoration(
            c,
            invalid: false,
            hint: l.wordListsPackEditorDescriptionPlaceholder,
          ),
        ),
        const SizedBox(height: 16),
        ..._labelFields(l, c, suggestions),
      ],
    );
  }

  /// カテゴリ（入力するか、使っているものから選ぶ）とタグ（同じように足し、チップで見せる）。読点やカンマで
  /// タグが分かれるので、「Go, CLI」は 2 つになる（Swift 版の `LabelFields`）。
  List<Widget> _labelFields(
    AppLocalizations l,
    TypleColors c,
    Labels suggestions,
  ) {
    final full = _tags.length >= maxTags;
    final offered = [
      for (final item in suggestions.tags)
        if (!_tags.any((t) => nameKey(t) == nameKey(item.name))) item,
    ];
    return [
      _FieldLabel(l.wordListsEditorCategory),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: TextField(
              key: const Key('pack-category'),
              controller: _category,
              enabled: !_saving,
              inputFormatters: [LengthLimitingTextInputFormatter(maxCategory)],
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 14),
              decoration: _decoration(
                c,
                invalid: false,
                hint: l.wordListsEditorCategoryPlaceholder,
              ),
            ),
          ),
          if (_category.text.isNotEmpty) ...[
            const SizedBox(width: 8),
            Tooltip(
              message: l.wordListsEditorClearCategory,
              child: TypleButton(
                key: const Key('pack-category-clear'),
                variant: TypleButtonVariant.ghost,
                size: TypleButtonSize.iconLg,
                onPressed: () => setState(_category.clear),
                child: const Icon(Icons.close, size: 16),
              ),
            ),
          ],
          if (suggestions.categories.isNotEmpty) ...[
            const SizedBox(width: 8),
            _SuggestionMenu(
              key: const Key('pack-category-menu'),
              tooltip: l.wordListsEditorChooseCategory,
              names: [for (final item in suggestions.categories) item.name],
              onSelected: (name) => setState(() => _category.text = name),
            ),
          ],
        ],
      ),
      const SizedBox(height: 8),
      _Help(l.wordListsEditorCategoryHelp),
      const SizedBox(height: 16),
      _FieldLabel(l.wordListsEditorTags),
      const SizedBox(height: 8),
      if (_tags.isNotEmpty) ...[
        Semantics(
          container: true,
          label: l.wordListsEditorTagList,
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [for (final tag in _tags) _tagChip(l, c, tag)],
          ),
        ),
        const SizedBox(height: 8),
      ],
      Row(
        children: [
          Expanded(
            child: TextField(
              key: const Key('pack-tag'),
              controller: _tagDraft,
              enabled: !_saving && !full,
              inputFormatters: [LengthLimitingTextInputFormatter(maxTag * 4)],
              onChanged: (_) => setState(() {}),
              onSubmitted: _addTags,
              style: const TextStyle(fontSize: 14),
              decoration: _decoration(
                c,
                invalid: false,
                hint: full
                    ? l.wordListsEditorTagsFull(maxTags)
                    : l.wordListsEditorTagPlaceholder,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: l.wordListsEditorAddTag,
            child: TypleButton(
              key: const Key('pack-tag-add'),
              variant: TypleButtonVariant.outline,
              size: TypleButtonSize.iconLg,
              onPressed: jsTrim(_tagDraft.text).isEmpty || full
                  ? null
                  : () => _addTags(_tagDraft.text),
              child: const Icon(Icons.add, size: 16),
            ),
          ),
          if (offered.isNotEmpty) ...[
            const SizedBox(width: 8),
            _SuggestionMenu(
              key: const Key('pack-tag-menu'),
              tooltip: l.wordListsEditorAddTag,
              names: [for (final item in offered) item.name],
              enabled: !full,
              onSelected: _addTags,
            ),
          ],
        ],
      ),
      const SizedBox(height: 8),
      _Help(l.wordListsEditorTagsHelp(maxTags)),
    ];
  }

  Widget _tagChip(AppLocalizations l, TypleColors c, String tag) => Container(
    height: 28,
    padding: const EdgeInsets.only(left: 10, right: 4),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: c.border),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            '#$tag',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13),
          ),
        ),
        Tooltip(
          message: l.wordListsEditorRemoveTag(tag),
          child: InkWell(
            key: Key('tag-remove-$tag'),
            onTap: _saving
                ? null
                : () => setState(
                    () => _tags = [
                      for (final t in _tags)
                        if (t != tag) t,
                    ],
                  ),
            customBorder: const CircleBorder(),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(Icons.close, size: 12, color: c.mutedForeground),
            ),
          ),
        ),
      ],
    ),
  );

  /// [text] の部分（読点・カンマで分け、前後の空白を落とす）を、大文字小文字を見ずに重ねずに、maxTags まで足す。
  void _addTags(String text) {
    final parts = [
      for (final part in text.split(RegExp('[,、，]')))
        jsTrim(part).characters.take(maxTag).toString(),
    ];
    final tags = normalizeLabels(tags: [..._tags, ...parts]).tags ?? const [];
    setState(() {
      _tags = tags.take(maxTags).toList();
      _tagDraft.clear();
    });
  }

  // MARK: リスト

  /// まとめるリストをチェックで選ぶ（Swift 版の `PackListChoices`）。リストのパックがほかのリストも持つなら、
  /// そのパック名を出す：選ぶとそのパックから出るので。
  Widget _choices(
    AppLocalizations l,
    TypleColors c,
    List<WordList> lists,
    WorkspaceDocument? document,
  ) {
    final shown = packListChoices(
      lists,
      document?.packs ?? const [],
      query: _query.text,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            Semantics(
              header: true,
              child: Text(
                l.wordListsPackEditorChoose,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              l.wordListsPackEditorChosen(_chosen.length),
              style: TextStyle(
                fontSize: 12,
                color: c.mutedForeground,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        _Help(l.wordListsPackEditorChooseHelp),
        const SizedBox(height: 12),
        TextField(
          key: const Key('choose-search'),
          controller: _query,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 14),
          decoration: _decoration(
            c,
            invalid: false,
            hint: l.wordListsPackEditorChooseFilter,
          ).copyWith(prefixIcon: const Icon(Icons.search, size: 18)),
        ),
        const SizedBox(height: 12),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              l.wordListsPackEditorNoMatch,
              style: TextStyle(fontSize: 14, color: c.mutedForeground),
            ),
          )
        else
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 448),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final choice in shown)
                    _choiceRow(l, c, choice.list, choice.inPack),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _choiceRow(
    AppLocalizations l,
    TypleColors c,
    WordList list,
    String? inPack,
  ) {
    final checked = _chosen.contains(list.id);
    final levels = list.levels ?? const [];
    final about = [
      if (inPack != null) l.wordListsPackEditorInPack(inPack),
      if (levels.isNotEmpty) l.wordListsPackEditorLevels(levels.join('・')),
      l.wordListsPackEditorWordCount(list.words.length),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Semantics(
        selected: checked,
        child: Material(
          color: checked ? c.muted : Colors.transparent,
          borderRadius: BorderRadius.circular(TypleRadius.lg),
          child: InkWell(
            key: Key('choose-${list.id}'),
            borderRadius: BorderRadius.circular(TypleRadius.lg),
            onTap: _saving
                ? null
                : () => setState(
                    () => _chosen = checked
                        ? [
                            for (final id in _chosen)
                              if (id != list.id) id,
                          ]
                        : [..._chosen, list.id],
                  ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Icon(
                      checked ? Icons.check_box : Icons.check_box_outline_blank,
                      size: 20,
                      color: checked ? c.primary : c.mutedForeground,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            list.name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            about,
                            style: TextStyle(
                              fontSize: 12,
                              color: c.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// パックのリストの順番。つまみのドラッグか、行のメニューで変える（Swift 版の `PackListOrder`）。
  Widget _listOrder(
    AppLocalizations l,
    TypleColors c,
    List<String> order,
    List<WordList> lists,
  ) {
    final byId = <String, WordList>{};
    for (final list in lists) {
      byId.putIfAbsent(list.id, () => list);
    }
    final fixed = _saving || order.length < 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l.wordListsPackEditorLists,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 4),
        _Help(l.wordListsPackEditorListsHelp),
        const SizedBox(height: 12),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: (from, to) {
            if (!fixed) {
              _move(order, order[from], to);
            }
          },
          children: [
            for (final (index, id) in order.indexed)
              if (byId[id] case final list?)
                Padding(
                  key: Key('order-$id'),
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _orderRow(l, c, list, index, order, fixed),
                ),
          ],
        ),
      ],
    );
  }

  Widget _orderRow(
    AppLocalizations l,
    TypleColors c,
    WordList list,
    int index,
    List<String> order,
    bool fixed,
  ) {
    final levels = list.levels ?? const [];
    final about = [
      levels.isEmpty
          ? l.wordListsPackEditorNoLevels
          : l.wordListsPackEditorLevels(levels.join('・')),
      l.wordListsPackEditorWordCount(list.words.length),
    ].join(' · ');
    final last = order.length - 1;
    final handle = Semantics(
      label: l.wordListsPackEditorDrag(list.name),
      child: Tooltip(
        message: l.wordListsPackEditorDragTitle,
        child: SizedBox(
          key: Key('order-drag-${list.id}'),
          width: 32,
          height: 40,
          child: Icon(Icons.drag_handle, size: 18, color: c.mutedForeground),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(TypleRadius.lg),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          if (fixed)
            handle
          else
            ReorderableDragStartListener(index: index, child: handle),
          const SizedBox(width: 4),
          SizedBox(
            width: 20,
            child: Text(
              '${index + 1}',
              style: TextStyle(
                fontSize: 13,
                color: c.mutedForeground,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  list.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  about,
                  style: TextStyle(fontSize: 12, color: c.mutedForeground),
                ),
              ],
            ),
          ),
          PopupMenuButton<int>(
            key: Key('order-menu-${list.id}'),
            enabled: !fixed,
            tooltip: l.wordListsPackEditorListActions(list.name),
            icon: Icon(Icons.more_horiz, size: 18, color: c.mutedForeground),
            onSelected: (target) => _move(order, list.id, target),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: index - 1,
                enabled: index > 0,
                child: Text(l.wordListsEditorMoveUp),
              ),
              PopupMenuItem(
                value: index + 1,
                enabled: index < last,
                child: Text(l.wordListsEditorMoveDown),
              ),
              PopupMenuItem(
                value: 0,
                enabled: index > 0,
                child: Text(l.wordListsEditorMoveFirst),
              ),
              PopupMenuItem(
                value: last,
                enabled: index < last,
                child: Text(l.wordListsEditorMoveLast),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // MARK: 保存の帯

  /// 変更があるか、保存できなかった理由と、キャンセルと保存。
  Widget _footer(AppLocalizations l, TypleColors c, bool dirty) {
    final error = _serverError;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(TypleRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          if (error != null)
            _FieldError(error, key: const Key('pack-editor-error'))
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dirty) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.orange,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    dirty
                        ? l.wordListsEditorUnsaved
                        : l.wordListsEditorNoChanges,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: dirty ? FontWeight.w500 : FontWeight.w400,
                      color: dirty ? c.foreground : c.mutedForeground,
                    ),
                  ),
                ),
              ],
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TypleButton(
                key: const Key('cancel'),
                variant: TypleButtonVariant.ghost,
                size: TypleButtonSize.lg,
                onPressed: () => _cancel(dirty),
                child: Text(l.commonFormCancel),
              ),
              const SizedBox(width: 8),
              TypleButton(
                key: const Key('save'),
                size: TypleButtonSize.lg,
                onPressed: _saving ? null : _save,
                child: Text(
                  _saving ? l.commonFormSaving : l.wordListsEditorSave,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration(
    TypleColors c, {
    required bool invalid,
    String? hint,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(TypleRadius.md),
      borderSide: BorderSide(color: invalid ? c.destructive : c.input),
    );
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: c.card,
      hintText: hint,
      hintStyle: TextStyle(color: c.mutedForeground),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: border,
      enabledBorder: border,
      disabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: invalid ? c.destructive : c.ring),
      ),
    );
  }
}

// MARK: 部品

/// 使っているカテゴリかタグから選ぶメニュー。
class _SuggestionMenu extends StatelessWidget {
  const _SuggestionMenu({
    super.key,
    required this.tooltip,
    required this.names,
    required this.onSelected,
    this.enabled = true,
  });

  final String tooltip;
  final List<String> names;
  final ValueChanged<String> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return PopupMenuButton<String>(
      tooltip: tooltip,
      enabled: enabled,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final name in names) PopupMenuItem(value: name, child: Text(name)),
      ],
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(TypleRadius.md),
          border: Border.all(color: c.input),
        ),
        child: Icon(Icons.unfold_more, size: 16, color: c.mutedForeground),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(TypleRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: child,
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {this.required = false});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Text.rich(
      TextSpan(
        text: text,
        children: [
          if (required)
            TextSpan(
              text: ' *',
              style: TextStyle(color: c.destructive),
            ),
        ],
      ),
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    );
  }
}

class _Help extends StatelessWidget {
  const _Help(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 12,
      color: TypleColors.of(context).mutedForeground,
    ),
  );
}

class _FieldError extends StatelessWidget {
  const _FieldError(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(Icons.error_outline, size: 14, color: c.destructive),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: TextStyle(fontSize: 12, color: c.destructive),
          ),
        ),
      ],
    );
  }
}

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

/// 画面の枠：リストの編集と同じ幅と余白。
class _Frame extends StatelessWidget {
  const _Frame({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return ColoredBox(
      key: const Key('page-pack-editor'),
      color: c.page,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 24, 32, 48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, child) in children.indexed) ...[
                  if (i > 0) const SizedBox(height: 20),
                  child,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
