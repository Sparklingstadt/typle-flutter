import 'package:typle_core/typle_core.dart';

import 'workspace_repository.dart';

/// テスト用。ファイルに触れない。
class MemoryWorkspaceRepository implements WorkspaceRepository {
  WorkspaceDocument _document;
  int _revision;
  Object? _failNextWriteWith;
  Future<void> _queue = Future.value();

  MemoryWorkspaceRepository({
    WorkspaceDocument? document,
    this._revision = 1,
    this._failNextWriteWith,
  }) : _document =
           document ?? WorkspaceDocument(lists: initialLists(), devices: []);

  @override
  int? get revision => _revision;

  @override
  Future<WorkspaceDocument> load() async => _document;

  @override
  Future<WorkspaceDocument> change(
    WorkspaceDocument Function(WorkspaceDocument current) transform,
  ) {
    final result = _queue.then((_) {
      final failure = _failNextWriteWith;
      if (failure != null) {
        _failNextWriteWith = null;
        throw failure;
      }
      _document = transform(_document);
      _revision += 1;
      return _document;
    });
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }
}
