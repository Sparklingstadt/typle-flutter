import 'package:collection/collection.dart';

import 'dates.dart';
import 'models.dart';
import 'pack_editing.dart' show trimLevels;
import 'pack_file.dart';
import 'packs.dart';
import 'support.dart';
import 'word_lists.dart';

// ライブラリがフォローする公式パック（typle-r の src/lib/followedPacks.ts）。フォローしているパックは公式パックと
// 同じに保ち、そのリストは単語なしで保存して、読むときにカタログが単語を戻す。

bool isFollowed(WordPack pack) => pack.isFollowed;

/// リストを入れられるパック：フォローしていないもの。
List<WordPack> ownPacks(List<WordPack> packs) => [
  for (final p in packs)
    if (!p.isFollowed) p,
];

/// 保存する形のリスト：フォローしているパックのリストは単語なしで、`followOfficial` が戻す。
Library withoutFollowedWords(Library library) {
  final followed = {
    for (final p in library.packs)
      if (p.isFollowed) p.id,
  };
  return Library(
    packs: library.packs,
    lists: [
      for (final list in library.lists)
        if (list.packId != null &&
            followed.contains(list.packId) &&
            list.origin != null)
          list.copyWith(words: const [])
        else
          list,
    ],
  );
}

/// 保存から読んだライブラリをカタログにそろえる（2 段）。続けて当てても変わらない。
/// 1. v0.98.0 より前の写しを、リストと記録ごと消す：origin があってフォローでないパックと、origin がなくて id が
///    カタログの id のパック。
/// 2. フォローしているパックを公式パックと同じにする（カタログになければ消す）。id・name・createdAt と、残すリストの
///    記録は残す。そのリストは、パックの最初のリストの場所に入る。
Library followOfficial(Library library, {List<OfficialPack>? official}) {
  final catalog = <String, OfficialPack>{};
  for (final entry in official ?? officialPacks()) {
    catalog.putIfAbsent(entry.catalogId, () => entry);
  }
  final kept = library.packs.where((pack) {
    final origin = pack.origin;
    if (origin != null) {
      return origin.followed && catalog.containsKey(origin.catalogId);
    }
    return !catalog.containsKey(pack.id);
  });
  final packs = <WordPack>[];
  final synced = <String, List<WordList>>{};
  for (var pack in kept) {
    final entry = pack.isFollowed ? catalog[pack.origin!.catalogId] : null;
    if (entry == null) {
      packs.add(pack);
      continue;
    }
    String? nonEmpty(String? value) =>
        value != null && value.isNotEmpty ? value : null;
    final tags = entry.pack.tags;
    pack = pack.copyWith(
      description: nonEmpty(entry.pack.description),
      category: nonEmpty(entry.pack.category),
      tags: tags != null && tags.isNotEmpty ? tags : null,
    );
    packs.add(pack);
    final mine = library.lists.where((l) => l.packId == pack.id).toList();
    synced[pack.id] = [
      for (final item in entry.lists)
        (mine.firstWhereOrNull((l) => l.origin?.listId == item.id) ??
                WordList(
                  id: '${pack.id}:${item.id}',
                  name: item.name,
                  words: const [],
                  createdAt: item.createdAt,
                  packId: pack.id,
                  origin: ListOrigin(listId: item.id),
                ))
            .copyWith(
              name: item.name,
              levels: (item.levels ?? const []).isEmpty ? null : item.levels,
              writing: item.writing,
              words: item.words,
            ),
    ];
  }
  final byId = <String>{for (final p in packs) p.id};
  final placed = <String>{};
  final lists = <WordList>[];
  for (final list in library.lists) {
    final packId = list.packId;
    if (packId == null || !byId.contains(packId)) continue;
    final items = synced[packId];
    if (items == null) {
      lists.add(list);
      continue;
    }
    if (placed.add(packId)) lists.addAll(items);
  }
  return Library(packs: packs, lists: lists);
}

/// 公式パックをフォローする：フォローしたパックとして終わりに足し（名前が重なれば（2）（3）…）、リストは公式の
/// 順で、それからライブラリをカタログにそろえる。リストの id は [ids]。渡さなければ、新しいパックの id（[newId]）で
/// followIds が作る Web 版と同じ `<pack id>:<official list id>`。
///
/// Swift は公式パックをパックファイルにして addPackFile で足す。パックファイルはタスク9 なので、ここでは addPackFile
/// の検査と作り方のうち公式パックに要るもの（リストがあること・名前・リストの id の数・フォローの上限・リストの検証・
/// レベルの整理）を書いた。カタログの大きさの検査（checkSizes）は、公式パックは超えないので書いていない。
Library followPack(
  Library library, {
  List<OfficialPack>? official,
  required String catalogId,
  NewPackIds? ids,
  DateTime? now,
  String Function()? newId,
}) {
  final catalog = official ?? officialPacks();
  final entry = catalog.firstWhereOrNull((e) => e.catalogId == catalogId);
  if (entry == null) throw const TypleError('packDeleted');
  final given = ids ?? followIds(entry, packId: (newId ?? randomId)());
  if (entry.lists.isEmpty) throw const TypleError('packFileUnreadable');
  if (given.lists.length != entry.lists.length) {
    throw const TypleError('invalidWorkspace');
  }
  final wanted = jsTrim(entry.pack.name);
  if (wanted.isEmpty) throw const TypleError('packNameRequired');
  if (followedPackCount(library.packs) >= maxFollowedPacks) {
    throw TypleError('followLimit', {'max': '$maxFollowedPacks'});
  }
  final createdAt = isoString(now ?? DateTime.now());
  final lists = <WordList>[];
  for (final (n, item) in entry.lists.indexed) {
    validateList(
      WordList(
        id: '',
        name: item.name,
        words: item.words,
        createdAt: createdAt,
      ),
      others: lists,
    );
    lists.add(
      WordList(
        id: given.lists[n],
        name: jsTrim(item.name),
        words: item.words,
        createdAt: createdAt,
        levels: trimLevels(item.levels),
        packId: given.pack,
        writing: item.writing,
      ),
    );
  }
  final names = {for (final p in library.packs) nameKey(p.name)};
  final description = jsTrim(entry.pack.description ?? '');
  final labels = normalizeLabels(
    category: entry.pack.category,
    tags: entry.pack.tags,
  );
  final pack = WordPack(
    id: given.pack,
    name: unique(names, wanted, limit: maxPackName),
    createdAt: createdAt,
    description: description.isEmpty ? null : description,
    category: labels.category,
    tags: labels.tags,
    origin: PackOrigin(
      catalogId: entry.catalogId,
      version: entry.version,
      followed: true,
    ),
  );
  // 新しいリストは終わりに、ファイルの順に。それぞれ公式のリストに結ぶ。
  final added = separateLevels(Library(lists: lists)).lists;
  return followOfficial(
    Library(
      packs: [...library.packs, pack],
      lists: [
        ...library.lists,
        for (final (n, list) in added.indexed)
          list.copyWith(origin: ListOrigin(listId: entry.lists[n].id)),
      ],
    ),
    official: catalog,
  );
}

/// フォローするパックの id：新しいパックの id と、リストの `<pack id>:<official list id>`（あとでカタログが足す
/// リストに followOfficial が付ける id と同じ）。
NewPackIds followIds(OfficialPack entry, {String? packId}) {
  final id = packId ?? randomId();
  return NewPackIds(
    pack: id,
    lists: [for (final l in entry.lists) '$id:${l.id}'],
  );
}
