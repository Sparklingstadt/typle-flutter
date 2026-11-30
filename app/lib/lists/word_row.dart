import 'package:flutter/material.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';

/// 行の幅がこれより狭いと、3 つの欄を縦に並べる。
const _stackBelow = 640.0;

/// 単語リストのエディタの 1 行（Swift 版の `WordRowView`）：ドラッグの取っ手と番号、表示する単語・入力する文字・補足、
/// 行のメニューと削除。欄の Key は `display-<行>`・`input-<行>`・`annotation-<行>`。
class WordRow extends StatefulWidget {
  const WordRow({
    super.key,
    required this.index,
    required this.count,
    required this.word,
    required this.onChanged,
    required this.onMove,
    required this.onRemove,
    this.error,
    this.readOnly = false,
  });

  final int index;

  /// 行の数。メニューの動かし方と、最後の空の行を消せないことに使う。
  final int count;
  final Word word;
  final String? error;
  final bool readOnly;
  final ValueChanged<Word> onChanged;
  final void Function(int from, int to) onMove;
  final ValueChanged<int> onRemove;

  @override
  State<WordRow> createState() => WordRowState();
}

class WordRowState extends State<WordRow> {
  /// 表示する単語（[input] なら入力する文字）の欄のフォーカス。エディタが「最初のエラーへ移動」で使う。
  FocusNode fieldFocus({required bool input}) => _focusNodes[input ? 1 : 0];

  late final _display = TextEditingController(text: widget.word.display);
  late final _input = TextEditingController(text: widget.word.input);
  late final _annotation = TextEditingController(text: widget.word.annotation);

  /// 親へ渡したのに、まだ親から返ってきていない内容。親の下書きが 1 コマ遅れて古い内容で渡し直してきても、
  /// 打っている途中の欄を書き戻さない（入力欄の中身が正。親が別の理由で変えたときだけ取り込む）。
  Word? _pending;

  final _focusNodes = [FocusNode(), FocusNode(), FocusNode()];

  @override
  void initState() {
    super.initState();
    for (final node in _focusNodes) {
      node.addListener(_focusChanged);
    }
  }

  /// 3 つの欄のどれにもフォーカスがなくなったら、「待ち」を捨てる。
  /// 親が追いつかないまま打ち終えた行でも、そのあとの外からの変更を欄に出せるようにする。
  void _focusChanged() {
    if (_focusNodes.every((node) => !node.hasFocus)) {
      _pending = null;
    }
  }

  @override
  void didUpdateWidget(WordRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    final word = widget.word;
    final pending = _pending;
    // 親が渡した内容に追いついたら、待ちを終える（元の内容に戻った場合も、ここで終わる）。
    if (pending != null && word == pending) {
      _pending = null;
      return;
    }
    if (word == oldWidget.word) {
      return;
    }
    if (pending != null) {
      // 追いつく前の古い内容。入力欄がすでにその内容なら待ちを終え、そうでなければ書き戻さない。
      if (_display.text == word.display &&
          _input.text == word.input &&
          _annotation.text == word.annotation) {
        _pending = null;
      }
      return;
    }
    void sync(TextEditingController c, String value) {
      if (c.text != value) {
        c.text = value;
      }
    }

    sync(_display, word.display);
    sync(_input, word.input);
    sync(_annotation, word.annotation);
  }

  @override
  void dispose() {
    for (final node in _focusNodes) {
      node.removeListener(_focusChanged);
      node.dispose();
    }
    _display.dispose();
    _input.dispose();
    _annotation.dispose();
    super.dispose();
  }

  void _emit() {
    final word = Word(
      display: _display.text,
      input: _input.text,
      annotation: _annotation.text,
      inputType: widget.word.inputType,
    );
    _pending = word;
    widget.onChanged(word);
  }

  bool get _filled =>
      widget.word.display.isNotEmpty ||
      widget.word.input.isNotEmpty ||
      widget.word.annotation.isNotEmpty;

  Widget _cell(
    String name,
    TextEditingController controller,
    String hint,
    String label,
    FocusNode focusNode, {
    required bool invalid,
  }) {
    final c = TypleColors.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(TypleRadius.md),
      borderSide: BorderSide(color: invalid ? c.destructive : c.input),
    );
    return Semantics(
      label: label,
      child: TextField(
        key: Key('$name-${widget.index}'),
        controller: controller,
        focusNode: focusNode,
        readOnly: widget.readOnly,
        onChanged: (_) => _emit(),
        textInputAction: TextInputAction.next,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: c.mutedForeground),
          isDense: true,
          filled: true,
          fillColor: c.card,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(color: invalid ? c.destructive : c.ring),
          ),
          border: border,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    final l = AppLocalizations.of(context);
    final i = widget.index;
    final error = widget.error;
    final displayBlank = widget.word.display.trim().isEmpty;

