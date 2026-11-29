import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design/widgets/confirm.dart';
import '../l10n/app_localizations.dart';

/// 編集の画面が「保存していない変更がある」ことを、画面の外（サイドバーなど）に知らせる。
/// 値を持つだけの箱で、変えても何も再構築しない。
class EditorGuard {
  bool dirty = false;
}

final editorGuardProvider = Provider<EditorGuard>((ref) => EditorGuard());

/// 「保存していない変更があります」の確認。破棄して移るなら true。
Future<bool> confirmDiscard(BuildContext context) {
  final l = AppLocalizations.of(context);
  return confirmDestructive(
    context,
    title: l.wordListsEditorDiscardTitle,
    message: l.wordListsEditorDiscardDescription,
    confirmLabel: l.wordListsEditorDiscard,
    cancelLabel: l.wordListsEditorKeepEditing,
  );
}
