import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/badge.dart';
import '../design/widgets/callout.dart';
import '../design/widgets/page_layout.dart';
import '../design/widgets/status_message.dart';
import '../design/widgets/toast.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../l10n/error_text.g.dart';
import '../l10n/format.dart';
import '../platform/file_open.dart';
import '../state/providers.dart';
import 'editor_guard.dart';
import 'list_draft.dart';
import 'word_row.dart';

/// 認識する言語の名前。表示言語によらず、それぞれの言語で書く（Web 版と同じ）。
const _languageNames = {
  WritingLanguage.en: 'English',
  WritingLanguage.ja: '日本語',
  WritingLanguage.zhHans: '中文（简体）',
  WritingLanguage.zhHant: '中文（繁體）',
  WritingLanguage.ko: '한국어',
  WritingLanguage.fr: 'Français',
  WritingLanguage.de: 'Deutsch',
  WritingLanguage.es: 'Español',
  WritingLanguage.ru: 'Русский',
  WritingLanguage.cs: 'Čeština',
};

/// 単語リストを作る・編集する画面（Swift 版の `ListEditorView`）。[listId] が null なら新しいリスト。
/// 新しいリストは [packId]（パックの「リストを追加」、`/create?pack=<id>`）が自作のパックならそこに入り、
/// そうでなければリスト名の新しいパックを作る。編集するリストは、ほかの自作のパックか新しいパックへ動かせる。
/// フォローしている公式パックのリストは編集せず、案内を出す。
/// 保存していない変更があるあいだは [EditorGuard] に知らせ、戻る操作とサイドバーでの移動では確認する。
class ListEditorPage extends ConsumerStatefulWidget {
  const ListEditorPage({super.key, this.listId, this.packId});

  final String? listId;

  /// 新しいリストを入れるパック（`/create?pack=<id>`）。
  final String? packId;

  @override
  ConsumerState<ListEditorPage> createState() => _ListEditorPageState();
}

class _ListEditorPageState extends ConsumerState<ListEditorPage> {
  late final EditorGuard _guard;
  late final WordList? _original;
  late final WordPack? _originalPack;
  late final bool _notFound;
  late ListDraft _draft;
  late ListDraft _initial;
  final _name = TextEditingController();
  final _level = TextEditingController();
  final _nameFocus = FocusNode();

  /// 新しいリストの id。保存を何度やり直しても同じ。
  final _draftId = randomId();
  String? _nameError;

  /// 断られた名前かレベルの保存。名前・パック・レベルが変わるまで、その欄に出す。
  ({String key, String name, String? pack, String level})? _failure;
  final _rowErrors = <Object, String>{};
  String? _error;
  bool _saving = false;

  bool get _dirty => !_draft.sameContent(_initial);

  @override
  void initState() {
    super.initState();
    _guard = ref.read(editorGuardProvider);
    final document = ref.read(workspaceProvider).value;
    final lists = document?.lists ?? const <WordList>[];
    final packs = document?.packs ?? const <WordPack>[];
    final id = widget.listId;
    _original = id == null ? null : lists.where((l) => l.id == id).firstOrNull;
    _originalPack = _original == null
        ? null
        : packs.where((p) => p.id == _original.packId).firstOrNull;
    _notFound = id != null && _original == null;
    // なくなったパックやフォロー中のパックは選ばない：そのときリストは自分のパックを作る。
    final wanted = _original?.packId ?? widget.packId;
    final chosen = ownPacks(packs).any((p) => p.id == wanted) ? wanted : null;
    _draft = _original == null
        ? ListDraft.empty(packId: chosen)
        : ListDraft.fromList(_original, packId: chosen);
    _initial = _draft;
    _name.text = _draft.name;
    _level.text = _draft.level;
  }

