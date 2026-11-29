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

  /// 文書全体に変更を当てて保存する（Swift の `updateDocument`、保存の入口 `WorkspaceStore.update`）。
  Future<WorkspaceDocument> _apply(
    WorkspaceDocument Function(WorkspaceDocument) transform,
  ) async {
    final next = await ref.read(workspaceRepositoryProvider).change(transform);
    state = AsyncData(next);
    return next;
  }

  /// パックとリストに変更を当てて保存する（Web 版・Swift の updateLibrary）。リストのどの変更もここを通る。
  /// （`update` は AsyncNotifier が持つ名前なので、Swift の AppModel と同じ updateLibrary にした。）
  Future<Library> updateLibrary(Library Function(Library) transform) async =>
      (await _apply((d) => d.copyWith(library: transform(d.library)))).library;

  /// 選んだ公式パックをフォローする。最初の保存まではスターターパックを見せているだけなので、`replacing` なら
  /// それを捨てて、選んだパックだけをフォローする。[interests] を渡せば（初めてのツアー）、並べ直して一緒に保存する。
  Future<void> addOfficialPacks(
    List<OfficialPack> entries, {
    required bool replacing,
    List<String>? interests,
  }) => _apply(
    (d) => d.copyWith(
      library: core.followOfficialPacks(
        replacing ? Library.empty : d.library,
        entries,
      ),
      interests: interests == null ? null : normalizeInterests(interests),
    ),
  );

  /// 関心を並べ直して保存する（Swift 版の `AppModel.setInterests`）。null は既定（全部の関心）に戻す。
  Future<void> setInterests(List<String>? interests) => _apply(
    (d) => d.copyWith(
      interests: normalizeInterests(interests ?? defaultInterests),
    ),
  );

  /// 公式パックをフォローし、保存したパックを返す（名前に（2）（3）…が付くことがある。Swift 版の
  /// `AppModel.follow`）。フォローの上限なら followLimit。
  Future<WordPack> follow(OfficialPack entry) => _addPack(
    followIds(entry),
    (library, ids) =>
        core.followPack(library, catalogId: entry.catalogId, ids: ids),
  );

  /// リストの編集画面が渡す形（パックのラベルつき）のリストを保存する。フォローしているパックのリストは拒む
  /// （packFollowed）。
  Future<void> saveList(WordList list, {required bool editing}) =>
      updateLibrary((library) => saveViewList(library, list, editing: editing));

  Future<WordList> duplicateList(
    String id, {
    required String Function(int) suffix,
  }) async {
    final copyId = randomId();
    late WordList copy;
    await updateLibrary((library) {
      final result = duplicateListInLibrary(
        library,
        id: id,
        copyId: copyId,
        suffix: suffix,
      );
      copy = result.copy;
      return result.library;
    });
    return copy;
  }

  Future<void> deleteList(String id) =>
      updateLibrary((library) => deleteListInLibrary(library, id: id));

  /// 新しい id のパックを足す変更を保存し、保存されたパックを返す（名前に（2）（3）…が付くことがある。
  /// Swift 版の `AppModel.addPack`）。
  Future<WordPack> _addPack(
    NewPackIds ids,
    Library Function(Library, NewPackIds) change,
  ) async {
    final saved = await updateLibrary((library) => change(library, ids));
    final pack = saved.packs.where((p) => p.id == ids.pack).firstOrNull;
    if (pack == null) {
      throw const TypleError('packDeleted');
    }
    return pack;
  }

  /// パックとそのリストを、記録なしで自分のパックにコピーし、保存したパックを返す（名前に（コピー）などが付く。
  /// Swift 版の `AppModel.copyPack`）。
  Future<WordPack> copyPack(String id, {required String Function(int) suffix}) {
    final count = state.value?.library.lists
        .where((l) => l.packId == id)
        .length;
    return _addPack(
      NewPackIds.random(count ?? 0),
      (library, ids) =>
          core.copyPack(library, packId: id, ids: ids, suffix: suffix),
    );
  }

  /// パックファイルを新しいパックとして足す（Swift 版の `AppModel.importPack`）。規則に反すれば何も保存しない。
  Future<WordPack> importPack(PackFile file) => _addPack(
    NewPackIds.random(file.lists.length),
    (library, ids) => importPackFile(library, file, ids: ids),
  );

  /// パックをリストと記録ごと消す。フォローしているパックは、これでフォローを外す。
  Future<void> deletePack(String id) =>
      updateLibrary((library) => core.deletePack(library, packId: id));

  Future<void> addRecord(StoredRecord record, {required String listId}) =>
      updateLibrary(
        (library) =>
            addRecordInLibrary(library, listId: listId, record: record),
      );

  /// 終えた苦手な単語だけの練習をリストに残す。そこで正しく打てた語は、もう苦手な単語でない（Swift 版の
  /// `AppModel.saveWeakReview`）。
  Future<void> saveWeakReview(WeakReview review, {required String listId}) =>
      updateLibrary(
        (library) => Library(
          packs: library.packs,
          lists: core.setWeakReview(
            library.lists,
            listId: listId,
            review: review,
          ),
        ),
      );

  Future<void> deleteRecord(StoredRecord record, {required String listId}) =>
      updateLibrary(
        (library) => Library(
          packs: library.packs,
          lists: core.removeRecord(
            library.lists,
            listId: listId,
            record: record,
          ),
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
