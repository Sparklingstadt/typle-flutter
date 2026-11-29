import 'dart:convert';

import 'package:collection/collection.dart';

import 'dates.dart';
import 'models.dart';
import 'pack_editing.dart' show settle, trimLevels;
import 'packs.dart';
import 'support.dart';
import 'word_lists.dart';
import 'writing.dart';

// パックをファイルにしたもの（`<パック名>.typle-pack.json`、typle-r の src/lib/packFile.ts、Swift の PackFile.swift）。
// ほかの人に渡すためのもので、記録・id・日付・origin は持たない。

const _stringsEq = ListEquality<String>();
const _wordsEq = ListEquality<Word>();

/// ファイルのパックの項目（Swift の `PackFile.Pack`）。
class PackFileInfo {
  final String name;
  final String? description;
  final String? category;
  final List<String>? tags;

  const PackFileInfo({
    required this.name,
    this.description,
    this.category,
    this.tags,
  });

  @override
  bool operator ==(Object other) =>
      other is PackFileInfo &&
      other.name == name &&
      other.description == description &&
      other.category == category &&
      _stringsEq.equals(other.tags, tags);

  @override
  int get hashCode => Object.hash(
    name,
    description,
    category,
    tags == null ? null : _stringsEq.hash(tags),
  );

  @override
  String toString() =>
      'PackFileInfo(name: $name, description: $description, category: $category, tags: $tags)';
}

/// ファイルのリスト（Swift の `PackFile.List`）。
class PackFileList {
  final String name;
  final List<String>? levels;
  final WritingMark? writing;
  final List<Word> words;

  const PackFileList({
    required this.name,
    this.levels,
    this.writing,
    required this.words,
  });

  @override
  bool operator ==(Object other) =>
      other is PackFileList &&
      other.name == name &&
      _stringsEq.equals(other.levels, levels) &&
      other.writing == writing &&
      _wordsEq.equals(other.words, words);

  @override
  int get hashCode => Object.hash(
    name,
    levels == null ? null : _stringsEq.hash(levels),
    writing,
    _wordsEq.hash(words),
  );

  @override
  String toString() =>
      'PackFileList(name: $name, levels: $levels, writing: $writing, words: $words)';
}

class PackFile {
  final PackFileInfo pack;
  final List<PackFileList> lists;

  const PackFile({required this.pack, required this.lists});

  @override
  bool operator ==(Object other) =>
      other is PackFile &&
      other.pack == pack &&
      const ListEquality<PackFileList>().equals(other.lists, lists);

  @override
  int get hashCode =>
      Object.hash(pack, const ListEquality<PackFileList>().hash(lists));

  @override
  String toString() => 'PackFile(pack: $pack, lists: $lists)';
}

/// 新しいパックと、そのリストの id。リストごとに順に 1 つずつ。
class NewPackIds {
  final String pack;
  final List<String> lists;

  const NewPackIds({required this.pack, required this.lists});

  /// [count] 個のリストのパックの、新しいランダムな id。
  factory NewPackIds.random(int count) => NewPackIds(
    pack: randomId(),
    lists: [for (var n = 0; n < count; n++) randomId()],
  );

  @override
  bool operator ==(Object other) =>
      other is NewPackIds &&
      other.pack == pack &&
      _stringsEq.equals(other.lists, lists);

  @override
  int get hashCode => Object.hash(pack, _stringsEq.hash(lists));

  @override
  String toString() => 'NewPackIds(pack: $pack, lists: $lists)';
}

const _packFileFormat = 'typle-pack';

WordPack _findPack(Library library, String packId) =>
    library.packs.firstWhereOrNull((p) => p.id == packId) ??
    (throw const TypleError('packDeleted'));

String? _nonEmpty(String? value) =>
    value != null && value.isNotEmpty ? value : null;

List<String>? _nonEmptyList(List<String>? value) =>
    value != null && value.isNotEmpty ? value : null;

