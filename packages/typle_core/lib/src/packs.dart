import 'dart:convert';

import 'package:collection/collection.dart';

import 'models.dart';
import 'resources/catalog_json.g.dart';
import 'support.dart';
import 'word_lists.dart';
import 'writing.dart' show WritingMark;

// 単語パック（typle-r の src/lib/wordPacks.ts）：どのリストも 1 つのパックに入り、パックは 1 つ以上のリストを持つ。
// リストはパックのラベル（group・category・tags）なしで保存し、viewLists が画面のためにそれを戻す。

const maxPackName = 200;
const maxPackDescription = 500;

const _deepEq = DeepCollectionEquality();
const _stringsEq = ListEquality<String>();

/// パックがもとにした公式パック。`followed` がないのは v0.98.0 より前の写しで、followOfficial が消す。
class PackOrigin {
  final String catalogId;
  final int version;
  final bool followed;

  const PackOrigin({
    required this.catalogId,
    required this.version,
    this.followed = true,
  });

  @override
  bool operator ==(Object other) =>
      other is PackOrigin &&
      other.catalogId == catalogId &&
      other.version == version &&
      other.followed == followed;

  @override
  int get hashCode => Object.hash(catalogId, version, followed);

  @override
  String toString() => 'PackOrigin($catalogId, $version, followed: $followed)';
}

const Object _unset = Object();

/// 保存された単語パック（WordPack）。Typle が知らない項目は [extra] に持ち、保存で落とさない。
class WordPack {
  final String id;
  final String name;
  final String? description;
  final String? category;
  final List<String>? tags;
  final PackOrigin? origin;
  final String createdAt;

  /// 知らない項目。値は JSON の形のまま（Swift の JSONValue は Dart の `Object?`）。
  final Map<String, Object?> extra;

  const WordPack({
    required this.id,
    required this.name,
    required this.createdAt,
    this.description,
    this.category,
    this.tags,
    this.origin,
    this.extra = const {},
  });

  static const _known = {
    'id',
    'name',
    'description',
    'category',
    'tags',
    'origin',
    'createdAt',
  };

  /// decodePacks：null で保存された description・tags と origin.followed は「なし」。ほかの型違いは
  /// [FormatException]。
  factory WordPack.fromJson(Map<String, Object?> json) {
    Never corrupted() => throw const FormatException('Invalid pack');
    String? optionalString(String key, {required bool nullable}) {
      if (!json.containsKey(key)) return null;
      final value = json[key];
      if (value == null && nullable) return null;
      if (value is String) return value;
      corrupted();
    }

    final id = json['id'];
    final name = json['name'];
    final createdAt = json['createdAt'];
    if (id is! String ||
        id.isEmpty ||
        name is! String ||
        createdAt is! String) {
      corrupted();
    }
    final List<String>? tags;
    final rawTags = json['tags'];
    if (rawTags == null) {
      tags = null;
    } else if (rawTags is List) {
      tags = [for (final tag in rawTags) tag is String ? tag : corrupted()];
    } else {
      corrupted();
    }
    final PackOrigin? origin;
    if (!json.containsKey('origin')) {
      origin = null;
    } else {
      final value = json['origin'];
      if (value is! Map) corrupted();
      final catalogId = value['catalogId'];
      final version = value['version'];
      if (catalogId is! String || version is! num) corrupted();
      final whole = integralOrNull(version);
      if (whole == null || whole.abs() >= 1e15) corrupted();
      final followed = value['followed'];
      if (followed != null && followed != true) corrupted();
      origin = PackOrigin(
        catalogId: catalogId,
        version: whole,
        followed: followed == true,
      );
    }
    return WordPack(
      id: id,
      name: name,
      createdAt: createdAt,
      description: optionalString('description', nullable: true),
      category: optionalString('category', nullable: false),
      tags: tags,
      origin: origin,
      extra: {
        for (final e in json.entries)
          if (!_known.contains(e.key)) e.key: e.value,
      },
    );
  }

