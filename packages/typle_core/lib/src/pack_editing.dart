import 'package:collection/collection.dart';

import 'models.dart';
import 'packs.dart';
import 'support.dart';
import 'word_lists.dart';

// パックとその中のリストの変更（typle-r の src/lib/packEditing.ts）。どの変更も `settle` で終わる：結果を直し、
// それでも保存できる形でなければ拒む。フォローしている公式パックはカタログのもので、それとそのリストへの変更は
// 拒む（packFollowed）。
//
// ここにあるのは、今の画面の変更（library_changes.dart）が使う分だけ（計画5 のタスク6）。パックの作成・編集・
// 並べ替え・削除などはタスク8 で足す。

/// normalizeGroup と同じに残したレベル：前後の空白を落とし、空のものを除き、何も残らなければ null。古いアプリの
/// ファイルが持てた数より多いもの、maxLevel より長いものは拒む。
List<String>? trimLevels(List<String>? levels) {
  final kept = [
    for (final l in levels ?? const <String>[])
      if (jsTrim(l).isNotEmpty) jsTrim(l),
  ];
  if (kept.length > maxSavedLevels || kept.any((l) => l.length > maxLevel)) {
    throw const TypleError('invalidWorkspace');
  }
  return kept.isEmpty ? null : kept;
}

/// 保存が残すレベル（trimLevels）：1 つまで（tooManyLevels）。
List<String>? tidyLevels(List<String>? levels) {
  if ((levels ?? const <String>[]).where((l) => jsTrim(l).isNotEmpty).length >
      maxLevels) {
    throw const TypleError('tooManyLevels');
  }
  return trimLevels(levels);
}

void _requirePack(Library library, String packId) {
  if (!library.packs.any((p) => p.id == packId)) {
    throw const TypleError('packDeleted');
  }
}

void _refuseFollowed(Library library, String? packId) {
  if (packId == null) return;
  if (library.packs.firstWhereOrNull((p) => p.id == packId)?.isFollowed ==
      true) {
    throw const TypleError('packFollowed');
  }
}

/// どの変更もここで終わる：結果を直し、それでも保存できる形でなければ拒む。
Library settle(Library library) {
  final result = repairLibrary(library);
  validateLibrary(result);
  return result;
}

/// パックの中にリストを作る・直す。パックなし（[packId] が null）なら、リストは自分の名前のパックを持つ。リストの
/// 記録と苦手な単語の練習は保存されたまま。動かすと、入るパックの最後のリストのすぐあとに入る。
Library saveListInPack(
  Library library,
  WordList list, {
  required String? packId,
  required bool editing,
}) {
  if (packId != null) _requirePack(library, packId);
  final existing = library.lists.firstWhereOrNull((l) => l.id == list.id);
  if (editing && existing == null) throw const TypleError('listDeleted');
  _refuseFollowed(library, packId);
  if (editing) _refuseFollowed(library, existing!.packId);
  if (!editing && ownListCount(library) >= maxLists) {
    throw TypleError('listLimit', {'max': '$maxLists'});
  }
  final target = packId ?? _newPackId(library, list.id);
  validateList(
    list.copyWith(records: const []),
    others: packId == null
        ? const []
        : [
            for (final l in library.lists)
              if (l.packId == packId && l.id != list.id) l,
          ],
  );
  final base = editing
      ? existing!
      : WordList(
          id: list.id,
          name: list.name,
          words: const [],
          createdAt: list.createdAt,
        );
  final saved = withoutLabels(
    base.copyWith(
      name: jsTrim(list.name),
      words: list.words,
      writing: list.writing,
      levels: tidyLevels(list.levels),
      createdAt: existing?.createdAt ?? list.createdAt,
      packId: target,
    ),
  );
  final packs = packId == null
      ? [
          ...library.packs,
          WordPack(id: target, name: saved.name, createdAt: saved.createdAt),
        ]
      : library.packs;
  final others = [
    for (final l in library.lists)
      if (l.id != list.id) l,
  ];
  if (packId != null &&
      others.any(
        (l) =>
            l.packId == target && pathsOverlap(levelPath(l), levelPath(saved)),
      )) {
    throw const TypleError('levelsConflict');
  }
  if (!editing) {
    return settle(Library(packs: packs, lists: [...others, saved]));
  }
  if (existing!.packId == target) {
    return settle(
      Library(
        packs: packs,
        lists: [for (final l in library.lists) l.id == list.id ? saved : l],
      ),
    );
  }
  final last = others.lastIndexWhere((l) => l.packId == target);
  final end = last < 0 ? 0 : last + 1;
  return settle(
    Library(
      packs: packs,
      lists: [...others.sublist(0, end), saved, ...others.sublist(end)],
    ),
  );
}

String _newPackId(Library library, String listId) {
  final taken = {for (final p in library.packs) p.id};
  var id = 'pack-$listId';
  var n = 2;
  while (taken.contains(id)) {
    id = 'pack-$listId-$n';
    n += 1;
  }
  return id;
}

/// パックを、そのリストと記録ごと消す。フォローしているパックなら、フォローを外す。
Library deletePack(Library library, {required String packId}) {
  _requirePack(library, packId);
  return settle(
    Library(
      packs: [
        for (final p in library.packs)
          if (p.id != packId) p,
      ],
      lists: [
        for (final l in library.lists)
          if (l.packId != packId) l,
      ],
    ),
  );
}
