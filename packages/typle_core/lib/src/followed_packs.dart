import 'package:collection/collection.dart';

import 'dates.dart';
import 'models.dart';
import 'pack_editing.dart' show trimLevels;
import 'packs.dart';
import 'support.dart';
import 'word_lists.dart';

// ライブラリがフォローする公式パック（typle-r の src/lib/followedPacks.ts）。フォローしているパックは公式パックと
// 同じに保ち、そのリストは単語なしで保存して、読むときにカタログが単語を戻す。
//
// ここにあるのは、保存の形（Library）と移行・初めのライブラリが使う分だけ（計画5 のタスク6）。followIds・ownPacks・
// [followPack] の id を渡す形はタスク7 で足す。

bool isFollowed(WordPack pack) => pack.isFollowed;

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
/// 順で、それからライブラリをカタログにそろえる。リストの id は Web 版と同じく `<pack id>:<official list id>`。
///
/// 仮の形（計画5 のタスク6）：Swift はパックファイルを足す addPackFile を通す。タスク7・9 でそれに置き換える。
Library followPack(
  Library library, {
  List<OfficialPack>? official,
  required String catalogId,
  DateTime? now,
  String Function()? newId,
}) {
  final catalog = official ?? officialPacks();
  final entry = catalog.firstWhereOrNull((e) => e.catalogId == catalogId);
  if (entry == null) throw const TypleError('packDeleted');
  if (followedPackCount(library.packs) >= maxFollowedPacks) {
    throw TypleError('followLimit', {'max': '$maxFollowedPacks'});
  }
  final packId = (newId ?? randomId)();
  final createdAt = isoString(now ?? DateTime.now());
  final lists = <WordList>[];
  for (final item in entry.lists) {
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
        id: '$packId:${item.id}',
        name: jsTrim(item.name),
        words: item.words,
        createdAt: createdAt,
        levels: trimLevels(item.levels),
        packId: packId,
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
    id: packId,
    name: unique(names, jsTrim(entry.pack.name), limit: maxPackName),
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