  @override
  void dispose() {
    _guard.dirty = false;
    _name.dispose();
    _level.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  bool get _followed => _originalPack?.isFollowed ?? false;

  /// 今の名前・パックのままなら、断られた保存の理由のキー。
  String? get _failureShown {
    final failure = _failure;
    if (failure == null ||
        failure.name != _draft.name ||
        failure.pack != _draft.packId) {
      return null;
    }
    return failure.key;
  }

  bool get _duplicateName => _failureShown == 'listNameDuplicate';

  String? _levelError(AppLocalizations l) {
    final key = _failureShown;
    if ((key == 'levelsConflict' || key == 'tooManyLevels') &&
        _failure?.level == _draft.level) {
      return errorText(l, TypleError(key!));
    }
    return null;
  }

  void _update(ListDraft draft) => setState(() => _draft = draft);

  Future<void> _leave() async {
    if (!_dirty || await confirmDiscard(context)) {
      if (mounted) {
        context.go('/edit');
      }
    }
  }

  /// 単語ファイルを選んで読む（Swift 版の `readFile`）。入力済みの行があれば置き換えか足すかを聞く。
  Future<void> _import() async {
    final l = AppLocalizations.of(context);
    setState(() => _error = null);
    try {
      final picked = await ref.read(fileOpenerProvider).pickWordFile();
      if (picked == null || !mounted) {
        return;
      }
      final format = WordFileFormat.fromFileName(picked.name);
      if (format == null) {
        throw const TypleError('importFileType');
      }
      final words = parseWordData(picked.bytes, format);
      if (_draft.name.trim().isEmpty) {
        final dot = picked.name.lastIndexOf('.');
        final base = dot > 0 ? picked.name.substring(0, dot) : picked.name;
        _name.text = base;
        _draft = _draft.copyWith(name: base);
      }
      var replacing = true;
      if (_draft.rows.any((r) => ListDraft.filled(r.word))) {
        final choice = await _askImport(words.length);
        // 確認のあいだに画面が閉じたら、何もしない。
        if (!mounted) {
          return;
        }
        if (choice == null) {
          setState(() {});
          return;
        }
        replacing = choice;
      }
      _update(_draft.importWords(words, replacing: replacing));
    } on TypleError catch (e) {
      if (mounted) {
        setState(() => _error = errorText(l, e));
      }
    } on Exception catch (_) {
      // 選ぶ画面や読み込みの失敗（PlatformException・FileSystemException など）。
      // Swift 版の errorText と同じく、TypleError でなければ一般の失敗の文言にする。
      if (mounted) {
        setState(
          () =>
              _error = errorText(l, const TypleError('workspaceRequestFailed')),
        );
      }
    }
  }

  /// 置き換えるなら true、足すなら false、取り消しなら null。
  Future<bool?> _askImport(int count) {
    final l = AppLocalizations.of(context);
    final filled = _draft.filledCount;
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.wordListsImportExisting),
        content: Text(l.wordListsImportAppendHint(filled, count)),
        actions: [
          TypleButton(
            key: const Key('import-cancel'),
            variant: TypleButtonVariant.outline,
            onPressed: () => Navigator.pop(context),
            child: Text(l.commonFormCancel),
          ),
          TypleButton(
            key: const Key('import-append'),
            variant: TypleButtonVariant.outline,
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.wordListsImportAdd(count)),
          ),
          TypleButton(
            key: const Key('import-replace'),
            variant: TypleButtonVariant.destructive,
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.wordListsImportReplaceWith(count)),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (_saving || _followed || _notFound) {
      return;
    }
    setState(() {
      _error = null;
      _failure = null;
      _nameError = null;
      _rowErrors.clear();
    });
    // 空の行も含めて全部を調べる（Web 版と同じ）。表示する単語のない行は、埋めるか消す。
    final problems = draftProblems<Object>(
      name: _draft.name,
      words: _draft.rows,
    );
    if (problems.isNotEmpty) {
      setState(() {
        for (final p in problems) {
          switch (p.kind) {
            case DraftProblemKind.name:
              _nameError = errorText(l, const TypleError('listNameRequired'));
            case DraftProblemKind.display:
              _rowErrors[p.key!] = l.wordListsEditorDisplayRequired;
            case DraftProblemKind.input:
              _rowErrors[p.key!] = l.wordListsEditorInputBlank;
          }
        }
        _error = l.wordListsEditorErrorCount(
          _rowErrors.length + (_nameError == null ? 0 : 1),
        );
      });
      return;
    }
    final notifier = ref.read(workspaceProvider.notifier);
    final lists = ref.read(workspaceProvider).value?.lists ?? const [];
    final original =
        lists.where((x) => x.id == widget.listId).firstOrNull ?? _original;
    final list = _draft.toList(
      id: original?.id ?? _draftId,
      createdAt: original?.createdAt ?? isoString(DateTime.now()),
      original: original,
    );
    final editing = original != null;
    final draft = _draft;
    String? target;
    setState(() => _saving = true);
    try {
      await notifier.updateLibrary((library) {
        final next = saveListInPack(
          library,
          list,
          packId: draft.packId,
          editing: editing,
        );
        target = next.lists.where((x) => x.id == list.id).firstOrNull?.packId;
        return next;
      });
    } on TypleError catch (e) {
      if (mounted) {
        setState(() {
          if (_fieldErrors.contains(e.key)) {
            _failure = (
              key: e.key,
              name: draft.name,
              pack: draft.packId,
              level: draft.level,
            );
            if (e.key == 'listNameDuplicate') {
              _nameFocus.requestFocus();
            }
          } else {
            _error = errorText(l, e);
          }
          _saving = false;
        });
      }
      return;
    }
    if (!mounted) {
      return;
    }
    _initial = _draft;
    _guard.dirty = false;
    setState(() => _saving = false);
    final name = jsTrim(draft.name);
    ref
        .read(toastProvider.notifier)
        .show(
          editing ? l.wordListsPageUpdated(name) : l.wordListsPageCreated(name),
        );
    // リストのパック（新しいものかもしれない）を開いて、戻る行が見えるようにする。
    final query = {
      if (target != null) 'pack': target!,
      if (editing) 'list': list.id,
    };
    context.go(
      Uri(
        path: '/edit',
        queryParameters: query.isEmpty ? null : query,
      ).toString(),
    );
  }