/// ライブラリのパックをファイルの形に。空の項目は書かない。
PackFile packFileOf(Library library, {required String packId}) {
  final pack = _findPack(library, packId);
  return PackFile(
    pack: PackFileInfo(
      name: pack.name,
      description: _nonEmpty(pack.description),
      category: _nonEmpty(pack.category),
      tags: _nonEmptyList(pack.tags),
    ),
    lists: [
      for (final list in library.lists)
        if (list.packId == packId)
          PackFileList(
            name: list.name,
            levels: _nonEmptyList(list.levels),
            writing: list.writing,
            words: list.words,
          ),
    ],
  );
}

// キーの順を決めた JSON を、JSON.stringify(value, null, 2) と同じに書く。値は String・int・List・キーの順の
// レコードの List（`(String, Object)`）。

String _write(Object value, [String indent = '']) {
  final inner = '$indent  ';
  return switch (value) {
    String s => _quoted(s),
    int n => '$n',
    List<(String, Object)> fields =>
      fields.isEmpty
          ? '{}'
          : '{\n${fields.map((f) => '$inner${_quoted(f.$1)}: ${_write(f.$2, inner)}').join(',\n')}\n$indent}',
    List<Object> items =>
      items.isEmpty
          ? '[]'
          : '[\n${items.map((i) => '$inner${_write(i, inner)}').join(',\n')}\n$indent]',
    _ => throw ArgumentError.value(value),
  };
}

/// JSON.stringify と同じ（ES2019 の well-formed）：対になっていないサロゲートは `\udXXX` で書く。
String _quoted(String value) {
  final out = StringBuffer('"');
  final units = value.codeUnits;
  bool isHigh(int u) => u >= 0xD800 && u <= 0xDBFF;
  bool isLow(int u) => u >= 0xDC00 && u <= 0xDFFF;
  for (var i = 0; i < units.length; i++) {
    final unit = units[i];
    if (isHigh(unit) && i + 1 < units.length && isLow(units[i + 1])) {
      out
        ..writeCharCode(unit)
        ..writeCharCode(units[++i]);
      continue;
    }
    if (isHigh(unit) || isLow(unit)) {
      out.write('\\u${unit.toRadixString(16)}');
      continue;
    }
    switch (unit) {
      case 0x22:
        out.write(r'\"');
      case 0x5C:
        out.write(r'\\');
      case 0x08:
        out.write(r'\b');
      case 0x0C:
        out.write(r'\f');
      case 0x0A:
        out.write(r'\n');
      case 0x0D:
        out.write(r'\r');
      case 0x09:
        out.write(r'\t');
      default:
        if (unit < 0x20) {
          out.write('\\u${unit.toRadixString(16).padLeft(4, '0')}');
        } else {
          out.writeCharCode(unit);
        }
    }
  }
  out.write('"');
  return out.toString();
}

/// ファイルの文字列：キーは PackFile の順、2 スペースの字下げ、末尾に改行。Web 版が書くのとバイトまで同じ。
String encodePackFile(Library library, {required String packId}) {
  final file = packFileOf(library, packId: packId);
  final pack = <(String, Object)>[
    ('name', file.pack.name),
    if (file.pack.description case final d?) ('description', d),
    if (file.pack.category case final c?) ('category', c),
    if (file.pack.tags case final t?) ('tags', <Object>[...t]),
  ];
  final lists = <Object>[
    for (final list in file.lists)
      <(String, Object)>[
        ('name', list.name),
        if (list.levels case final l?) ('levels', <Object>[...l]),
        if (list.writing case final w?)
          ('writing', <(String, Object)>[('language', w.language.value)]),
        (
          'words',
          <Object>[
            for (final word in list.words)
              <(String, Object)>[
                ('display', word.display),
                ('input', word.input),
                ('annotation', word.annotation),
                if (word.inputType case final t?) ('input_type', t),
              ],
          ],
        ),
      ],
  ];
  final root = <(String, Object)>[
    ('format', _packFileFormat),
    ('version', 1),
    ('pack', pack),
    ('lists', lists),
  ];
  return '${_write(root)}\n';
}

const _inputTypes = {'command', 'code', 'word'};

