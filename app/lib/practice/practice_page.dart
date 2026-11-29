import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/confirm.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../state/providers.dart';
import 'practice_controller.dart';
import 'widgets/list_picker_sheet.dart';
import 'widgets/live_stats.dart';
import 'widgets/practice_aside.dart';
import 'widgets/practice_card.dart';
import 'widgets/practice_header.dart';
import 'widgets/practice_result.dart';
import 'widgets/typing_practice.dart';
import 'widgets/upcoming_words.dart';
import 'widgets/writing_practice.dart';
import '../state/save_setting.dart';

/// 練習の画面：練習のカードと、その横（狭いときは下）にリストとベスト記録。
class PracticePage extends ConsumerStatefulWidget {
  const PracticePage({super.key});

  @override
  ConsumerState<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends ConsumerState<PracticePage> {
  final _focusNode = FocusNode();

  /// 欄が一度でもフォーカスを持ったか。再開ボタンはそのあとだけ出す。
  bool _focusedOnce = false;

  /// ダイアログが前にあって、カードがフォーカスを手放している。
  bool _paused = false;

  /// 焦点を戻したい回数。Handwriting の欄はこれが変わると今の書き方の欄に焦点を入れる。
  int _focusRequest = 0;

  /// 手書きのモデルを入れられず、練習の欄が OS の手書き入力に替えている（端末の選びは変えない）。
  bool _canvasUnavailable = false;

  /// アプリが前でなくなったら Handwriting の時計を止める。
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_focusChanged);
    _lifecycle = AppLifecycleListener(
      onStateChange: (value) {
        if (value == AppLifecycleState.inactive ||
            value == AppLifecycleState.hidden ||
            value == AppLifecycleState.paused) {
          _pauseWriting();
        }
      },
    );
    _requestFocus();
    // 画面が作られる前に出された依頼（ホームなど、別の画面からの「練習する」）も受ける。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final ask = ref.read(practiceRequestProvider);
      if (ask != null) {
        _handleRequest(ask);
      }
      // 前に選んだ方法で、今のリストを始める。
      _syncMode();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _focusNode.removeListener(_focusChanged);
    _focusNode.dispose();
    super.dispose();
  }

  void _focusChanged() {
    if (_focusNode.hasFocus) {
      _focusedOnce = true;
    }
    if (mounted) {
      setState(() {});
    }
  }

  void _requestFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final state = ref.read(practiceProvider);
      if (state.finished) {
        return;
      }
      // 今の方法の欄へ：タイピングは練習の欄、Handwriting は WritingPractice に頼む。
      if (state.mode == PracticeMode.writing) {
        setState(() => _focusRequest++);
      } else {
        _focusNode.requestFocus();
      }
    });
  }

  List<WordList> get _lists =>
      ref.read(workspaceProvider).value?.lists ?? const [];

  bool get _writing => ref.read(settingsProvider).writing;

  bool get _recall => ref.read(settingsProvider).recall;

  /// リストを練習するモード：印があって Handwriting を選んでいれば writing、そうでなければ選んだとおり
  /// recall か normal（Swift 版の `WritingChoice.mode(for:)`）。
  PracticeMode _modeFor(WordList? list) =>
      choiceMode(list, writing: _writing, recall: _recall);

  /// リストを選んで、そのリストのモードと言語で始める。
  void _select(String? id) {
    final list = _lists.where((l) => l.id == id).firstOrNull;
    ref
        .read(practiceProvider.notifier)
        .select(id, mode: _modeFor(list), language: list?.writing?.language);
  }

  /// 同じリストで、今のモードで最初から。前の回のあいだに付け外した印は、次の回から効く。
  void _restartRun() {
    final list = _current(_lists);
    ref
        .read(practiceProvider.notifier)
        .restart(mode: _modeFor(list), language: list?.writing?.language);
  }

  /// 終えたばかりの回で間違えた語だけを、同じやり方（打つ・思い出して打つ・書く）でもう一度。記録しない
  /// （Swift 版の `reviewMissed`）。
  void _reviewMissed(List<Word> words) {
    final list = _current(_lists);
    ref
        .read(practiceProvider.notifier)
        .startReview(
          ReviewKind.missed,
          words,
          mode: _modeFor(list),
          language: list?.writing?.language,
        );
  }

  /// リストと選びが決めるモードで始める。練習中・結果を見せているあいだは、その回のモードのまま。
  void _syncMode() {
    final state = ref.read(practiceProvider);
    if (state.running || state.finished) {
      return;
    }
    final list = _current(_lists);
    final mode = _modeFor(list);
    if (mode != state.mode ||
        (mode == PracticeMode.writing &&
            list?.writing?.language != state.language)) {
      _restartRun();
    }
  }

  /// Handwriting の練習中だけ時計を止める（タイピングにはまだ一時停止がない）。
  void _pauseWriting() {
    final state = ref.read(practiceProvider);
    if (state.mode != PracticeMode.writing || !state.running) {
      return;
    }
    ref
        .read(practiceProvider.notifier)
        .pause(
          now: ref.read(clockProvider)().millisecondsSinceEpoch.toDouble(),
        );
  }

  void _setCanvasUnavailable(bool value) {
    if (!mounted || value == _canvasUnavailable) {
      return;
    }
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _setCanvasUnavailable(value),
      );
      return;
    }
    setState(() => _canvasUnavailable = value);
  }

  /// 練習中に方法・書き方を変えるときの確認。変えてよければ true。
  Future<bool> _confirmModeSwitch() async {
    final state = ref.read(practiceProvider);
    final current = _current(_lists);
    if (!state.running || current == null) {
      return true;
    }
    final l = AppLocalizations.of(context);
    setState(() => _paused = true);
    final confirmed = await confirmDestructive(
      context,
      title: l.practiceSwitchTitle,
      // 復習のあいだは、その回の語数（Swift 版の `model.list(in:)`）。
      message: l.practiceModeSwitchDescription(
        current.name,
        state.session.index,
        state.practised(current).words.length,
      ),
      confirmLabel: l.practiceModeSwitchConfirm,
      cancelLabel: l.practiceSwitchContinue,
    );
    if (!mounted) {
      return false;
    }
    setState(() => _paused = false);
    if (!confirmed) {
      _requestFocus();
    }
    return confirmed;
  }

  Future<void> _requestWriting(bool writing) async {
    if (writing == _writing || !await _confirmModeSwitch() || !mounted) {
      return;
    }
    // 選びを保存してから始め直す（Swift 版の `choose(writing:)` と同じ順）。保存できなければ、今の回のまま。
    final l = AppLocalizations.of(context);
    if (await saveSetting(ref, l, (s) => s.setWriting(writing)) && mounted) {
      _restartRun();
    }
  }

  /// 思い出して打つはリストを最初からやり直す。練習中は切り替えられない（Swift 版の `switchRecall`）。
  Future<void> _switchRecall() async {
    if (ref.read(practiceProvider).running) {
      return;
    }
    final l = AppLocalizations.of(context);
    if (await saveSetting(ref, l, (s) => s.setRecall(!_recall)) && mounted) {
      _restartRun();
    }
  }

  Future<void> _requestMethod(WritingMethod method) async {
    final settings = ref.read(settingsProvider);
    final effective = _canvasUnavailable
        ? WritingMethod.system
        : settings.writingMethod;
    if (method == effective) {
      return;
    }
    final running = ref.read(practiceProvider).running;
    if (!await _confirmModeSwitch() || !mounted) {
      return;
    }
    final l = AppLocalizations.of(context);
    final saved = await saveSetting(ref, l, (s) => s.setWritingMethod(method));
    if (saved && running && mounted) {
      _restartRun();
    }
  }

  WordList? _current(List<WordList> lists) {
    final id = ref.read(practiceProvider).listId;
    for (final list in lists) {
      if (list.id == id) {
        return list;
      }
    }
    return lists.isEmpty ? null : lists.first;
  }

  /// 他の画面からの練習の依頼を受ける。同じリストなら確認なしで最初から、別のリストか苦手な単語の復習なら
  /// 練習中は確認を挟む（Swift 版の `takeRequest`）。
  void _handleRequest(PracticeAsk ask) {
    final id = ask.listId;
    ref.read(practiceRequestProvider.notifier).clear();
    final lists = ref.read(workspaceProvider).value?.lists ?? const [];
    final state = ref.read(practiceProvider);
    if (state.running && _current(lists)?.id == id && ask.review == null) {
      _select(id);
      return;
    }
    _requestSwitch(lists, id, review: ask.review);
  }

  /// リストを開く。`review` が `ReviewKind.weak` なら、その苦手な単語だけを記録なしで練習する（苦手な単語が
  /// なければリスト全体）（Swift 版の `switchTo(_:review:)`）。
  void _switchTo(String id, {ReviewKind? review}) {
    if (review != ReviewKind.weak) {
      _select(id);
      return;
    }
    final list = _lists.where((l) => l.id == id).firstOrNull;
    ref
        .read(practiceProvider.notifier)
        .startReview(
          ReviewKind.weak,
          list == null ? const [] : [for (final w in weakWords(list)) w.word],
          listId: id,
          mode: _modeFor(list),
          language: list?.writing?.language,
        );
  }

  /// 練習しているリストが消えた、または単語数が変わったら、続きの位置が合わないので最初からにする。
  void _reconcile(List<WordList> lists) {
    final state = ref.read(practiceProvider);
    final id = state.listId;
    if (id == null) {
      return;
    }
    final list = lists.where((l) => l.id == id).firstOrNull;
    if (list == null) {
      _select(lists.firstOrNull?.id);
    } else if (state.running &&
        state.review == null &&
        state.wordCount != null &&
        state.wordCount != list.words.length) {
      _restartRun();
    }
  }

  double _now() => ref.read(clockProvider)().millisecondsSinceEpoch.toDouble();

  Future<void> _requestSwitch(
    List<WordList> lists,
    String id, {
    ReviewKind? review,
  }) async {
    final state = ref.read(practiceProvider);
    final current = _current(lists);
    if (!state.running) {
      _switchTo(id, review: review);
      return;
    }
    if (current == null || (id == current.id && review == null)) {
      return;
    }
    final target = lists.where((l) => l.id == id).firstOrNull;
    if (target == null) {
      return;
    }
    final l = AppLocalizations.of(context);
    setState(() => _paused = true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.practiceSwitchTitle),
        content: Text(
          l.practiceSwitchDescription(
            current.name,
            state.session.index,
            state.practised(current).words.length,
            target.name,
          ),
        ),
        actions: [
          TextButton(
            key: const Key('switch-continue'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l.practiceSwitchContinue),
          ),
          TextButton(
            key: const Key('switch-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l.practiceSwitchConfirm),
          ),
        ],
      ),
    );
    if (!mounted) {
      return;
    }
    setState(() => _paused = false);
    if (confirmed == true) {
      _switchTo(id, review: review);
    } else {
      _requestFocus();
    }
  }

  Future<void> _openPicker(List<WordList> lists) async {
    final current = _current(lists);
    // 読み込み中はピッカーを出さない。止める前に確かめ、止めたまま戻らないようにする。
    final library = ref.read(workspaceProvider).value?.library;
    if (library == null) {
      return;
    }
    setState(() => _paused = true);
    String? chosen;
    await showListPicker(
      context,
      library: library,
      selectedId: current?.id,
      writing: _writing,
      recall: _recall,
      onSelect: (id) => chosen = id,
    );
    if (!mounted) {
      return;
    }
    setState(() => _paused = false);
    final id = chosen;
    if (id != null) {
      await _requestSwitch(lists, id);
    } else {
      _requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    ref.listen(practiceProvider.select((s) => s.restartCount), (_, _) {
      _requestFocus();
    });
    // 練習の欄がないあいだに消えた状態は、欄を作り直すと戻る。
    ref.listen(
      practiceProvider.select(
        (s) => !s.finished && s.mode == PracticeMode.writing,
      ),
      (_, shown) {
        if (!shown && _canvasUnavailable) {
          setState(() => _canvasUnavailable = false);
        }
      },
    );
    ref.listen(practiceRequestProvider, (_, ask) {
      if (ask != null) {
        _handleRequest(ask);
      }
    });
    ref.listen(workspaceProvider, (_, next) {
      final lists = next.value?.lists;
      if (lists != null) {
        _reconcile(lists);
        // 印が付いた・外れた、言語が変わったリストは、その方法で始める。
        _syncMode();
      }
    });
    final lists = ref.watch(workspaceProvider).value?.lists ?? const [];
    final state = ref.watch(practiceProvider);
    final current = _current(lists);
    return ColoredBox(
      key: const Key('page-practice'),
      color: c.page,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          return SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1280),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? 48 : 20,
                    vertical: 32,
                  ),
                  child: current == null || current.words.isEmpty
                      ? _empty(context)
                      : wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _card(
                                lists,
                                state.practised(current),
                                state,
                              ),
                            ),
                            const SizedBox(width: 24),
                            SizedBox(
                              width: 320,
                              child: _aside(lists, current, state),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            _card(lists, state.practised(current), state),
                            const SizedBox(height: 24),
                            _aside(lists, current, state),
                          ],
                        ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _empty(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PracticeCard(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.practiceEmpty, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 12),
          // Web 版は文の中の「公式パックをフォロー」「新しいパックを作り」がリンク。ここでは下のボタンにする。
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              TypleButton(
                key: const Key('empty-catalog'),
                onPressed: () => context.go('/packs/catalog'),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.collections_bookmark_outlined, size: 16),
                    const SizedBox(width: 6),
                    Text(l.wordListsEmptyCatalogLink),
                  ],
                ),
              ),
              TypleButton(
                key: const Key('empty-create'),
                variant: TypleButtonVariant.outline,
                onPressed: () => context.go('/packs/create'),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add, size: 16),
                    const SizedBox(width: 6),
                    Text(l.navLinksCreate),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _card(List<WordList> lists, WordList list, PracticeState state) {
    final controller = ref.read(practiceProvider.notifier);
    final c = TypleColors.of(context);
    final chosen = ref.watch(chosenDeviceProvider);
    final liveStats = ref.watch(
      settingsProvider.select((s) => s.liveStatsVisible),
    );
    final writing = ref.watch(settingsProvider.select((s) => s.writing));
    final method = ref.watch(settingsProvider.select((s) => s.writingMethod));
    final writingShown = !state.finished && state.mode == PracticeMode.writing;
    return PracticeCard(
      child: Column(
        children: [
          PracticeHeader(
            list: list,
            device: state.running ? state.device : chosen,
            locked: state.running,
            onOpenPicker: () => _openPicker(lists),
            onRestart: _restartRun,
            onToggleLiveStats: state.finished ? null : _requestFocus,
            mode: state.mode,
            recall: ref.watch(settingsProvider.select((s) => s.recall)),
            onSwitchRecall: _switchRecall,
          ),
          Divider(color: c.border),
          PracticeModeBar(
            list: list,
            writing: writing,
            method: method,
            canvasUnavailable: writingShown && _canvasUnavailable,
            onRequestWriting: _requestWriting,
            onRequestMethod: _requestMethod,
          ),
          if (state.review case final review?)
            _ReviewBanner(
              review: review,
              count: list.words.length,
              writing: list.writing != null,
            ),
          PracticeProgressBar(
            index: state.session.index,
            total: list.words.length,
            finished: state.finished,
          ),
          if (state.finished)
            PracticeResult(
              list: list,
              session: state.session,
              device: state.device,
              mode: state.mode,
              record: state.record,
              saveState: state.saveState,
              saveError: state.saveError,
              review: state.review,
              onRestart: _restartRun,
              onReview: _reviewMissed,
              onRetry: controller.retrySave,
              onChooseList: () => _openPicker(lists),
              onViewRecords: () => context.go('/records'),
            )
          else ...[
            if (writingShown)
              WritingPractice(
                list: list,
                method: method,
                onRestart: _restartRun,
                onFocusChange: (focused) {
                  if (!focused) {
                    _pauseWriting();
                  }
                },
                onCanvasUnavailable: _setCanvasUnavailable,
                focusRequest: _focusRequest,
              )
            else
              TypingPractice(
                list: list,
                state: state,
                focusNode: _focusNode,
                showResume: _focusedOnce && !_focusNode.hasFocus && !_paused,
                onResume: _focusNode.requestFocus,
                onCommit: (value) =>
                    controller.enter(value, list: list, now: _now()),
                onEscape: _restartRun,
                onComposingChange: controller.setComposing,
                onReveal: () {
                  controller.reveal(list: list, now: _now());
                  _requestFocus();
                },
              ),
            if (liveStats)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                child: LiveStats(
                  session: state.session,
                  showsSpeed: !writingShown,
                ),
              ),
            // 次の単語は、思い出して打つでは答えが分かるので出さない。
            if (state.mode != PracticeMode.recall) ...[
              Divider(color: c.border),
              UpcomingWords(
                words: list.words,
                index: state.session.index,
                onToggle: _requestFocus,
              ),
            ],
          ],
        ],
      ),
    );
  }

  /// ベスト記録はリスト全体のもの。復習のあいだも同じ。
  Widget _aside(List<WordList> lists, WordList list, PracticeState state) =>
      PracticeAside(
        lists: lists,
        list: list,
        highlightId: state.saveState == SaveState.saved
            ? state.record?.id
            : null,
        mode: state.mode,
        writing: ref.watch(settingsProvider.select((s) => s.writing)),
        recall: ref.watch(settingsProvider.select((s) => s.recall)),
        onSelect: (id) => _requestSwitch(lists, id),
        onShowAllLists: () => _openPicker(lists),
      );
}

/// 復習のあいだ、練習カードの上に出す帯（「間違えた n 語のおさらい（記録しません）」）。
class _ReviewBanner extends StatelessWidget {
  const _ReviewBanner({
    required this.review,
    required this.count,
    required this.writing,
  });

  final ReviewKind review;
  final int count;

  /// リストに手書きの印があると、上の書き方の帯との間をあける。
  final bool writing;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    return Padding(
      padding: EdgeInsets.only(top: writing ? 12 : 0),
      child: Container(
        key: const Key('practice-reviewing'),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        decoration: BoxDecoration(
          color: c.muted.withValues(alpha: 0.5),
          border: Border(bottom: BorderSide(color: c.border)),
        ),
        child: Text(
          review == ReviewKind.weak
              ? l.practiceResultReviewingWeak(count)
              : l.practiceResultReviewing(count),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: c.mutedForeground),
        ),
      ),
    );
  }
}
