import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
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

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_focusChanged);
    _requestFocus();
    // 画面が作られる前に出された依頼（ホームなど、別の画面からの「練習する」）も受ける。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final id = ref.read(practiceRequestProvider);
      if (id != null) {
        _handleRequest(id);
      }
    });
  }

  @override
  void dispose() {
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
      if (mounted && !ref.read(practiceProvider).finished) {
        _focusNode.requestFocus();
      }
    });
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

  /// 他の画面からの練習の依頼を受ける。同じリストなら確認なしで最初から、別のリストなら練習中は確認を挟む。
  void _handleRequest(String id) {
    ref.read(practiceRequestProvider.notifier).clear();
    final lists = ref.read(workspaceProvider).value?.lists ?? const [];
    final state = ref.read(practiceProvider);
    if (state.running && _current(lists)?.id == id) {
      ref.read(practiceProvider.notifier).select(id);
      return;
    }
    _requestSwitch(lists, id);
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
      ref.read(practiceProvider.notifier).select(lists.firstOrNull?.id);
    } else if (state.running &&
        state.wordCount != null &&
        state.wordCount != list.words.length) {
      ref.read(practiceProvider.notifier).restart();
    }
  }

  double _now() => DateTime.now().millisecondsSinceEpoch.toDouble();

  Future<void> _requestSwitch(List<WordList> lists, String id) async {
    final state = ref.read(practiceProvider);
    final current = _current(lists);
    if (!state.running) {
      ref.read(practiceProvider.notifier).select(id);
      return;
    }
    if (current == null || id == current.id) {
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
            current.words.length,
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
      ref.read(practiceProvider.notifier).select(id);
    } else {
      _requestFocus();
    }
  }

  Future<void> _openPicker(List<WordList> lists) async {
    final current = _current(lists);
    setState(() => _paused = true);
    String? chosen;
    await showListPicker(
      context,
      lists: lists,
      selectedId: current?.id,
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
    ref.listen(practiceRequestProvider, (_, id) {
      if (id != null) {
        _handleRequest(id);
      }
    });
    ref.listen(workspaceProvider, (_, next) {
      final lists = next.value?.lists;
      if (lists != null) {
        _reconcile(lists);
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
                            Expanded(child: _card(lists, current, state)),
                            const SizedBox(width: 24),
                            SizedBox(
                              width: 320,
                              child: _aside(lists, current, state),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            _card(lists, current, state),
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
          TypleButton(
            key: const Key('empty-create'),
            onPressed: () => context.go('/lists/new'),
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
    );
  }

  Widget _card(List<WordList> lists, WordList list, PracticeState state) {
    final controller = ref.read(practiceProvider.notifier);
    final c = TypleColors.of(context);
    final chosen = ref.watch(chosenDeviceProvider);
    final liveStats = ref.watch(
      settingsProvider.select((s) => s.liveStatsVisible),
    );
    return PracticeCard(
      child: Column(
        children: [
          PracticeHeader(
            list: list,
            device: state.running ? state.device : chosen,
            locked: state.running,
            onOpenPicker: () => _openPicker(lists),
            onRestart: controller.restart,
            onToggleLiveStats: state.finished ? null : _requestFocus,
          ),
          Divider(color: c.border),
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
              record: state.record,
              saveState: state.saveState,
              saveError: state.saveError,
              onRestart: controller.restart,
              onRetry: controller.retrySave,
              onChooseList: () => _openPicker(lists),
              onViewRecords: () => context.go('/records'),
            )
          else ...[
            TypingPractice(
              list: list,
              state: state,
              focusNode: _focusNode,
              showResume: _focusedOnce && !_focusNode.hasFocus && !_paused,
              onResume: _focusNode.requestFocus,
              onCommit: (value) =>
                  controller.enter(value, list: list, now: _now()),
              onEscape: controller.restart,
              onComposingChange: controller.setComposing,
            ),
            if (liveStats)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                child: LiveStats(session: state.session),
              ),
            Divider(color: c.border),
            UpcomingWords(
              words: list.words,
              index: state.session.index,
              onToggle: _requestFocus,
            ),
          ],
        ],
      ),
    );
  }

  Widget _aside(List<WordList> lists, WordList list, PracticeState state) =>
      PracticeAside(
        lists: lists,
        list: list,
        highlightId: state.saveState == SaveState.saved
            ? state.record?.id
            : null,
        onSelect: (id) => _requestSwitch(lists, id),
        onShowAllLists: () => _openPicker(lists),
      );
}
