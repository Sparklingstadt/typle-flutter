import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../typle_colors.dart';
import 'typle_button.dart';

/// 未保存の点の色（Web 版の `bg-amber-500`）。
const Color _amberDot = Color(0xFFF59E0B);

/// 帯を角丸の浮いた形にする幅（Web 版の `sm:`）。
const double _floatingWidth = 640;

/// エディタの画面：スクロールするフォームと、画面の下に貼り付く保存の帯（Web 版の PackEditor と
/// WordListSaveBar の `sticky bottom-0`）。フォームをスクロールしても帯は下に残る。
///
/// 帯はスクロールの外に置くので、キーボードが出ても（シェルの Scaffold が体を縮める）その上に出る。
/// シェルの外に置いたときのために、帯の側でもキーボードと下の安全域をよける。
class EditorLayout extends StatelessWidget {
  const EditorLayout({
    super.key,
    required this.children,
    required this.bar,
    this.maxWidth = 960,
  });

  /// フォームの中身。間を 20 空けて縦に並べる。
  final List<Widget> children;

  /// 下の帯（[EditorSaveBar]）。
  final Widget bar;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return ColoredBox(
      color: c.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(32, 24, 32, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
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
          ),
          bar,
        ],
      ),
    );
  }
}

/// エディタの保存の帯（Web 版の PackEditor の帯と WordListSaveBar）。上に [notice]（件数の変わる注意など）、
/// 左に [status]（保存できなかった理由、または変更があるか）、右にキャンセルと保存。
///
/// 狭い幅では画面の幅いっぱいの帯（上に線と影）で、状態を 1 行目に、ボタンを 2 行目に置いて保存を広げる。
/// 広い幅（640 以上）ではフォームと同じ幅の、角丸で影のある浮いた帯にして、下を 16 空ける。
class EditorSaveBar extends StatelessWidget {
  const EditorSaveBar({
    super.key,
    this.notice,
    required this.status,
    required this.cancelLabel,
    required this.saveLabel,
    required this.onCancel,
    required this.onSave,
    this.saveShortcut,
    this.maxWidth = 960,
  });

  final Widget? notice;
  final Widget status;
  final String cancelLabel;
  final String saveLabel;
  final VoidCallback onCancel;

  /// 保存中など、押せないときは null。
  final VoidCallback? onSave;

  /// 広い幅で保存のボタンに薄く添えるショートカット（Web 版の WordListSaveBar の「Ctrl+Enter」）。
  final String? saveShortcut;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    final media = MediaQuery.of(context);
    // シェルの Scaffold の中ではキーボードの分はもう引かれている（viewInsets は 0）。
    final bottom = math.max(media.viewInsets.bottom, media.padding.bottom);
    final cancel = TypleButton(
      key: const Key('cancel'),
      variant: TypleButtonVariant.ghost,
      size: TypleButtonSize.lg,
      onPressed: onCancel,
      child: Text(cancelLabel),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final floating = constraints.maxWidth >= _floatingWidth;
        final shortcut = floating ? saveShortcut : null;
        final save = TypleButton(
          key: const Key('save'),
          size: TypleButtonSize.lg,
          onPressed: onSave,
          child: shortcut == null
              ? Text(saveLabel)
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(saveLabel),
                    const SizedBox(width: 6),
                    ExcludeSemantics(
                      child: Opacity(
                        opacity: 0.6,
                        child: Text(
                          shortcut,
                          key: const Key('save-shortcut'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        );
        final body = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (notice != null) ...[notice!, const SizedBox(height: 10)],
            if (floating)
              Row(
                children: [
                  Expanded(child: status),
                  const SizedBox(width: 12),
                  cancel,
                  const SizedBox(width: 12),
                  save,
                ],
              )
            else ...[
              status,
              const SizedBox(height: 8),
              Row(
                children: [
                  cancel,
                  const SizedBox(width: 12),
                  Expanded(child: save),
                ],
              ),
            ],
          ],
        );
        final shadow = BoxShadow(
          color: Colors.black.withValues(alpha: floating ? 0.1 : 0.05),
          blurRadius: floating ? 15 : 12,
          offset: Offset(0, floating ? 4 : -4),
        );
        final color = c.background.withValues(alpha: 0.95);
        if (!floating) {
          return Container(
            decoration: BoxDecoration(
              color: color,
              border: Border(top: BorderSide(color: c.border)),
              boxShadow: [shadow],
            ),
            padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + bottom),
            child: body,
          );
        }
        return Padding(
          padding: EdgeInsets.fromLTRB(32, 0, 32, 16 + bottom),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(TypleRadius.xl),
                  border: Border.all(color: c.border),
                  boxShadow: [shadow],
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: body,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 帯の左の「変更があるか」：変更があればアンバーの点と「未保存の変更があります」、なければ薄い字で
/// 「変更はありません」。[trailing]（単語数など）をその後ろに並べる。
class EditorSaveStatus extends StatelessWidget {
  const EditorSaveStatus({
    super.key,
    required this.dirty,
    required this.unsavedLabel,
    required this.noChangesLabel,
    this.trailing,
  });

  final bool dirty;
  final String unsavedLabel;
  final String noChangesLabel;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (dirty)
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: _amberDot,
              shape: BoxShape.circle,
            ),
          ),
        Text(
          dirty ? unsavedLabel : noChangesLabel,
          style: TextStyle(
            fontSize: 14,
            fontWeight: dirty ? FontWeight.w500 : FontWeight.w400,
            color: dirty ? c.foreground : c.mutedForeground,
          ),
        ),
        ?trailing,
      ],
    );
  }
}