  /// 画面の上ではなく、その欄に出す保存の失敗。
  static const _fieldErrors = {
    'listNameDuplicate',
    'levelsConflict',
    'tooManyLevels',
  };

  String _description(AppLocalizations l) {
    final original = _original;
    if (original == null) {
      return l.wordListsEditorDescription;
    }
    final last = listOverviews([original]).first.lastPracticed;
    final practice = last == null
        ? l.wordListsRowNotPracticed
        : l.wordListsRowPracticed(
            original.records.length,
            formatDay(
              l,
              DateTime.fromMillisecondsSinceEpoch(last.toInt(), isUtc: true),
            ),
          );
    return l.wordListsPageEditDescription(original.words.length, practice);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final dirty = _dirty;
    _guard.dirty = dirty;
    final original = _original;
    final originalPack = _originalPack;

    if (_notFound) {
      return _Frame(
        children: [
          _ScreenNotice(
            text: l.wordListsPageNotFound,
            link: l.wordListsPageTitle,
            onLink: () => context.go('/edit'),
          ),
        ],
      );
    }
    if (originalPack != null && originalPack.isFollowed) {
      // フォローしているパックのリストは編集しない：編集の代わりに案内と、パックへ戻るリンクを出す。
      return _Frame(
        children: [
          _ScreenNotice(
            text: errorText(l, const TypleError('packFollowed')),
            link: l.wordListsPageTitle,
            onLink: () => context.go(
              Uri(
                path: '/edit',
                queryParameters: {'pack': originalPack.id},
              ).toString(),
            ),
          ),
        ],
      );
    }

    return PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop && await confirmDiscard(context) && context.mounted) {
          context.go('/edit');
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
                onTap: _leave,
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
                        l.wordListsEditorBack,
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
              title: original == null
                  ? l.wordListsPageCreateTitle
                  : l.wordListsPageEditTitle,
              description: _description(l),
            ),
            if (_error != null)
              Callout(
                key: const Key('editor-error'),
                tone: CalloutTone.destructive,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: StatusMessage.error(_error!),
                ),
              ),
            _card(c, _basicsCard(l, c), key: const Key('list-basics')),
            _card(c, _wordsCard(l, c), padding: EdgeInsets.zero),
            if (original != null &&
                original.records.isNotEmpty &&
                original.words.length != _draft.rows.length &&
                currentRecordCount(original) > 0)
              Callout(
                tone: CalloutTone.warning,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    l.wordListsEditorRecount(
                      original.words.length,
                      _draft.rows.length,
                      currentRecordCount(original),
                    ),
                    style: TextStyle(fontSize: 13, color: c.amber),
                  ),
                ),
              ),
            _footer(l, c, dirty),
          ],
        ),
      ),
    );
  }

  Widget _card(
    TypleColors c,
    Widget child, {
    Key? key,
    EdgeInsets padding = const EdgeInsets.all(24),
  }) => Container(
    key: key,
    padding: padding,
    decoration: BoxDecoration(
      color: c.card,
      borderRadius: BorderRadius.circular(TypleRadius.xl),
      border: Border.all(color: c.border),
    ),
    child: child,
  );

  Widget _label(TypleColors c, String text, {required bool required}) =>
      Text.rich(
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

  Widget _help(TypleColors c, String text) =>
      Text(text, style: TextStyle(fontSize: 12, color: c.mutedForeground));

  Widget _fieldError(TypleColors c, String text) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 1),
        child: Icon(Icons.error_outline, size: 14, color: c.destructive),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: Text(text, style: TextStyle(fontSize: 12, color: c.destructive)),
      ),
    ],
  );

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
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: invalid ? c.destructive : c.ring),
      ),
    );
  }

  /// リストの基本（Swift 版の WordListBasics）：入れるパック、名前、レベル、手書きの印。
  Widget _basicsCard(AppLocalizations l, TypleColors c) {
    final document = ref.watch(workspaceProvider).value;
    final own = ownPacks(document?.packs ?? const []);
    final adding = _original == null
        ? own.where((p) => p.id == _draft.packId).firstOrNull
        : null;
    final duplicate = _duplicateName;
    final levelError = _levelError(l);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (adding != null) ...[
          Text(
            l.wordListsEditorAddingTo(adding.name),
            style: TextStyle(fontSize: 14, color: c.mutedForeground),
          ),
          const SizedBox(height: 16),
        ],
        if (_original != null) ..._packField(l, c, own, document?.library),
        _label(c, l.wordListsEditorName, required: true),
        const SizedBox(height: 8),
        TextField(
          key: const Key('name-field'),
          controller: _name,
          focusNode: _nameFocus,
          textInputAction: TextInputAction.next,
          onChanged: (v) => _update(_draft.copyWith(name: v)),
          style: const TextStyle(fontSize: 14),
          decoration: _decoration(c, invalid: _nameError != null || duplicate),
        ),
        if (_nameError != null) ...[
          const SizedBox(height: 8),
          _fieldError(c, _nameError!),
        ] else if (duplicate) ...[
          const SizedBox(height: 8),
          _fieldError(c, errorText(l, const TypleError('listNameDuplicate'))),
        ],
        const SizedBox(height: 8),
        _help(c, l.wordListsEditorNameHelp),
        const SizedBox(height: 16),
        _label(c, l.wordListsEditorLevels, required: false),
        const SizedBox(height: 8),
        TextField(
          key: const Key('level-field'),
          controller: _level,
          inputFormatters: [LengthLimitingTextInputFormatter(maxLevel)],
          onChanged: (v) => _update(_draft.copyWith(level: v)),
          style: const TextStyle(fontSize: 14),
          decoration: _decoration(
            c,
            invalid: levelError != null,
            hint: l.wordListsEditorLevelPlaceholder,
          ),
        ),
        if (levelError != null) ...[
          const SizedBox(height: 8),
          _fieldError(c, levelError),
        ],
        const SizedBox(height: 8),
        _help(c, l.wordListsEditorLevelsHelp),
        const SizedBox(height: 16),
        _writingSection(l, c),
      ],
    );
  }

  /// 編集するリストのパック：自作のパックか、リスト名の新しいパック。
  List<Widget> _packField(
    AppLocalizations l,
    TypleColors c,
    List<WordPack> own,
    Library? library,
  ) {
    final chosen = own.where((p) => p.id == _draft.packId).firstOrNull;
    final lonePack = library == null
        ? null
        : loneListPack(library, _original?.packId);
    final leaving = lonePack != null && _draft.packId != _original?.packId;
    return [
      _label(c, l.wordListsEditorPack, required: false),
      const SizedBox(height: 8),
      PopupMenuButton<String>(
        key: const Key('pack-field'),
        tooltip: l.wordListsEditorPack,
        initialValue: _draft.packId ?? _newPack,
        onSelected: (v) =>
            _update(_draft.copyWith(packId: v == _newPack ? null : v)),
        itemBuilder: (context) => [
          for (final pack in own)
            PopupMenuItem(value: pack.id, child: Text(pack.name)),
          PopupMenuItem(value: _newPack, child: Text(l.wordListsEditorNewPack)),
        ],
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(TypleRadius.md),
            border: Border.all(color: c.input),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  chosen?.name ?? l.wordListsEditorNewPack,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              Icon(Icons.unfold_more, size: 16, color: c.mutedForeground),
            ],
          ),
        ),
      ),
      if (leaving) ...[
        const SizedBox(height: 8),
        Container(
          key: const Key('pack-will-be-deleted'),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: c.amberSoft,
            borderRadius: BorderRadius.circular(TypleRadius.lg),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(Icons.info_outline, size: 14, color: c.amber),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l.wordListsEditorPackWillBeDeleted(lonePack.name),
                  style: TextStyle(fontSize: 13, color: c.amber),
                ),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 8),
      _help(c, l.wordListsEditorPackHelp),
      const SizedBox(height: 16),
    ];
  }

  /// 手書きで練習するリストか、とその言語（Swift 版の WritingMarkCard を基本のカードに入れた形）。
  Widget _writingSection(AppLocalizations l, TypleColors c) {
    final mark = _draft.writing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l.wordListsEditorWritingToggle,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Switch(
              key: const Key('writing-toggle'),
              value: mark != null,
              onChanged: (on) => _update(
                _draft.copyWith(
                  // 入れたときの言語は、表示言語が日本語なら日本語、そうでなければ英語。
                  writing: on
                      ? WritingMark(
                          language:
                              Localizations.localeOf(context).languageCode ==
                                  'ja'
                              ? WritingLanguage.ja
                              : WritingLanguage.en,
                        )
                      : null,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        _help(c, l.wordListsEditorWritingToggleHelp),
        if (mark != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                l.wordListsEditorWritingLanguage,
                style: TextStyle(fontSize: 14, color: c.mutedForeground),
              ),
              const SizedBox(width: 12),
              PopupMenuButton<WritingLanguage>(
                key: const Key('writing-language'),
                initialValue: mark.language,
                onSelected: (v) =>
                    _update(_draft.copyWith(writing: WritingMark(language: v))),
                itemBuilder: (context) => [
                  for (final language in WritingLanguage.values)
                    PopupMenuItem(
                      value: language,
                      child: Text(_languageNames[language]!),
                    ),
                ],
                child: Container(
                  height: 40,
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
                        _languageNames[mark.language]!,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.expand_more,
                        size: 16,
                        color: c.mutedForeground,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _wordsCard(AppLocalizations l, TypleColors c) {
    final rows = _draft.rows;
    final limit = NumberFormat.decimalPattern(l.localeName).format(maxWords);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l.wordListsEditorWords,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 10),
                  CountBadge('${rows.length} / $limit'),
                ],
              ),
              TypleButton(
                key: const Key('import-words'),
                variant: TypleButtonVariant.outline,
                size: TypleButtonSize.sm,
                onPressed: _import,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.file_upload_outlined, size: 14),
                    const SizedBox(width: 6),
                    Text(l.wordListsImportOpen),
                  ],
                ),
              ),
            ],
          ),
        ),
        _TableHeader(),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: (from, to) => _update(_draft.moveRow(from, to)),
          children: [
            for (final (i, row) in rows.indexed)
              WordRow(
                key: ValueKey(row.key),
                index: i,
                count: rows.length,
                word: row.word,
                error: _rowErrors[row.key],
                onChanged: (word) => _update(_draft.setWord(i, word)),
                onMove: (from, to) => _update(_draft.moveRow(from, to)),
                onRemove: (index) => _update(_draft.removeRow(index)),
              ),
          ],
        ),
        Divider(height: 1, color: c.border),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton.icon(
                key: const Key('add-word'),
                onPressed: rows.length >= maxWords
                    ? null
                    : () => _update(_draft.addRow()),
                icon: const Icon(Icons.add, size: 16),
                label: Text(l.wordListsEditorAddWord),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  foregroundColor: c.mutedForeground,
                  side: BorderSide(color: c.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(TypleRadius.lg),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Kbd('Tab'),
                  Text(l.wordListsEditorShortcutNext, style: _hint(c)),
                  Text('・', style: _hint(c)),
                  const Kbd('⌘/Ctrl+Enter'),
                  Text(l.wordListsEditorShortcutSave, style: _hint(c)),
                  Text('・', style: _hint(c)),
                  Icon(Icons.drag_handle, size: 12, color: c.mutedForeground),
                  Text(l.wordListsEditorShortcutDrag, style: _hint(c)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  TextStyle _hint(TypleColors c) =>
      TextStyle(fontSize: 12, color: c.mutedForeground);

  Widget _footer(AppLocalizations l, TypleColors c, bool dirty) {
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
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                dirty ? l.wordListsEditorUnsaved : l.wordListsEditorNoChanges,
                style: TextStyle(
                  fontSize: 14,
                  color: dirty ? c.foreground : c.mutedForeground,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                l.wordListsEditorWordTotal(_draft.filledCount),
                style: TextStyle(fontSize: 14, color: c.mutedForeground),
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
                onPressed: _leave,
                child: Text(l.commonFormCancel),
              ),
              const SizedBox(width: 8),
              TypleButton(
                key: const Key('save'),
                size: TypleButtonSize.lg,
                onPressed: _saving ? null : _save,
                child: Text(l.wordListsEditorSave),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// パックの欄で「新しいパック」を表す値（パックの id は空にならない）。
const _newPack = '';

/// 画面の代わりに出す一言と、戻るリンク（Swift 版の `ScreenNotice`）。
class _ScreenNotice extends StatelessWidget {
  const _ScreenNotice({
    required this.text,
    required this.link,
    required this.onLink,
  });

  final String text;
  final String link;
  final VoidCallback onLink;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Container(
      key: const Key('screen-notice'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(TypleRadius.lg),
        border: Border.all(color: c.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.error_outline, size: 14, color: c.foreground),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(text, style: const TextStyle(fontSize: 14)),
                InkWell(
                  key: const Key('screen-notice-link'),
                  onTap: onLink,
                  child: Text(
                    link,
                    style: const TextStyle(
                      fontSize: 14,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 画面の枠：[TyplePage] と同じ幅と余白で、上に戻るリンクを置ける。
class _Frame extends StatelessWidget {
  const _Frame({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return ColoredBox(
      key: const Key('page-list-editor'),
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

/// 単語の列の見出し：#、表示する単語、入力する文字、補足。
class _TableHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final style = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: c.mutedForeground,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 640) {
          return Divider(height: 1, color: c.border);
        }
        return Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            color: c.muted.withValues(alpha: 0.5),
            border: Border.symmetric(horizontal: BorderSide(color: c.border)),
          ),
          child: Row(
            children: [
              SizedBox(width: 72, child: Text('#', style: style)),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: l.wordListsEditorDisplay,
                    children: [
                      TextSpan(
                        text: '*',
                        style: TextStyle(color: c.destructive),
                      ),
                    ],
                  ),
                  style: style,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: l.wordListsEditorInput,
                    style: TextStyle(color: c.foreground),
                    children: [
                      TextSpan(
                        text: ' ${l.wordListsEditorInputHint}',
                        style: style,
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(l.wordListsEditorAnnotationOptional, style: style),
              ),
              const SizedBox(width: 92),
            ],
          ),
        );
      },
    );
  }
}
