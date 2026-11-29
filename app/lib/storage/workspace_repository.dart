import 'package:typle_core/typle_core.dart';

/// この端末の workspace の置き場所。Swift 版の `WorkspaceStore` に当たる。
const localAccountId = 'flutter:local';

abstract interface class WorkspaceRepository {
  /// 読み込む。読めないファイルは [TypleError]（`localReadFailed`）で、上書きしない。
  Future<WorkspaceDocument> load();

  /// いまの内容に [transform] を当てて保存する（Swift の `WorkspaceStore.update`）。重なった呼び出しは順に待つ。
  /// [transform] が投げれば何も保存しない。
  Future<WorkspaceDocument> change(
    WorkspaceDocument Function(WorkspaceDocument current) transform,
  );

  /// 保存した回数。最初の保存まで 0。読む前は null。
  int? get revision;
}
