import 'dart:convert';

import 'package:collection/collection.dart';

import 'dates.dart';
import 'models.dart';
import 'resources/catalog_json.g.dart';
import 'support.dart';
import 'word_lists.dart';
import 'writing.dart' show WritingMark;

// 単語パック（src/lib/wordPacks.ts）と、アカウントがフォローする公式パック（typle-r の src/lib/followedPacks.ts）。
// アプリが見せるのはアカウントのリストで、パックではない。パックは読んだままの形で持って（保存で変えない）、
// フォローしているパックのリストの単語をカタログから戻し、そのリストは単語なしで保存する（typle-r v2.1.0 から）。

const maxPackName = 200;

const _deepEq = DeepCollectionEquality();

/// 保存された単語パック。読むのは id・name・origin だけで、残り（Typle が知らない項目も）は保存されたまま持つ。
/// 値は JSON の形のまま（Swift の JSONValue は Dart の `Object?`）。
class WordPack {
  final Map<String, Object?> fields;

  WordPack._(this.fields);

  factory WordPack.fromJson(Map<String, Object?> json) {
    final fields = Map<String, Object?>.of(json);
    if (fields['id'] is! String ||
        (fields['id'] as String).isEmpty ||
        fields['name'] is! String ||
        fields['createdAt'] is! String) {
      throw const FormatException('A pack needs an id, a name and createdAt');
    }
    return WordPack._(fields);
  }

  /// アプリが作るパック。ラベルが空なら書き出さない。
  factory WordPack.create({
    required String id,
    required String name,
    required String createdAt,
    String? category,
    List<String>? tags,
    String? description,
    ({String catalogId, int version})? origin,
  }) {
    final pack = WordPack._({'id': id, 'name': name, 'createdAt': createdAt})
        .withLabels(category: category, tags: tags, description: description);
    if (origin == null) {
      return pack;
    }
    return WordPack._({
      ...pack.fields,
      'origin': {
        'catalogId': origin.catalogId,
        'version': origin.version,
        'followed': true,
      },
    });
  }

  String get id => fields['id'] as String;
  String get name => fields['name'] as String;

  /// フォローしている公式パックの id（isFollowed in src/lib/followedPacks.ts）。
  String? get followedCatalogId {
    final origin = fields['origin'];
    if (origin is Map && origin['followed'] == true) {
      final id = origin['catalogId'];
      return id is String ? id : null;
    }
    return null;
  }

  /// ラベルを置き直す。空のものは、Web 版の保存と同じく書き出さない。
  WordPack withLabels({
    String? category,
    List<String>? tags,
    String? description,
  }) {
    final next = Map<String, Object?>.of(fields);
    for (final key in ['description', 'category', 'tags']) {
      next.remove(key);
    }
    if (description != null && description.isNotEmpty) {
      next['description'] = description;
    }
    if (category != null && category.isNotEmpty) {
      next['category'] = category;
    }
    if (tags != null && tags.isNotEmpty) {
      next['tags'] = List<String>.of(tags);
    }
    return WordPack._(next);
  }

  Map<String, Object?> toJson() => Map<String, Object?>.of(fields);

  @override
  bool operator ==(Object other) =>
      other is WordPack && _deepEq.equals(other.fields, fields);

  @override
  int get hashCode => _deepEq.hash(fields);
}

/// カタログの公式パックの印（`OfficialPack.Pack`）。
class OfficialPackInfo {
  final String id;
  final String name;
  final String? description;
  final String? category;
  final List<String>? tags;
  final String createdAt;

  const OfficialPackInfo({
    required this.id,
    required this.name,
    this.description,
    this.category,
    this.tags,
    required this.createdAt,
  });

  factory OfficialPackInfo.fromJson(Map<String, Object?> json) =>
      OfficialPackInfo(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        category: json['category'] as String?,
        tags: (json['tags'] as List?)?.cast<String>(),
        createdAt: json['createdAt'] as String,
      );
}

/// カタログの公式リスト（`OfficialPack.List`）。記録は持たない。
class OfficialPackList {
  final String id;
  final String name;
  final List<String>? levels;

  /// 手書きで練習してよい公式リストにある（typle-r v2.40.0 から）。
  final WritingMark? writing;
  final List<Word> words;
  final String createdAt;

  const OfficialPackList({
    required this.id,
    required this.name,
    this.levels,
    this.writing,
    required this.words,
    required this.createdAt,
  });

