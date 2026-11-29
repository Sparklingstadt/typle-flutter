import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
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