/// ファイルの文字列を読む。ここでは形だけを確かめ、保存の規則は取り込むときに確かめる。知らない項目は捨てる。
/// パックは空にできないので、リストのないファイルは読めない。
PackFile decodePackFile(String text) {
  const unreadable = TypleError('packFileUnreadable');
  final Object? root;
  try {
    root = jsonDecode(text);
  } on FormatException {
    throw unreadable;
  }
  if (root is! Map ||
      root['format'] != _packFileFormat ||
      root['version'] is! num ||
      root['version'] != 1) {
    throw unreadable;
  }
  final packValue = root['pack'];
  final listValues = root['lists'];
  if (packValue is! Map || listValues is! List || listValues.isEmpty) {
    throw unreadable;
  }
  // 省ける項目は、ないか null。
  String? optionalString(Object? value) => switch (value) {
    null => null,
    String text => text,
    _ => throw unreadable,
  };
  List<String>? optionalStrings(Object? value) => switch (value) {
    null => null,
    List<Object?> items => [
      for (final item in items) item is String ? item : throw unreadable,
    ],
    _ => throw unreadable,
  };
  final name = packValue['name'];
  if (name is! String) throw unreadable;
  final pack = PackFileInfo(
    name: name,
    description: optionalString(packValue['description']),
    category: optionalString(packValue['category']),
    tags: optionalStrings(packValue['tags']),
  );
  final lists = [
    for (final value in listValues)
      () {
        if (value is! Map) throw unreadable;
        final name = value['name'];
        final wordValues = value['words'];
        if (name is! String || wordValues is! List) throw unreadable;
        final WritingMark? writing;
        switch (value['writing']) {
          case null:
            writing = null;
          case Map<Object?, Object?> mark:
            try {
              writing = WritingMark.fromJson(mark.cast<String, Object?>());
            } on FormatException {
              throw unreadable;
            }
          default:
            throw unreadable;
        }
        final words = [
          for (final w in wordValues)
            () {
              if (w is! Map) throw unreadable;
              final display = w['display'];
              final input = w['input'];
              final annotation = w['annotation'];
              if (display is! String ||
                  input is! String ||
                  annotation is! String) {
                throw unreadable;
              }
              String? inputType;
              if (w.containsKey('input_type')) {
                final type = w['input_type'];
                if (type is! String || !_inputTypes.contains(type)) {
                  throw unreadable;
                }
                inputType = type;
              }
              return Word(
                display: display,
                input: input,
                annotation: annotation,
                inputType: inputType,
              );
            }(),
        ];
        return PackFileList(
          name: name,
          levels: optionalStrings(value['levels']),
          writing: writing,
          words: words,
        );
      }(),
  ];
  return PackFile(pack: pack, lists: lists);
}

/// フォローするパックは maxFollowedPacks の 1 つを使い、ほかのパックのリストは maxLists をその数だけ使う。
void _checkRoom(Library library, int count, {bool followed = false}) {
  if (followed) {
    if (followedPackCount(library.packs) >= maxFollowedPacks) {
      throw TypleError('followLimit', {'max': '$maxFollowedPacks'});
    }
  } else if (ownListCount(library) + count > maxLists) {
    throw TypleError('listLimit', {'max': '$maxLists'});
  }
}

/// 保存が守る大きさの上限を、読んだままのファイルで確かめる。
void _checkSizes(PackFile file) {
  final labels = normalizeLabels(
    category: file.pack.category,
    tags: file.pack.tags,
  );
  final tags = labels.tags ?? const <String>[];
  final tooLarge =
      file.pack.name.length > maxPackName ||
      jsTrim(file.pack.description ?? '').length > maxPackDescription ||
      (labels.category?.length ?? 0) > maxCategory ||
      tags.length > maxTags ||
      tags.any((t) => t.length > maxTag) ||
      file.lists.any((item) {
        final levels = [
          for (final l in item.levels ?? const <String>[])
            if (jsTrim(l).isNotEmpty) jsTrim(l),
        ];
        return item.name.length > maxListName ||
            item.words.length > maxWords ||
            levels.length > maxSavedLevels ||
            levels.any((l) => l.length > maxLevel) ||
            item.words.any(
              (w) =>
                  w.input.length > maxWordField ||
                  w.display.length > maxWordField ||
                  w.annotation.length > maxAnnotation,
            );
      });
  if (tooLarge) throw const TypleError('invalidPackFile');
}

