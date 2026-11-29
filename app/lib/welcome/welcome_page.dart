import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/badge.dart';
import '../design/widgets/status_message.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../l10n/error_text.g.dart';
import '../practice/practice_controller.dart';
import '../state/providers.dart';
import 'widgets/key_toggle.dart';
import 'widgets/step_dots.dart';
import 'widgets/typed_heading.dart';
import 'widgets/typing_demo.dart';

enum _Step { interests, packs, start }

/// はじめての人のツアー（Swift 版の `WelcomeTourView`）：関心を選び、それぞれの入門パックを選び、練習を始める。
/// 左に問いとキーの形の選択肢、右に「あなたの最初の練習」。「追加する」まで何も保存しない。
/// 最初の保存の前なら選んだパックのリストが初めのリストと入れ替わり、保存の後（一般から開いたとき）なら足される。
class WelcomePage extends ConsumerStatefulWidget {
  const WelcomePage({super.key});

  @override
  ConsumerState<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends ConsumerState<WelcomePage> {
  /// 二つの段組みに分ける幅。これより狭いと右側が下に積まれる。
  static const _twoColumns = 700.0;

  final _focus = FocusNode(debugLabel: 'welcome');

  var _step = _Step.interests;
  List<String> _chosen = [];
  Set<String> _checked = {};

  /// チェックを付けたときのパック。関心から戻ってきたとき、残るパックのチェックを保つ。
  List<String> _checkedFor = [];
  var _saving = false;

  /// 「あとで」で閉じた印を保存しているあいだ。重ねて保存しない。
  var _leaving = false;
  String? _error;

  /// 足したパック（最後のステップ用）。
  List<OfficialPack> _added = [];

  /// 選んだパックが初めのリストと入れ替わるか。開いたときに決める（保存で revision が上がるので、あとで決め直さない）。
  bool? _replacing;

  List<OfficialPack> get _entries => welcomePacks(_chosen);

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _goTo(_Step step) {
    setState(() => _step = step);
    // 押したボタンが消えても、キーがこの画面に届くようにする。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focus.requestFocus();
      }
    });
  }

  // MARK: Actions

  Future<void> _later() async {
    if (_saving || _leaving) {
      return;
    }
    final l = AppLocalizations.of(context);
    setState(() {
      _leaving = true;
      _error = null;
    });
    try {
      await ref.read(settingsProvider.notifier).dismissWelcome();
    } on TypleError catch (e) {
      _fail(errorText(l, e));
      return;
    } catch (_) {
      // 閉じた印を残せなければ、ホームへ移ってもツアーに戻されるので、ここで失敗を出す。
      _fail(l.errorsLocalWriteFailed);
      return;
    }
    if (mounted) {
      context.go('/home');
    }
  }

  void _fail(String text) {
    if (mounted) {
      setState(() {
        _leaving = false;
        _error = text;
      });
    }
  }

  void _toPacks() {
    if (!hasChildInterest(_chosen)) {
      return;
    }
    final ids = [for (final e in _entries) e.catalogId];
    _checked = carryChecks(_checked, before: _checkedFor, after: ids);
    _checkedFor = ids;
    _goTo(_Step.packs);
  }

  void _toggle(String catalogId) {
    setState(() {
      if (!_checked.remove(catalogId)) {
        _checked.add(catalogId);
      }
    });
  }

  Future<void> _add() async {
    final choices = [
      for (final e in _entries)
        if (_checked.contains(e.catalogId)) e,
    ];
    if (choices.isEmpty || _saving) {
      return;
    }
    final l = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(workspaceProvider.notifier)
          .addOfficialPacks(
            choices,
            replacing: _replacing ?? false,
            // 初めてのツアーは選んだ関心も保存する（Web 版・Swift と同じ）。
            interests: _replacing == true ? _chosen : null,
          );
      await ref.read(settingsProvider.notifier).dismissWelcome();
      if (!mounted) {
        return;
      }
      _added = choices;
      _goTo(_Step.start);
    } on TypleError catch (e) {
      _error = errorText(l, e);
    } catch (_) {
      _error = l.errorsLocalWriteFailed;
    }
    if (mounted) {
      setState(() => _saving = false);
    }
  }

  void _start(WordList? list) {
    if (list != null) {
      ref.read(practiceRequestProvider.notifier).request(list.id);
    }
    context.go('/practice');
  }

  WordList? _firstList() {
    final id = _added.firstOrNull?.lists.firstOrNull?.id;
    if (id == null) {
      return null;
    }
    // フォローしたパックのリストの id は `<pack id>:<official list id>`。公式リストへの印（origin）で探す。
    final lists = ref.read(workspaceProvider).value?.lists ?? const [];
    return lists.where((l) => l.origin?.listId == id).lastOrNull;
  }

  void _primary() {
    switch (_step) {
      case _Step.interests:
        _toPacks();
      case _Step.packs:
        _add();
      case _Step.start:
        _start(_firstList());
    }
  }

  // MARK: Keys

  /// 1〜9 のキー（上の段とテンキー）と、その数。
  static final _digits = <LogicalKeyboardKey, int>{
    for (final (i, key) in const [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
      LogicalKeyboardKey.digit5,
      LogicalKeyboardKey.digit6,
      LogicalKeyboardKey.digit7,
      LogicalKeyboardKey.digit8,
      LogicalKeyboardKey.digit9,
    ].indexed)
      key: i + 1,
    for (final (i, key) in const [
      LogicalKeyboardKey.numpad1,
      LogicalKeyboardKey.numpad2,
      LogicalKeyboardKey.numpad3,
      LogicalKeyboardKey.numpad4,
      LogicalKeyboardKey.numpad5,
      LogicalKeyboardKey.numpad6,
      LogicalKeyboardKey.numpad7,
      LogicalKeyboardKey.numpad8,
      LogicalKeyboardKey.numpad9,
    ].indexed)
      key: i + 1,
  };

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed ||
        keyboard.isMetaPressed ||
        keyboard.isAltPressed) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      final canAct = switch (_step) {
        _Step.interests => hasChildInterest(_chosen),
        _Step.packs =>
          !_saving && _checked.any(_entries.map((e) => e.catalogId).contains),
        _Step.start => true,
      };
      if (!canAct) {
        return KeyEventResult.ignored;
      }
      _primary();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape && _step != _Step.start && !_saving) {
      _later();
      return KeyEventResult.handled;
    }
    if (_step == _Step.packs && !_saving) {
      if (key == LogicalKeyboardKey.arrowLeft) {
        _goTo(_Step.interests);
        return KeyEventResult.handled;
      }
      // 文字（日本語入力では全角になる）でなくキーで読む。テンキーも同じ。
      final digit = _digits[key];
      final entries = _entries;
      if (digit != null && digit <= entries.length) {
        _toggle(entries[digit - 1].catalogId);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  // MARK: Build

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    final l = AppLocalizations.of(context);
    ref.watch(workspaceProvider);
    if (_replacing == null) {
      final revision = ref.read(workspaceRevisionProvider);
      if (revision != null) {
        _replacing = revision == 0;
      }
    }
    return Scaffold(
      key: const Key('page-welcome'),
      backgroundColor: c.page,
      body: SafeArea(
        child: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= _twoColumns;
              final gutter = constraints.maxWidth >= 600 ? 32.0 : 20.0;
              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: gutter, vertical: 40),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1040),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _header(l),
                        const SizedBox(height: 32),
                        if (_error != null) ...[
                          StatusMessage.error(
                            _error!,
                            key: const Key('welcome-status'),
                          ),
                          const SizedBox(height: 32),
                        ],
                        if (_step == _Step.start)
                          _startStep(l)
                        else if (wide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: _left(l)),
                              const SizedBox(width: 40),
                              SizedBox(
                                width:
                                    (constraints.maxWidth - gutter * 2) * 0.42 <
                                        420
                                    ? (constraints.maxWidth - gutter * 2) * 0.42
                                    : 420,
                                child: _panel(l),
                              ),
                            ],
                          )
                        else ...[
                          _left(l),
                          const SizedBox(height: 24),
                          _panel(l),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _header(AppLocalizations l) {
    final c = TypleColors.of(context);
    return Semantics(
      container: true,
      label: l.tourStep(_step.index + 1, _Step.values.length),
      child: Row(
        children: [
          StepDots(current: _step.index + 1, total: _Step.values.length),
          const Spacer(),
          if (_step != _Step.start)
            TypleButton(
              key: const Key('welcome-later'),
              variant: TypleButtonVariant.ghost,
              size: TypleButtonSize.sm,
              onPressed: _saving || _leaving ? null : _later,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l.tourLater, style: TextStyle(color: c.foreground)),
                  const SizedBox(width: 6),
                  const Kbd('Esc'),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _left(AppLocalizations l) =>
      _step == _Step.interests ? _interestsStep(l) : _packsStep(l);

  // MARK: Step 1

  Widget _interestsStep(AppLocalizations l) {
    final c = TypleColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TypedHeading(text: l.tourInterestsHeading),
        const SizedBox(height: 8),
        Text(
          l.tourInterestsText,
          style: TextStyle(fontSize: 14, color: c.mutedForeground),
        ),
        for (final option in interestOptions) ...[
          const SizedBox(height: 20),
          Semantics(
            header: true,
            child: Text(
              _parentName(l, option.id),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: c.mutedForeground,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final child in option.children) _interestToggle(l, child.id),
            ],
          ),
        ],
        const SizedBox(height: 20),
        TypleButton(
          key: const Key('welcome-next'),
          size: TypleButtonSize.lg,
          onPressed: hasChildInterest(_chosen) ? _toPacks : null,
          child: _withReturn(l.tourNext),
        ),
      ],
    );
  }

  Widget _interestToggle(AppLocalizations l, String child) {
    final name = _interestName(l, child);
    final native = nativeLanguageNames[child];
    return KeyToggle(
      key: Key('interest-$child'),
      checked: _chosen.contains(child),
      label: native ?? name,
      sub: native != null && native != name ? name : null,
      mono: native == null,
      accessibleName: name,
      onChanged: () =>
          setState(() => _chosen = toggleWelcomeInterest(_chosen, child)),
    );
  }

  Widget _withReturn(String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(text),
      const SizedBox(width: 6),
      const ExcludeSemantics(child: Text('↵')),
    ],
  );

  String _parentName(AppLocalizations l, String id) => switch (id) {
    'language' => l.interestsParentLanguage,
    'programming' => l.interestsParentProgramming,
    _ => id,
  };

  String _interestName(AppLocalizations l, String id) =>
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

  // MARK: Step 2

  Widget _packsStep(AppLocalizations l) {
    final c = TypleColors.of(context);
    final entries = _entries;
    final count = entries.where((e) => _checked.contains(e.catalogId)).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TypedHeading(
          text: entries.length == 1
              ? l.tourPacksHeadingOne
              : l.tourPacksHeading(entries.length),
        ),
        const SizedBox(height: 16),
        Text(
          _replacing == false ? l.tourPacksTextAdd : l.tourPacksText,
          style: TextStyle(fontSize: 14, color: c.mutedForeground),
        ),
        if (entries.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            l.tourPacksKeys(entries.length < 9 ? entries.length : 9),
            style: TextStyle(fontSize: 13, color: c.mutedForeground),
          ),
        ],
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TypleButton(
              key: const Key('welcome-add'),
              size: TypleButtonSize.lg,
              onPressed: _saving || count == 0 ? null : _add,
              child: _withReturn(_saving ? l.tourPacksAdding : l.tourPacksAdd),
            ),
            if (!_saving)
              TypleButton(
                key: const Key('welcome-back'),
                variant: TypleButtonVariant.ghost,
                size: TypleButtonSize.lg,
                onPressed: () => _goTo(_Step.interests),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.arrow_back, size: 16),
                    const SizedBox(width: 6),
                    Text(l.tourPacksBack),
                  ],
                ),
              )
            else
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
      ],
    );
  }

  // MARK: The panel

  Widget _panel(AppLocalizations l) {
    final c = TypleColors.of(context);
    final entries = _entries;
    final choosing = _step == _Step.packs;
    return Container(
      key: const Key('welcome-panel'),
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.muted.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.tourPanelTitle,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: c.mutedForeground,
            ),
          ),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  l.tourPanelEmpty,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: c.mutedForeground),
                ),
              ),
            ),
          for (var i = 0; i < entries.length; i++) ...[
            const SizedBox(height: 10),
            _packCard(l, entries[i], i, choosing),
          ],
        ],
      ),
    );
  }

  Widget _packCard(
    AppLocalizations l,
    OfficialPack entry,
    int index,
    bool choosing,
  ) {
    final c = TypleColors.of(context);
    final on = _checked.contains(entry.catalogId);
    final words = entry.lists.fold<int>(0, (n, x) => n + x.words.length);
    final sample =
        entry.lists.firstOrNull?.words
            .take(3)
            .map((w) => w.display)
            .join(' · ') ??
        '';
    return Opacity(
      opacity: choosing && !on ? 0.5 : 1,
      child: Container(
        key: Key('pack-card-${entry.catalogId}'),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: c.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.pack.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (choosing) ...[
                    const SizedBox(height: 4),
                    Text(
                      l.tourPacksStats(entry.lists.length, words),
                      style: TextStyle(fontSize: 12, color: c.mutedForeground),
                    ),
                  ] else if (sample.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      sample,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (choosing) ...[
              const SizedBox(width: 12),
              KeyToggle(
                key: Key('pack-toggle-${entry.catalogId}'),
                checked: on,
                label: on ? '✓' : ' ',
                accessibleName: l.tourPacksSelect(entry.pack.name),
                shortcut: index < 9 ? '${index + 1}' : null,
                disabled: _saving,
                onChanged: () => _toggle(entry.catalogId),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // MARK: Step 3

  Widget _startStep(AppLocalizations l) {
    final c = TypleColors.of(context);
    final first = _added.firstOrNull;
    final list = _firstList();
    final word = list?.words.firstOrNull;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Column(
          children: [
            if (list != null)
              Text(
                l.tourPacksFirst(list.name),
                style: TextStyle(fontSize: 13, color: c.mutedForeground),
              ),
            if (word != null) ...[
              const SizedBox(height: 20),
              Container(
                key: const Key('welcome-demo'),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.border),
                ),
                child: Center(child: TypingDemo(word: word)),
              ),
            ],
            const SizedBox(height: 20),
            TypedHeading(text: l.tourStartHeading),
            const SizedBox(height: 20),
            Text(
              l.tourStartText(first?.pack.name ?? ''),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: c.mutedForeground),
            ),
            const SizedBox(height: 20),
            TypleButton(
              key: const Key('welcome-start'),
              size: TypleButtonSize.lg,
              onPressed: () => _start(list),
              child: _withReturn(l.tourStartButton),
            ),
          ],
        ),
      ),
    );
  }
}