  factory OfficialPackList.fromJson(Map<String, Object?> json) =>
      OfficialPackList(
        id: json['id'] as String,
        name: json['name'] as String,
        levels: (json['levels'] as List?)?.cast<String>(),
        writing: json['writing'] == null
            ? null
            : WritingMark.fromJson(
                (json['writing'] as Map).cast<String, Object?>(),
              ),
        words: [
          for (final w in json['words'] as List)
            Word.fromJson((w as Map).cast<String, Object?>()),
        ],
        createdAt: json['createdAt'] as String,
      );
}

/// カタログが持つ公式パック（src/lib/packs/catalog.ts の officialPacks）。
class OfficialPack {
  final String catalogId;
  final int version;
  final OfficialPackInfo pack;
  final List<OfficialPackList> lists;

  const OfficialPack({
    required this.catalogId,
    required this.version,
    required this.pack,
    required this.lists,
  });

  factory OfficialPack.fromJson(Map<String, Object?> json) => OfficialPack(
    catalogId: json['catalogId'] as String,
    version: (json['version'] as num).toInt(),
    pack: OfficialPackInfo.fromJson(
      (json['pack'] as Map).cast<String, Object?>(),
    ),
    lists: [
      for (final l in json['lists'] as List)
        OfficialPackList.fromJson((l as Map).cast<String, Object?>()),
    ],
  );
}

// catalog.json は typle-r の src/lib/packs から scripts/catalog.cjs が作った。最初に使うときに一度だけ読む。
final List<OfficialPack> _catalog = [
  for (final e in jsonDecode(catalogJson) as List)
    OfficialPack.fromJson((e as Map).cast<String, Object?>()),
];

List<OfficialPack> officialPacks() => _catalog;

/// アカウントのパックとリストをカタログにそろえる（Web 版・Go のバックエンドが読むときの followOfficial）。
/// 続けて当てても変わらない。
/// 1. v0.98.0 より前のコピーは、そのリストと記録ごと消す：origin があってフォローでないパックと、
///    origin がなくて id がカタログの id のパック。
/// 2. フォローしているパックは公式パックと同じにする（カタログになければ消す）。id・name・createdAt と、
///    残すリストの記録は残す。そのリストは、パックの最初のリストの場所に入る。
({List<WordPack> packs, List<WordList> lists}) followOfficial({
  required List<WordPack> packs,
  required List<WordList> lists,
  List<OfficialPack>? official,
}) {
  final entries = <String, OfficialPack>{};
  for (final e in official ?? officialPacks()) {
    entries.putIfAbsent(e.catalogId, () => e);
  }
  final kept = <WordPack>[];
  for (var pack in packs) {
    if (pack.fields.containsKey('origin')) {
      final catalogId = pack.followedCatalogId;
      final entry = catalogId == null ? null : entries[catalogId];
      if (entry == null) {
        continue;
      }
      pack = pack.withLabels(
        category: entry.pack.category,
        tags: entry.pack.tags,
        description: entry.pack.description,
      );
    } else if (entries[pack.id] != null) {
      continue;
    }
    kept.add(pack);
  }
  final synced = <String, List<WordList>>{};
  for (final pack in kept) {
    final catalogId = pack.followedCatalogId;
    final entry = catalogId == null ? null : entries[catalogId];
    if (entry == null) {
      continue;
    }
    final mine = lists.where((l) => l.packId == pack.id).toList();
    synced[pack.id] = [
      for (final item in entry.lists)
        // id は公式リストの id から作る。アプリと Web 版が同じリストを作るように。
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
              levels: (item.levels ?? []).isEmpty ? null : item.levels,
              writing: item.writing,
              words: item.words,
            ),
    ];
  }
  final byId = <String, WordPack>{};
  for (final p in kept) {
    byId.putIfAbsent(p.id, () => p);
  }
  final placed = <String>{};
  final result = <WordList>[];
  for (final list in lists) {
    final packId = list.packId;
    final pack = packId == null ? null : byId[packId];
    if (pack == null) {
      continue;
    }
    final items = synced[pack.id];
    if (items == null) {
      if (pack.followedCatalogId == null) {
        result.add(list);
      }
      continue;
    }
    if (placed.contains(pack.id)) {
      continue;
    }
    placed.add(pack.id);
    result.addAll(items);
  }
  return (packs: kept, lists: result);
}

