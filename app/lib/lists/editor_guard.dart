import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

/// 「パックを作成」の下書きの代。`/packs/create` は自分の枝にあって、離れても画面が残るので、離れるたびに
/// これを進めて、次に開いたときは新しい下書き（新しいパックの id）にする。Swift 版では画面ごと作り直される。
class PackCreateGeneration extends Notifier<int> {
  @override
  int build() => 0;

  void next() => state++;
}

final packCreateGenerationProvider =
    NotifierProvider<PackCreateGeneration, int>(PackCreateGeneration.new);

/// 単語パックの枝で、一覧（`/edit`）の上に積まれていない画面（`/create`・`/packs/edit/<id>`・`/packs/catalog`）の
/// システムの戻る（Android の戻るボタン）。枝のナビゲーターにはその 1 ページしかないので、そのままではアプリが
/// 閉じる。`/edit/list/<id>` と同じく一覧へ戻す。編集の画面に保存していない変更があれば、先に確かめる。
///
/// 包む画面は自分では `PopScope` を持たない（確かめが二度出ないように）。
class BackToPacks extends ConsumerWidget {
  const BackToPacks({super.key, this.path = '/edit', required this.child});

  /// 戻る先（一覧。パックの編集ならそのパックを開いた一覧で、「キャンセル」と同じ）。
  final String path;

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) {
          return;
        }
        final guard = ref.read(editorGuardProvider);
        if (guard.dirty && !await confirmDiscard(context)) {
          return;
        }
        if (!context.mounted) {
          return;
        }
        guard.dirty = false;
        context.go(path);
      },
      child: child,
    );
  }
}