  Map<String, Object?> toJson() => {
    ...extra,
    'id': id,
    'name': name,
    if (description != null) 'description': description,
    if (category != null) 'category': category,
    if (tags != null) 'tags': tags,
    if (origin != null)
      'origin': {
        'catalogId': origin!.catalogId,
        'version': origin!.version,
        if (origin!.followed) 'followed': true,
      },
    'createdAt': createdAt,
  };

  /// フォローしている公式パック。変えられるのはカタログだけ（src/lib/followedPacks.ts の isFollowed）。
  bool get isFollowed => origin?.followed == true;

  WordPack copyWith({
    String? id,
    String? name,
    Object? description = _unset,
    Object? category = _unset,
    Object? tags = _unset,
    Object? origin = _unset,
    String? createdAt,
    Map<String, Object?>? extra,
  }) => WordPack(
    id: id ?? this.id,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
    description: identical(description, _unset)
        ? this.description
        : description as String?,
    category: identical(category, _unset) ? this.category : category as String?,
    tags: identical(tags, _unset) ? this.tags : tags as List<String>?,
    origin: identical(origin, _unset) ? this.origin : origin as PackOrigin?,
    extra: extra ?? this.extra,
  );

  @override
  bool operator ==(Object other) =>
      other is WordPack &&
      other.id == id &&
      other.name == name &&
      other.description == description &&
      other.category == category &&
      _stringsEq.equals(other.tags, tags) &&
      other.origin == origin &&
      other.createdAt == createdAt &&
      _deepEq.equals(other.extra, extra);

  @override
  int get hashCode => Object.hash(
    id,
    name,
    description,
    category,
    tags == null ? null : _stringsEq.hash(tags!),
    origin,
    createdAt,
    _deepEq.hash(extra),
  );

  @override
  String toString() => 'WordPack(${jsonEncode(toJson())})';
}

/// 保存の形：リストは packId を持ち、group・category・tags を持たない。
class Library {
  final List<WordPack> packs;
  final List<WordList> lists;

  const Library({this.packs = const [], this.lists = const []});

  static const empty = Library();

  @override
  bool operator ==(Object other) =>
      other is Library &&
      const ListEquality<WordPack>().equals(other.packs, packs) &&
      const ListEquality<WordList>().equals(other.lists, lists);

  @override
  int get hashCode => Object.hash(
    const ListEquality<WordPack>().hash(packs),
    const ListEquality<WordList>().hash(lists),
  );

  @override
  String toString() =>
      'Library(packs: ${packs.map((p) => p.id).toList()}, lists: ${lists.map((l) => l.id).toList()})';
}

String nameKey(String name) => jsTrim(name).toLowerCase();

/// 練習の画面がパックのリストを選ぶレベル：レベル、なければ名前。
List<String> levelPath(WordList list) {
  final levels = list.levels;
  if (levels != null && levels.isNotEmpty) return levels;
  return [list.name];
}

/// 二つの経路が同じか、片方がもう片方の始まりか。そうなら一方のリストに届かない。
bool pathsOverlap(List<String> a, List<String> b) {
  final (short, long) = a.length <= b.length ? (a, b) : (b, a);
  for (var i = 0; i < short.length; i++) {
    if (short[i] != long[i]) return false;
  }
  return true;
}

/// 両端の空白と改行と「・」を落としたレベル。
String _bare(String level) {
  bool strip(int c) => c == 0x30FB || jsTrim(String.fromCharCode(c)).isEmpty;
  var start = 0;
  var end = level.length;
  while (start < end && strip(level.codeUnitAt(start))) {
    start++;
  }
  while (end > start && strip(level.codeUnitAt(end - 1))) {
    end--;
  }
  return level.substring(start, end);
}

