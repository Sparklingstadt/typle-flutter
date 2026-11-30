import 'package:collection/collection.dart';

import 'dates.dart';
import 'models.dart';
import 'packs.dart';
import 'support.dart';
import 'word_lists.dart';

// パックとその中のリストの変更（typle-r の src/lib/packEditing.ts）。どの変更も `settle` で終わる：結果を直し、
// それでも保存できる形でなければ拒む。フォローしている公式パックはカタログのもので、それとそのリストへの変更は
// 拒む（packFollowed）。

/// その id のパックが、リストをちょうど 1 つ持つなら、そのパック。そのリストを動かすか消すと、パックも消える。
WordPack? loneListPack(Library library, String? packId) {
  if (packId == null ||
      library.lists.where((l) => l.packId == packId).length != 1) {
    return null;
  }
  return library.packs.firstWhereOrNull((p) => p.id == packId);
}

/// 保存する形のリストのライブラリ：画面のリストはパックのラベルを持つが、それは保存しない。
Library storedLibrary(Library library) => Library(
  packs: library.packs,
  lists: [for (final l in library.lists) withoutLabels(l)],
);

/// 画面が編集するパックの項目。
class PackInput {
  final String name;
  final String? description;
  final String? category;
  final List<String>? tags;

  const PackInput({
    required this.name,
    this.description,
    this.category,
    this.tags,
  });

  @override
  bool operator ==(Object other) =>
      other is PackInput &&
      other.name == name &&
      other.description == description &&
      other.category == category &&
      const ListEquality<String>().equals(other.tags, tags);

  @override
  int get hashCode => Object.hash(
    name,
    description,
    category,
    tags == null ? null : Object.hashAll(tags!),
  );

  @override
  String toString() =>
      'PackInput(name: $name, description: $description, category: $category, tags: $tags)';
}

PackInput packFieldsOf(WordPack? pack) => PackInput(
  name: pack?.name ?? '',
  description: pack?.description ?? '',
  category: pack?.category ?? '',
  tags: pack?.tags ?? const [],
);

/// パックを編集している間に、ほかの画面がそのリストを足したり消したりすることがある：順番は、まだある id を
/// 残し、そのあとに新しいリストを置く。
List<String> reconcileOrder(List<String> order, List<WordList> lists) {
  final ids = {for (final l in lists) l.id};
  final kept = [
    for (final id in order)
      if (ids.contains(id)) id,
  ];
  return [
    ...kept,
    for (final l in lists)
      if (!kept.contains(l.id)) l.id,
  ];
}

/// 自分の名前かパックの名前が [query] に合うリスト（大文字小文字を見ない）。リストのパックが [lists] のほかの
/// リストも持つなら、`inPack` にパックの名前を入れる。そのリストを選ぶと、そのパックから出るので。
List<({WordList list, String? inPack})> packListChoices(
  List<WordList> lists,
  List<WordPack> packs, {
  required String query,
}) {
  final packName = <String, String>{};
  for (final p in packs) {
    packName.putIfAbsent(p.id, () => p.name);
  }
  final sizes = <String, int>{};
  for (final l in lists) {
    sizes.update(l.packId ?? '', (n) => n + 1, ifAbsent: () => 1);
  }
  final needle = jsTrim(query).toLowerCase();
  return [
    for (final l in lists)
      if (needle.isEmpty ||
          l.name.toLowerCase().contains(needle) ||
          (packName[l.packId ?? '']?.toLowerCase().contains(needle) ?? false))
        (
          list: l,
          inPack: (sizes[l.packId ?? ''] ?? 0) >= 2
              ? packName[l.packId ?? '']
              : null,
        ),
  ];
}

/// 画面の項目から保存するパック：前後の空白を落とし、空の説明とラベルは持たない。
PackInput _packFields(Library library, PackInput fields, {String? selfId}) {
  final name = jsTrim(fields.name);
  if (name.isEmpty) throw const TypleError('packNameRequired');
  if (library.packs.any(
    (p) => p.id != selfId && nameKey(p.name) == nameKey(name),
  )) {
    throw const TypleError('packNameDuplicate');
  }
  final description = fields.description == null
      ? null
      : jsTrim(fields.description!);
  final labels = normalizeLabels(category: fields.category, tags: fields.tags);
  return PackInput(
    name: name,
    description: description?.isNotEmpty == true ? description : null,
    category: labels.category,
    tags: labels.tags,
  );
}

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

/// 保存済みのリストからパックを作る。リストは渡した順にそこへ動く（パックは最後に足す）。リストが出たパックは
/// ほかのリストを残し、何も残らなければ消える。
Library createPackFromLists(
  Library library,
  PackInput fields, {
  required List<String> listIds,
  required String packId,
  DateTime? now,
}) {
  final saved = _packFields(library, fields);
  final ids = <String>[];
  for (final id in listIds) {
    if (!ids.contains(id)) ids.add(id);
  }
  if (ids.isEmpty) throw const TypleError('packListsRequired');
  final moved = [for (final id in ids) _movable(library, id)];
  for (final (index, list) in moved.indexed) {
    final before = moved.sublist(0, index);
    validateList(list, others: before);
    if (before.any((b) => pathsOverlap(levelPath(b), levelPath(list)))) {
      throw const TypleError('levelsConflict');
    }
  }
  final pack = WordPack(
    id: packId,
    name: saved.name,
    createdAt: isoString(now ?? DateTime.now()),
    description: saved.description,
    category: saved.category,
    tags: saved.tags,
  );
  return settle(
    Library(
      packs: [...library.packs, pack],
      lists: [
        for (final l in library.lists)
          if (!ids.contains(l.id)) l,
        for (final l in moved) l.copyWith(packId: packId),
      ],
    ),
  );
}

WordList _movable(Library library, String id) {
  final list = library.lists.firstWhereOrNull((l) => l.id == id);
  if (list == null) throw const TypleError('listDeleted');
  _refuseFollowed(library, list.packId);
  return list;
}

Library updatePack(
  Library library,
  PackInput fields, {
  required String packId,
}) {
  _requirePack(library, packId);
  _refuseFollowed(library, packId);
  final saved = _packFields(library, fields, selfId: packId);
  return settle(
    Library(
      packs: [
        for (final p in library.packs)
          p.id == packId
              ? p.copyWith(
                  name: saved.name,
                  description: saved.description,
                  category: saved.category,
                  tags: saved.tags,
                )
              : p,
      ],
      lists: library.lists,
    ),
  );
}

/// [listIds] はパックのリストの新しい順番。古いこともある：パックにない id は捨て、渡されなかったパックのリストは
/// 渡されたもののあとに、保存された順で残す。
Library reorderPackLists(
  Library library,
  List<String> listIds, {
  required String packId,
}) {
  _requirePack(library, packId);
  _refuseFollowed(library, packId);
  final mine = [
    for (final l in library.lists)
      if (l.packId == packId) l,
  ];
  final byId = <String, WordList>{};
  for (final l in mine) {
    byId.putIfAbsent(l.id, () => l);
  }
  final given = <String>[];
  for (final id in listIds) {
    if (byId.containsKey(id) && !given.contains(id)) given.add(id);
  }
  final order = [
    ...given,
    for (final l in mine)
      if (!given.contains(l.id)) l.id,
  ];
  var next = 0;
  return settle(
    Library(
      packs: library.packs,
      lists: [
        for (final l in library.lists)
          l.packId == packId ? byId[order[next++]]! : l,
      ],
    ),
  );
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
