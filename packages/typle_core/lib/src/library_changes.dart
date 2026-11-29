import 'package:collection/collection.dart';

import 'models.dart';
import 'pack_editing.dart';
import 'packs.dart';
import 'records.dart' as records;
import 'word_lists.dart';

// アプリの今の画面がライブラリにする変更。画面が見るリスト（viewLists）の上で変え、パックに戻して（applyListChange）
// 落ち着かせる。Web 版のパックの画面は packEditing.ts（pack_editing.dart）を使う。

void _refuseFollowedList(Library library, WordList? list) {
  final packId = list?.packId;
  if (packId == null) return;
  if (library.packs.firstWhereOrNull((p) => p.id == packId)?.isFollowed ==
      true) {
    throw const TypleError('packFollowed');
  }
}

/// リストの編集画面が渡す形（パックのラベルつき）の、新しいリスト・直したリストを保存する。新しいリストは自分の
/// 名前のパックを持ち、直したリストは自分のパックに残る（そのリストだけのパックは、名前がリストに従う）。
/// フォローしているパックのリストは拒む（packFollowed）。
Library saveViewList(Library library, WordList list, {required bool editing}) {
  final existing = library.lists.firstWhereOrNull((l) => l.id == list.id);
  if (editing && existing == null) throw const TypleError('listDeleted');
  _refuseFollowedList(library, existing ?? list);
  if (existing == null) {
    // 新しいリストは、保存先のパックのリストとだけ比べる。パックがなければ自分のパックを始め、渡されたラベルを
    // そのパックが持つ。
    var next = saveListInPack(
      library,
      list,
      packId: list.packId,
      editing: false,
    );
    if (list.packId == null) {
      final packId = next.lists
          .firstWhereOrNull((l) => l.id == list.id)
          ?.packId;
      final index = next.packs.indexWhere((p) => p.id == packId);
      if (index >= 0) {
        final labels = labelsOf(category: list.category, tags: list.tags);
        final packs = List<WordPack>.of(next.packs);
        packs[index] = packs[index].copyWith(
          category: labels.category,
          tags: labels.tags,
        );
        next = Library(packs: packs, lists: next.lists);
      }
    }
    return settle(next);
  }
  final lists = saveList(viewLists(library), list, editing: editing);
  return settle(applyListChange(library, lists));
}

/// リストを記録ごと消す。リストのなくなったパックも消える。フォローしているパックのリストは、パックごとにしか
/// 消えない（deletePack がフォローを外す）。
Library deleteListInLibrary(Library library, {required String id}) {
  final list = library.lists.firstWhereOrNull((l) => l.id == id);
  if (list == null) return library;
  _refuseFollowedList(library, list);
  return settle(
    Library(
      packs: library.packs,
      lists: [
        for (final l in library.lists)
          if (l.id != id) l,
      ],
    ),
  );
}

/// リストを自分のパックの終わりにコピーする（duplicateList）。コピーは画面が見る形で返す。
({Library library, WordList copy}) duplicateListInLibrary(
  Library library, {
  required String id,
  required String copyId,
  required String Function(int n) suffix,
  DateTime? now,
}) {
  final views = viewLists(library);
  final source = library.lists.firstWhereOrNull((l) => l.id == id);
  if (source != null) _refuseFollowedList(library, source);
  final result = duplicateList(
    views,
    id: id,
    copyId: copyId,
    suffix: suffix,
    now: now ?? DateTime.now(),
  );
  final next = settle(applyListChange(library, result.lists));
  return (
    library: next,
    copy:
        viewLists(next).firstWhereOrNull((l) => l.id == copyId) ?? result.copy,
  );
}

/// 終わった練習をリストの記録に足す（Swift の `addRecord(_: Library, …)`。Dart は名前を重ねられないので別の名前）。
Library addRecordInLibrary(
  Library library, {
  required String listId,
  required StoredRecord record,
}) => Library(
  packs: library.packs,
  lists: records.addRecord(library.lists, listId: listId, record: record),
);
