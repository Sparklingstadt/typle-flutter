import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:typle_core/typle_core.dart';

import 'workspace_repository.dart';

/// Application Support の `workspace.json`。読めないファイルは触らず、直されるまで変更はすべて失敗する。
class FileWorkspaceRepository implements WorkspaceRepository {
  final File _file;
  WorkspaceFile? _current;
  Future<void> _queue = Future.value();

  FileWorkspaceRepository(Directory directory)
    : _file = File('${directory.path}${Platform.pathSeparator}workspace.json');

  static Future<FileWorkspaceRepository> standard() async =>
      FileWorkspaceRepository(await getApplicationSupportDirectory());

  @override
  int? get revision => _current?.revision;

  @override
  Future<WorkspaceDocument> load() {
    return _serialized(() async {
      _current = null;
      if (!await _file.exists()) {
        // 最初の保存までは、始まりのリストを見せるだけでファイルは作らない。
        final initial = WorkspaceFile(
          accountId: localAccountId,
          revision: 0,
          document: WorkspaceDocument(lists: initialLists(), devices: []),
        );
        _current = initial;
        return initial.document;
      }
      try {
        final loaded = decodeWorkspaceFile(
          await _file.readAsString(),
          accountId: localAccountId,
        );
        _current = loaded;
        return loaded.document;
      } catch (_) {
        throw const TypleError('localReadFailed');
      }
    });
  }

  @override
  Future<WorkspaceDocument> change(
    WorkspaceDocument Function(WorkspaceDocument current) transform,
  ) {
    return _serialized(() async {
      final current = _current;
      if (current == null) {
        throw const TypleError('localReadFailed');
      }
      final next = WorkspaceFile(
        accountId: localAccountId,
        revision: current.revision + 1,
        document: transform(current.document),
        packs: current.packs,
        interests: current.interests,
      );
      final text = encodeWorkspaceFile(next);
      final temp = File('${_file.path}.tmp');
      try {
        await _file.parent.create(recursive: true);
        await temp.writeAsString(text, flush: true);
        await temp.rename(_file.path);
      } catch (_) {
        try {
          if (await temp.exists()) {
            await temp.delete();
          }
        } catch (_) {}
        throw const TypleError('localWriteFailed');
      }
      _current = next;
      return next.document;
    });
  }

  Future<T> _serialized<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }
}