/// 何も保存していないアカウントの初めの内容：公式パックを全部、カタログの順にフォローする。新しいアカウントの
/// interests は全部を選ぶ（DEFAULT_INTERESTS）。最初の保存がこれを残す。
({List<WordPack> packs, List<WordList> lists}) startingLibrary({
  DateTime? now,
  String Function()? newId,
}) {
  final created = isoString(now ?? DateTime.now());
  final make = newId ?? randomId;
  final packs = <WordPack>[];
  final lists = <WordList>[];
  for (final entry in officialPacks()) {
    final id = make();
    packs.add(
      WordPack.create(
        id: id,
        name: entry.pack.name,
        createdAt: created,
        category: entry.pack.category,
        tags: entry.pack.tags,
        description: entry.pack.description,
        origin: (catalogId: entry.catalogId, version: entry.version),
      ),
    );
    for (final item in entry.lists) {
      lists.add(
        WordList(
          id: '$id:${item.id}',
          name: item.name,
          words: item.words,
          createdAt: created,
          levels: (item.levels ?? []).isEmpty ? null : item.levels,
          packId: id,
          origin: ListOrigin(listId: item.id),
          writing: item.writing,
        ),
      );
    }
  }
  return (packs: packs, lists: lists);
}

/// 保存で一緒に送るパックとリスト。validateLibrary（src/lib/wordPacks.ts）が受け取る形：どのリストもどれかのパックに
/// 入り、どのパックもリストを持つ。アプリが作った（コピーした）リストには、その名前のパックを一つ作る。Web 版が
/// 作るのと同じで、リストに残っていたラベルはそのパックに移る（repairLibrary も同じ）。
/// フォローしているパックのリストは、カタログが持つ単語なしで送る。
({List<WordPack> packs, List<WordList> lists}) libraryToSave({
  required List<WordPack> packs,
  required List<WordList> lists,
}) {
  final all = List<WordPack>.of(packs);
  final ids = {for (final p in all) p.id};
  final names = {for (final p in all) jsTrim(p.name).toLowerCase()};
  final followed = {
    for (final p in all)
      if (p.followedCatalogId != null) p.id,
  };
  final saved = <WordList>[];
  for (var list in lists) {
    final packId = list.packId;
    if (packId == null || !ids.contains(packId)) {
      final id = ids.contains('pack-${list.id}')
          ? randomId()
          : 'pack-${list.id}';
      final labels = normalizeLabels(category: list.category, tags: list.tags);
      all.add(
        WordPack.create(
          id: id,
          name: _unique(names, jsTrim(list.name), limit: maxPackName),
          createdAt: list.createdAt,
          category: labels.category,
          tags: labels.tags?.take(maxTags).toList(),
        ),
      );
      ids.add(id);
      list = list.copyWith(packId: id);
    }
    list = list.copyWith(group: null, category: null, tags: null);
    if (followed.contains(list.packId!) && list.origin != null) {
      list = list.copyWith(words: const []);
    }
    saved.add(list);
  }
  final used = {
    for (final l in saved)
      if (l.packId != null) l.packId!,
  };
  return (
    packs: [
      for (final p in all)
        if (used.contains(p.id)) p,
    ],
    lists: saved,
  );
}

/// unique（src/lib/workspaceDocument.ts）：wanted、または小文字がまだないものとして wanted（2）、wanted（3）… の
/// 最初。
String _unique(Set<String> taken, String wanted, {required int limit}) {
  var value = wanted;
  var count = 2;
  while (taken.contains(value.toLowerCase())) {
    value = _fit(wanted, '（$count）', limit: limit);
    count += 1;
  }
  taken.add(value.toLowerCase());
  return value;
}

/// fit（src/lib/workspaceDocument.ts）：name に suffix を続け、全体が limit UTF-16 コード単位に収まるよう name を
/// 切る。切ったあとの終わりの空白は落とし、2 単位の文字は割らない。
String _fit(String name, String suffix, {required int limit}) {
  var units = name.codeUnits;
  final keep = limit - suffix.length;
  if (units.length > keep) {
    units = units.sublist(0, keep < 0 ? 0 : keep);
    if (units.isNotEmpty && units.last >= 0xD800 && units.last <= 0xDBFF) {
      units = units.sublist(0, units.length - 1);
    }
  }
  return String.fromCharCodes(units).trimRight() + suffix;
}
