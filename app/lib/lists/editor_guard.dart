import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';

/// 編集の画面が「保存していない変更がある」ことを、画面の外（サイドバーなど）に知らせる。
/// 値を持つだけの箱で、変えても何も再構築しない。
class EditorGuard {
  bool dirty = false;
}

final editorGuardProvider = Provider<EditorGuard>((ref) => EditorGuard());

/// 「保存していない変更があります」の確認。破棄して移るなら true。
Future<bool> confirmDiscard(BuildContext context) async {
  final l = AppLocalizations.of(context);
  final discard = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.wordListsEditorDiscardTitle),
      content: Text(l.wordListsEditorDiscardDescription),
      actions: [
        TypleButton(
          variant: TypleButtonVariant.outline,
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.wordListsEditorKeepEditing),
        ),
        TypleButton(
          variant: TypleButtonVariant.destructive,
          onPressed: () => Navigator.pop(context, true),
          child: Text(l.wordListsEditorDiscard),
        ),
      ],
    ),
  );
  return discard == true;
}
