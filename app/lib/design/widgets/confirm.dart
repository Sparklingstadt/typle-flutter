import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../typle_colors.dart';
import 'typle_button.dart';

/// 取り消せない操作の確認。実行するなら true（閉じたときや取り消しは false）。
/// 取り消しのボタンの文言は「キャンセル」。
Future<bool> confirmDestructive(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String? cancelLabel,
}) async {
  final l = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TypleButton(
          variant: TypleButtonVariant.outline,
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancelLabel ?? l.commonFormCancel),
        ),
        TypleButton(
          variant: TypleButtonVariant.destructive,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed == true;
}

/// 削除の前の確かめ（Swift 版の `DeleteConfirmSheet`）：何が消えるかと、その下の [details]、「キャンセル」と赤いボタン。
/// 保存しているあいだは開いたままで、[onConfirm] が失敗の理由を返せばそれを出して閉じない。null なら閉じる。
/// [description] のあとに「この操作は取り消せません。」を付ける。
Future<void> showDeleteConfirm(
  BuildContext context, {
  required String title,
  required String description,
  required Future<String?> Function() onConfirm,
  String? confirmLabel,
  String? busyLabel,
  Widget? details,
}) => showDialog<void>(
  context: context,
  builder: (context) => _DeleteConfirmDialog(
    title: title,
    description: description,
    onConfirm: onConfirm,
    confirmLabel: confirmLabel,
    busyLabel: busyLabel,
    details: details,
  ),
);

class _DeleteConfirmDialog extends StatefulWidget {
  const _DeleteConfirmDialog({
    required this.title,
    required this.description,
    required this.onConfirm,
    this.confirmLabel,
    this.busyLabel,
    this.details,
  });

  final String title;
  final String description;
  final Future<String?> Function() onConfirm;
  final String? confirmLabel;
  final String? busyLabel;
  final Widget? details;

  @override
  State<_DeleteConfirmDialog> createState() => _DeleteConfirmDialogState();
}

class _DeleteConfirmDialogState extends State<_DeleteConfirmDialog> {
  var _busy = false;
  String? _failure;

  Future<void> _confirm() async {
    setState(() => _busy = true);
    String? failure;
    try {
      failure = await widget.onConfirm();
    } catch (_) {
      // 呼び出し側が失敗を文に写し忘れても、押せないまま閉じられなくならないように。
      if (!mounted) {
        return;
      }
      failure = AppLocalizations.of(context).errorsSaveFailed;
    }
    if (!mounted) {
      return;
    }
    if (failure == null) {
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _failure = failure;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        key: const Key('delete-confirm'),
        title: Text(widget.title),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.commonDeleteDescription(widget.description),
                  style: TextStyle(fontSize: 14, color: c.mutedForeground),
                ),
                if (widget.details case final details?) ...[
                  const SizedBox(height: 16),
                  details,
                ],
                if (_failure case final failure?) ...[
                  const SizedBox(height: 12),
                  Text(
                    failure,
                    key: const Key('delete-failure'),
                    style: TextStyle(fontSize: 13, color: c.destructive),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TypleButton(
            key: const Key('delete-cancel'),
            variant: TypleButtonVariant.outline,
            size: TypleButtonSize.lg,
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(l.commonFormCancel),
          ),
          TypleButton(
            key: const Key('delete-confirm-button'),
            variant: TypleButtonVariant.destructive,
            size: TypleButtonSize.lg,
            onPressed: _busy ? null : _confirm,
            child: Text(
              _busy
                  ? widget.busyLabel ?? l.commonDeleteDeleting
                  : widget.confirmLabel ?? l.commonDeleteConfirm,
            ),
          ),
        ],
      ),
    );
  }
}