/// リストごとに 1 つの id が要る。
void _checkIds(NewPackIds ids, int count) {
  if (ids.lists.length != count) throw const TypleError('invalidWorkspace');
}

/// ファイルのパックを終わりに足したライブラリ。saveListInPack が保存を確かめるのと同じに確かめるが、レベルは別：
/// リストの複数のレベルは 1 つにつなぎ、重なるレベルは分ける（separateLevels）。名前があれば（2）（3）…。
/// settle はしない：呼ぶ側が settle する。
Library addPackFile(
  Library library,
  PackFile file, {
  required NewPackIds ids,
  DateTime? now,
  PackOrigin? origin,
}) {
  if (file.lists.isEmpty) throw const TypleError('packFileUnreadable');
  _checkIds(ids, file.lists.length);
  final wanted = jsTrim(file.pack.name);
  if (wanted.isEmpty) throw const TypleError('packNameRequired');
  _checkRoom(library, file.lists.length, followed: origin?.followed == true);
  _checkSizes(file);
  final createdAt = isoString(now ?? DateTime.now());
  final lists = <WordList>[];
  for (final (n, item) in file.lists.indexed) {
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
        id: ids.lists[n],
        name: jsTrim(item.name),
        words: item.words,
        createdAt: createdAt,
        levels: trimLevels(item.levels),
        packId: ids.pack,
        writing: item.writing,
      ),
    );
  }
  final names = {for (final p in library.packs) nameKey(p.name)};
  final description = jsTrim(file.pack.description ?? '');
  final labels = normalizeLabels(
    category: file.pack.category,
    tags: file.pack.tags,
  );
  final pack = WordPack(
    id: ids.pack,
    name: unique(names, wanted, limit: maxPackName),
    createdAt: createdAt,
    description: description.isEmpty ? null : description,
    category: labels.category,
    tags: labels.tags,
    origin: origin,
  );
  return Library(
    packs: [...library.packs, pack],
    lists: [
      ...library.lists,
      ...separateLevels(Library(lists: lists)).lists,
    ],
  );
}

/// ファイルのパックを、記録のない新しいパックとして終わりに足す。リストが規則に反すれば何も足さない。
Library importPackFile(
  Library library,
  PackFile file, {
  required NewPackIds ids,
  DateTime? now,
}) => settle(addPackFile(library, file, ids: ids, now: now));

/// パックとそのリストを、記録と origin なしで、そのすぐ後ろにコピーする。名前は duplicateList と同じに
/// （コピー）、（コピー2）…。リストは名前を保ち、ほかのどのリストよりも後ろに入る。
Library copyPack(
  Library library, {
  required String packId,
  required NewPackIds ids,
  required String Function(int n) suffix,
  DateTime? now,
}) {
  final source = _findPack(library, packId);
  final mine = [
    for (final l in library.lists)
      if (l.packId == packId) l,
  ];
  _checkIds(ids, mine.length);
  _checkRoom(library, mine.length);
  final createdAt = isoString(now ?? DateTime.now());
  final pack = WordPack(
    id: ids.pack,
    name: copyName(
      [for (final p in library.packs) p.name],
      source.name,
      suffix: suffix,
    ),
    createdAt: createdAt,
    description: _nonEmpty(source.description),
    category: _nonEmpty(source.category),
    tags: _nonEmptyList(source.tags),
  );
  final lists = [
    for (final (n, list) in mine.indexed)
      WordList(
        id: ids.lists[n],
        name: list.name,
        words: list.words,
        createdAt: createdAt,
        levels: _nonEmptyList(list.levels),
        packId: ids.pack,
        writing: list.writing,
      ),
  ];
  final index = library.packs.indexWhere((p) => p.id == packId);
  final at = (index < 0 ? library.packs.length - 1 : index) + 1;
  final packs = [...library.packs]..insert(at, pack);
  return settle(Library(packs: packs, lists: [...library.lists, ...lists]));
}