    final displayCell = _cell(
      'display',
      _display,
      l.wordListsEditorDisplayPlaceholder,
      l.wordListsEditorDisplayLabel(i + 1),
      _focusNodes[0],
      invalid: error != null && displayBlank,
    );
    // 入力する文字が空欄のときは、表示する単語が薄く出る（同じ意味になる）。
    final inputCell = _cell(
      'input',
      _input,
      widget.word.display,
      l.wordListsEditorInputLabel(i + 1),
      _focusNodes[1],
      invalid: error != null && widget.word.input.isNotEmpty,
    );
    final annotationCell = _cell(
      'annotation',
      _annotation,
      l.wordListsEditorAnnotationPlaceholder,
      l.wordListsEditorAnnotationLabel(i + 1),
      _focusNodes[2],
      invalid: false,
    );

    final handle = SizedBox(
      width: 60,
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: i,
            enabled: !widget.readOnly,
            child: Semantics(
              label: l.wordListsWordRowDrag(i + 1),
              child: SizedBox(
                key: Key('drag-$i'),
                width: 20,
                height: 36,
                child: Icon(
                  Icons.drag_handle,
                  size: 16,
                  color: c.mutedForeground,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // 2 桁より長い番号（100 語目から）は 60 の幅に入らないので、はみ出さずに縮める。
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                '${i + 1}',
                style: TextStyle(
                  fontSize: 14,
                  color: c.mutedForeground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );

    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PopupMenuButton<VoidCallback>(
          key: Key('row-menu-$i'),
          tooltip: l.wordListsEditorWordActions(i + 1),
          enabled: !widget.readOnly,
          icon: const Icon(Icons.more_horiz, size: 18),
          onSelected: (action) => action(),
          itemBuilder: (context) => [
            PopupMenuItem(
              enabled: i > 0,
              value: () => widget.onMove(i, i - 1),
              child: Text(l.wordListsEditorMoveUp),
            ),
            PopupMenuItem(
              enabled: i < widget.count - 1,
              value: () => widget.onMove(i, i + 1),
              child: Text(l.wordListsEditorMoveDown),
            ),
            PopupMenuItem(
              enabled: i > 0,
              value: () => widget.onMove(i, 0),
              child: Text(l.wordListsEditorMoveFirst),
            ),
            PopupMenuItem(
              enabled: i < widget.count - 1,
              value: () => widget.onMove(i, widget.count - 1),
              child: Text(l.wordListsEditorMoveLast),
            ),
            const PopupMenuDivider(),
            PopupMenuItem(
              value: () => widget.onRemove(i),
              child: Text(l.wordListsEditorDeleteWord),
            ),
          ],
        ),
        Tooltip(
          message: l.wordListsEditorDeleteWordN(i + 1),
          child: TypleButton(
            key: Key('delete-$i'),
            variant: TypleButtonVariant.ghost,
            size: TypleButtonSize.icon,
            onPressed: widget.readOnly || (widget.count == 1 && !_filled)
                ? null
                : () => widget.onRemove(i),
            child: Icon(
              Icons.delete_outline,
              size: 18,
              color: c.mutedForeground,
            ),
          ),
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < _stackBelow) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    handle,
                    Expanded(
                      child: Column(
                        children: [
                          displayCell,
                          const SizedBox(height: 8),
                          inputCell,
                          const SizedBox(height: 8),
                          annotationCell,
                        ],
                      ),
                    ),
                    actions,
                  ],
                );
              }
              return Row(
                children: [
                  handle,
                  const SizedBox(width: 12),
                  Expanded(child: displayCell),
                  const SizedBox(width: 12),
                  Expanded(child: inputCell),
                  const SizedBox(width: 12),
                  Expanded(child: annotationCell),
                  const SizedBox(width: 4),
                  actions,
                ],
              );
            },
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(left: 72, top: 6),
              child: Text(
                error,
                style: TextStyle(fontSize: 12, color: c.destructive),
              ),
            ),
        ],
      ),
    );
  }
}