String? _joinLevels(List<String> levels) {
  final joined = _bare(
    fit(
      levels.map(_bare).where((l) => l.isNotEmpty).join('・'),
      '',
      limit: maxLevel,
    ),
  );
  return joined.isEmpty ? null : joined;
}

/// collapseLevels：v0.97.0 より前のアプリが保存した複数のレベルを「・」でつないで 1 つにする。何も残らなければなし。
WordList collapseLevels(WordList list) {
  if ((list.levels?.length ?? 0) <= 1) return list;
  final joined = _joinLevels(list.levels!);
  return list.copyWith(levels: joined == null ? null : [joined]);
}

/// パックファイルのリストを取り込むときのレベル（trimLevels のあと collapseLevels）。なければ null。
String? importedLevel(List<String>? levels) {
  final kept = [
    for (final l in levels ?? const <String>[])
      if (jsTrim(l).isNotEmpty) jsTrim(l),
  ];
  return kept.length > 1 ? _joinLevels(kept) : kept.firstOrNull;
}

/// 古いアプリが重ねてしまったリストに届くようにする：同じパックの前のリストと経路が同じリストは、レベル（なければ
/// 名前）に（2）（3）…を付ける。複数のレベルは先に 1 つにする。
Library separateLevels(Library library) {
  final lists = library.lists.map(collapseLevels).toList();
  final names = <String, Set<String>>{};
  for (final list in lists) {
    names.putIfAbsent(list.packId ?? '', () => {}).add(nameKey(list.name));
  }
  final accepted = <String, List<List<String>>>{};
  final result = <WordList>[];
  for (final list in lists) {
    final packId = list.packId ?? '';
    final paths = accepted[packId] ?? const <List<String>>[];
    final hasLevels = (list.levels ?? const []).isNotEmpty;
    final base = levelPath(list);
    final path = List<String>.of(base);
    bool nameTaken() =>
        !hasLevels &&
        nameKey(path[0]) != nameKey(list.name) &&
        (names[packId] ?? const <String>{}).contains(nameKey(path[0]));
    var count = 2;
    while (paths.any((p) => pathsOverlap(p, path)) || nameTaken()) {
      path[0] = fit(
        base[0],
        '（$count）',
        limit: hasLevels ? maxLevel : maxListName,
      );
      count += 1;
    }
    accepted.putIfAbsent(packId, () => []).add(path);
    if (path[0] == base[0]) {
      result.add(list);
      continue;
    }
    if (hasLevels) {
      result.add(list.copyWith(levels: path));
    } else {
      names.putIfAbsent(packId, () => {}).add(nameKey(path[0]));
      result.add(list.copyWith(name: path[0]));
    }
  }
  return Library(packs: library.packs, lists: result);
}

/// パックのものであるラベルを除いたリスト。
WordList withoutLabels(WordList list) =>
    list.copyWith(group: null, category: null, tags: null);

/// グループのタグはパックが持てる数を超えることがある。初めのものを残す。
({String? category, List<String>? tags}) labelsOf({
  String? category,
  List<String>? tags,
}) {
  final labels = normalizeLabels(category: category, tags: tags);
  return (category: labels.category, tags: labels.tags?.take(maxTags).toList());
}

