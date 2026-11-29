import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typle_core/typle_core.dart';
import 'package:typle_core/typle_core.dart' as core;

import 'providers.dart';

/// workspace の持ち主。Swift 版の `AppModel` の保存まわりに当たる。
/// 変更は保存に成功してから `state` を変える。失敗したら [TypleError] を投げ、`state` は前のまま。
class WorkspaceNotifier extends AsyncNotifier<WorkspaceDocument> {
  @override
  Future<WorkspaceDocument> build() =>
      ref.read(workspaceRepositoryProvider).load();

  /// 読み直す。読めなかったあと直されたら、これで戻る。
  Future<void> reload() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(workspaceRepositoryProvider).load(),
    );
  }

  Future<WorkspaceDocument> _apply(
    WorkspaceDocument Function(WorkspaceDocument) transform,
  ) async {
    final next = await ref.read(workspaceRepositoryProvider).change(transform);
    state = AsyncData(next);
    return next;
  }

  /// 選んだ公式パックのリストを足す。`replacing` なら今のリスト（最初の保存まで見せる入門のリスト）を捨てて入れ替える。
  Future<void> addOfficialPacks(
    List<OfficialPack> entries, {
    required bool replacing,
  }) => _apply(
    (d) => d.copyWith(
      lists: core.addOfficialLists(replacing ? [] : d.lists, entries),
    ),
  );

  Future<void> saveList(WordList list, {required bool editing}) => _apply(
    (d) => d.copyWith(lists: core.saveList(d.lists, list, editing: editing)),
  );

  Future<WordList> duplicateList(
    String id, {
    required String Function(int) suffix,
  }) async {
    final copyId = randomId();
    late WordList copy;
    await _apply((d) {
      final result = core.duplicateList(
        d.lists,
        id: id,
        copyId: copyId,
        suffix: suffix,
      );
      copy = result.copy;
      return d.copyWith(lists: result.lists);
    });
    return copy;
  }

  Future<void> deleteList(String id) =>
      _apply((d) => d.copyWith(lists: core.deleteList(d.lists, id: id)));

  Future<void> addRecord(StoredRecord record, {required String listId}) =>
      _apply(
        (d) => d.copyWith(
          lists: core.addRecord(d.lists, listId: listId, record: record),
        ),
      );

  Future<void> deleteRecord(StoredRecord record, {required String listId}) =>
      _apply(
        (d) => d.copyWith(
          lists: core.removeRecord(d.lists, listId: listId, record: record),
        ),
      );

  Future<void> saveDevice(
    PracticeDevice device, {
    required bool editing,
    required String defaultName,
  }) => _apply(
    (d) => d.copyWith(
      devices: core.saveDevice(
        d.devices,
        device,
        editing: editing,
        defaultName: defaultName,
      ),
    ),
  );

  /// 選んでいた端末を消しても設定はそのまま。`chosenDevice` が組み込みの端末に戻す（Swift 版と同じ）。
  Future<void> deleteDevice(String id) => _apply(
    (d) => d.copyWith(
      devices: [
        for (final device in d.devices)
          if (device.id != id) device,
      ],
    ),
  );
}