/// 古いアプリが保存したデータを、持ち方の規則に合わせる：どのリストも 1 つのパックに入り、空のパックはなく、
/// 名前は重ならない。
Library repairLibrary(Library library) {
  final packs = List<WordPack>.of(library.packs);
  final index = <String, int>{};
  for (final (position, pack) in packs.indexed) {
    index.putIfAbsent(pack.id, () => position);
  }
  // 正しいパックのないリストは、自分のパックを持つか、前の変換がそれのために作ったパックに入る。
  final placed = <WordList>[];
  for (final list in library.lists) {
    final packId = list.packId;
    if (packId != null && index.containsKey(packId)) {
      placed.add(list);
      continue;
    }
    final id = 'pack-${list.id}';
    if (!index.containsKey(id)) {
      packs.add(
        WordPack(id: id, name: jsTrim(list.name), createdAt: list.createdAt),
      );
      index[id] = packs.length - 1;
    }
    placed.add(list.copyWith(packId: id));
  }
  // 古いアプリがリストに残したラベルは、パックにラベルがないときだけパックへ移る。
  final lists = <WordList>[];
  for (final list in placed) {
    final position = index[list.packId!]!;
    final pack = packs[position];
    if ((pack.category ?? '').isEmpty && (pack.tags ?? const []).isEmpty) {
      final labels = normalizeLabels(category: list.category, tags: list.tags);
      var next = pack;
      if (labels.category != null) {
        next = next.copyWith(category: labels.category);
      }
      if (labels.tags != null) {
        next = next.copyWith(tags: labels.tags);
      }
      packs[position] = next;
    }
    lists.add(withoutLabels(list));
  }
  final used = {for (final l in lists) ?l.packId};
  final names = <String>{};
  final kept = [
    for (final pack in packs)
      if (used.contains(pack.id))
        pack.copyWith(
          name: unique(names, jsTrim(pack.name), limit: maxPackName),
        ),
  ];
  final listNames = <String, Set<String>>{};
  final named = [
    for (final list in lists)
      list.copyWith(
        name: unique(
          listNames.putIfAbsent(list.packId!, () => {}),
          jsTrim(list.name),
          limit: maxListName,
        ),
      ),
  ];
  return separateLevels(Library(packs: kept, lists: named));
}

/// 保存されたパックがないとき [packs] は null：どのリストも、パックのないリストと同じく自分のパックを持つ。
Library normalizeLibrary({
  required List<WordList> lists,
  List<WordPack>? packs,
}) => repairLibrary(Library(packs: packs ?? const [], lists: lists));

/// 保存の形でないライブラリ（invalidWorkspace）、レベルが 2 つ以上のリスト（tooManyLevels）、練習の画面で届かない
/// リスト（levelsConflict）を拒む。
void validateLibrary(Library library) {
  const invalid = TypleError('invalidWorkspace');
  final ids = <String>{};
  final names = <String>{};
  for (final pack in library.packs) {
    final name = nameKey(pack.name);
    if (pack.id.isEmpty ||
        ids.contains(pack.id) ||
        name.isEmpty ||
        pack.name.length > maxPackName ||
        names.contains(name) ||
        (pack.description?.length ?? 0) > maxPackDescription ||
        (pack.category?.length ?? 0) > maxCategory ||
        (pack.tags?.length ?? 0) > maxTags ||
        (pack.tags ?? const []).any((t) => t.length > maxTag)) {
      throw invalid;
    }
    ids.add(pack.id);
    names.add(name);
  }
  final listNames = <String, Set<String>>{};
  for (final list in library.lists) {
    final packId = list.packId ?? '';
    final name = nameKey(list.name);
    if (list.packId == null ||
        !ids.contains(packId) ||
        (listNames[packId] ?? const <String>{}).contains(name) ||
        list.group != null ||
        list.category != null ||
        list.tags != null) {
      throw invalid;
    }
    listNames.putIfAbsent(packId, () => {}).add(name);
  }
  if (ids.length != listNames.length) throw invalid;
  final paths = <String, List<List<String>>>{};
  for (final list in library.lists) {
    if ((list.levels?.length ?? 0) > maxLevels) {
      throw const TypleError('tooManyLevels');
    }
    final packId = list.packId!;
    if ((paths[packId] ?? const <List<String>>[]).any(
      (p) => pathsOverlap(p, levelPath(list)),
    )) {
      throw const TypleError('levelsConflict');
    }
    paths.putIfAbsent(packId, () => []).add(levelPath(list));
  }
}

/// 画面が見る形：どのリストもパックの category と tags を持ち、パックが 2 つ以上のリストを持つかリストがレベルを
/// 持つとき group（パックの名前）を持つ。
List<WordList> viewLists(Library library) {
  final byId = <String, WordPack>{};
  for (final pack in library.packs) {
    byId.putIfAbsent(pack.id, () => pack);
  }
  final counts = <String, int>{};
  for (final list in library.lists) {
    counts.update(list.packId ?? '', (c) => c + 1, ifAbsent: () => 1);
  }
  return [
    for (final list in library.lists)
      if (list.packId case final packId? when byId.containsKey(packId))
        _withPackLabels(list, byId[packId]!, counts[packId] ?? 0)
      else
        list,
  ];
}

WordList _withPackLabels(WordList list, WordPack pack, int count) {
  var next = list;
  if (count >= 2 || list.levels != null) next = next.copyWith(group: pack.name);
  final category = pack.category;
  if (category != null && category.isNotEmpty) {
    next = next.copyWith(category: category);
  }
  if (pack.tags != null) next = next.copyWith(tags: pack.tags);
  return next;
}

/// 画面が viewLists のリストにした変更を保存の形に戻す：ラベルがパックと違う最初のリストがパックのラベルを決め、
/// リストが 1 つのパックはそのリストの名前の変更に従う。
Library applyListChange(Library previous, List<WordList> lists) {
  final before = <String, WordList>{};
  for (final list in previous.lists) {
    before.putIfAbsent(list.id, () => list);
  }
  final packs = [
    for (final pack in previous.packs)
      _changedPack(pack, previous, lists, before),
  ];
  final known = {for (final p in packs) p.id};
  return repairLibrary(
    Library(
      packs: packs,
      lists: [
        for (final list in lists)
          if (list.packId != null && known.contains(list.packId))
            withoutLabels(list)
          else
            list,
      ],
    ),
  );
}

WordPack _changedPack(
  WordPack pack,
  Library previous,
  List<WordList> lists,
  Map<String, WordList> before,
) {
  final mine = lists.where((l) => l.packId == pack.id).toList();
  final was = labelsOf(category: pack.category, tags: pack.tags);
  var next = pack;
  for (final list in mine) {
    final changed = labelsOf(category: list.category, tags: list.tags);
    if (changed.category != was.category ||
        !_stringsEq.equals(changed.tags, was.tags)) {
      next = next.copyWith(category: changed.category, tags: changed.tags);
      break;
    }
  }
  final only = previous.lists.where((l) => l.packId == pack.id).toList();
  if (only.length == 1 && mine.length == 1 && mine[0].id == only[0].id) {
    final old = before[mine[0].id];
    if (old != null && nameKey(pack.name) == nameKey(old.name)) {
      next = next.copyWith(name: mine[0].name);
    }
  }
  return next;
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

/// unique（src/lib/workspaceDocument.ts）：wanted、または小文字がまだないものとして wanted（2）、wanted（3）… の
/// 最初。[taken] に足す。
String unique(Set<String> taken, String wanted, {required int limit}) {
  var value = wanted;
  var count = 2;
  while (taken.contains(value.toLowerCase())) {
    value = fit(wanted, '（$count）', limit: limit);
    count += 1;
  }
  taken.add(value.toLowerCase());
  return value;
}

/// fit（src/lib/workspaceDocument.ts）：name に suffix を続け、全体が limit UTF-16 コード単位に収まるよう name を
/// 切る。切ったあとの終わりの空白は落とし、2 単位の文字は割らない。
String fit(String name, String suffix, {int limit = maxPackName}) {
  var units = name.codeUnits;
  final keep = limit - suffix.length;
  if (units.length > keep) {
    units = units.sublist(0, keep < 0 ? 0 : keep);
    if (units.isNotEmpty && units.last >= 0xD800 && units.last <= 0xDBFF) {
      units = units.sublist(0, units.length - 1);
    }
    return String.fromCharCodes(units).trimRight() + suffix;
  }
  return name.trimRight() + suffix;
}
