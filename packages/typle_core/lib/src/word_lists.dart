import 'package:collection/collection.dart';

import 'dates.dart';
import 'devices.dart';
import 'models.dart';
import 'name_order.dart';
import 'packs.dart' show Library, WordPack, nameKey;
import 'records.dart';
import 'support.dart';

// src/lib/wordLists.ts、src/lib/listOverview.ts と src/lib/workspaceRequest.ts の上限

const maxLists = 150;
const maxListName = 200;
const maxWords = 1000;
const maxWordField = 1000;
const maxAnnotation = 2000;
const maxRecords = 10000;
const maxCategory = 50;
const maxTag = 50;
const maxTags = 20;
const maxGroup = 200;
const maxLevel = 50;

/// typle-r v0.97.0 から、リストのレベルは 1 つまで。それより前のアプリは maxSavedLevels まで保存した。それは今も
/// 読み、1 つにつなぐ（packs.dart の collapseLevels）。
const maxLevels = 1;
const maxSavedLevels = 5;

/// ライブラリがフォローできる公式パック。そのリストは単語なしで保存するので、maxLists には数えない。
const maxFollowedPacks = 200;

/// maxLists が数えるリスト：フォローしているパックにないもの（その単語はカタログが持つ）。
int ownListCount(Library library) {
  final followed = {
    for (final p in library.packs)
      if (p.isFollowed) p.id,
  };
  return library.lists.where((l) => !followed.contains(l.packId ?? '')).length;
}

int followedPackCount(List<WordPack> packs) => {
  for (final p in packs)
    if (p.isFollowed) p.id,
}.length;

/// normalizeLabels：category と tags の前後の空白を落とし、空のものと、大文字小文字だけが違う重ねを除く。
/// なければ null。
({String? category, List<String>? tags}) normalizeLabels({
  String? category,
  List<String>? tags,
}) {
  final name = jsTrim(category ?? '');
  final seen = <String>{};
  final kept = <String>[];
  for (final tag in tags ?? const <String>[]) {
    final value = jsTrim(tag);
    if (value.isEmpty || seen.contains(value.toLowerCase())) {
      continue;
    }
    seen.add(value.toLowerCase());
    kept.add(value);
  }
  return (
    category: name.isEmpty ? null : name,
    tags: kept.isEmpty ? null : kept,
  );
}

void validateList(WordList list, {List<WordList> others = const []}) {
  final name = jsTrim(list.name);
  if (name.isEmpty) {
    throw const TypleError('listNameRequired');
  }
  if (others.any((o) => jsTrim(o.name).toLowerCase() == name.toLowerCase())) {
    throw const TypleError('listNameDuplicate');
  }
  if (list.words.isEmpty) {
    throw const TypleError('wordsRequired');
  }
  if (list.words.any(
    (w) => jsTrim(w.display).isEmpty || jsTrim(w.input).isEmpty,
  )) {
    throw const TypleError('wordFieldsRequired');
  }
}

bool _brokenRecord(StoredRecord record) {
  final device = record.device;
  final accuracy = record.accuracy;
  final mistakes = record.mistakes;
  final wordCount = record.wordCount;
  final mode = record.mode;
  return !record.time.isFinite ||
      record.time < 0 ||
      parseDate(record.date) == null ||
      (device != null && !isDevice(device)) ||
      (accuracy != null &&
          (!accuracy.isFinite || accuracy < 0 || accuracy > 100)) ||
      (mistakes != null && mistakes < 0) ||
      (wordCount != null && wordCount < 1) ||
      (mode != null && mode != 'recall' && mode != 'writing') ||
      (record.missed != null && !isMissedWords(record.missed!));
}

/// `decodeLists` が保存されたリストにする検査と、保存の大きさの上限。
void validateLists(List<WordList> lists) {
  final ids = <String>{};
  for (final list in lists) {
    final corrupted =
        list.id.isEmpty ||
        ids.contains(list.id) ||
        list.records.any(_brokenRecord);
    if (corrupted) {
      throw const TypleError('savedDataCorrupted');
    }
    validateList(list);
    ids.add(list.id);
  }
  final tooBig = lists.any(
    (list) =>
        list.words.length > maxWords ||
        list.records.length > maxRecords ||
        list.name.length > maxListName ||
        (list.category?.length ?? 0) > maxCategory ||
        (list.tags?.length ?? 0) > maxTags ||
        (list.tags ?? const <String>[]).any((t) => t.length > maxTag) ||
        (list.group?.length ?? 0) > maxGroup ||
        (list.levels?.length ?? 0) > maxSavedLevels ||
        (list.levels ?? const <String>[]).any((l) => l.length > maxLevel) ||
        list.words.any(
          (w) =>
              w.input.length > maxWordField ||
              w.display.length > maxWordField ||
              w.annotation.length > maxAnnotation,
        ),
  );
  if (tooBig) {
    throw const TypleError('invalidWorkspace');
  }
}

/// 新しいリスト・直したリストを保存する。入力する文字と注釈では空白に意味があるので、trim するのは名前だけ。
/// エディタの手元のリストは記録も苦手な単語の練習も知らないので、それは保存されたままにする。
/// リストの名前は同じパックの中だけで一意。フォローしている公式パックのリストは、Web 版と同じく変えられない。
/// これは画面が見るリスト（viewLists）の上で働き、saveViewList が結果をパックに戻す。
List<WordList> saveList(
  List<WordList> lists,
  WordList list, {
  required bool editing,
}) {
  final saved = lists.firstWhereOrNull((l) => l.id == list.id);
  if (editing && saved == null) {
    throw const TypleError('listDeleted');
  }
  if (saved?.isFollowed == true) {
    throw const TypleError('packFollowed');
  }
  final packId = saved?.packId ?? list.packId;
  validateList(
    list,
    others: [
      for (final l in lists)
        // 名前はリストのパックの中でだけ違えばよい。パックのないリストは全部と比べる。
        if (l.id != list.id && (packId == null || l.packId == packId)) l,
    ],
  );
  final labels = normalizeLabels(category: list.category, tags: list.tags);
  final normalized = list.copyWith(
    name: jsTrim(list.name),
    category: labels.category,
    tags: labels.tags,
    packId: packId,
    origin: null,
  );
  if (saved != null) {
    return [
      for (final item in lists)
        if (item.id == list.id)
          normalized.copyWith(
            records: item.records,
            weakReview: item.weakReview,
          )
        else
          item,
    ];
  }
  // origin を持つのはフォローしているパックのリストだけなので、それは数えない（ownListCount を見る）。
  if (lists.where((l) => l.origin == null).length >= maxLists) {
    throw TypleError('listLimit', {'max': '$maxLists'});
  }
  return [...lists, normalized];
}

class ListOverview {
  final WordList list;

  /// 保存された順（リストを足した順）での位置。
  final int position;
  final int practiceCount;

  /// 1970 年からのミリ秒。
  final double? lastPracticed;

  const ListOverview({
    required this.list,
    required this.position,
    required this.practiceCount,
    this.lastPracticed,
  });

  String get id => list.id;

  @override
  bool operator ==(Object other) =>
      other is ListOverview &&
      other.list == list &&
      other.position == position &&
      other.practiceCount == practiceCount &&
      other.lastPracticed == lastPracticed;

  @override
  int get hashCode => Object.hash(list, position, practiceCount, lastPracticed);
}

enum ListOrder {
  added('added'),
  practiced('practiced'),
  name('name'),
  words('words');

  final String value;
  const ListOrder(this.value);
}

List<ListOverview> listOverviews(List<WordList> lists) => [
  for (final (position, list) in lists.indexed)
    ListOverview(
      list: list,
      position: position,
      practiceCount: list.records.length,
      lastPracticed: _latest([
        for (final r in list.records)
          if (parseDate(r.date) case final date?)
            date.millisecondsSinceEpoch.toDouble(),
      ]),
    ),
];

double? _latest(List<double> values) =>
    values.isEmpty ? null : values.reduce((a, b) => a > b ? a : b);

/// `added` は新しい順。`practiced` は、記録のないリストを練習したリストのあとに置く。
/// 名前は表示言語 [locale] の照合で、数を数として比べ、同じなら新しい順（Web 版の sortOverviews）。
List<ListOverview> sortOverviews(
  List<ListOverview> items, {
  required ListOrder order,
  String locale = 'ja',
}) {
  int newerFirst(ListOverview a, ListOverview b) =>
      b.position.compareTo(a.position);
  return stableSorted(items, (a, b) {
    switch (order) {
      case ListOrder.name:
        final c = collateNames(
          a.list.name,
          b.list.name,
          locale: locale,
          numeric: true,
        );
        return c != 0 ? c : newerFirst(a, b);
      case ListOrder.words:
        final x = a.list.words.length, y = b.list.words.length;
        return x != y ? y.compareTo(x) : newerFirst(a, b);
      case ListOrder.practiced:
        final x = a.lastPracticed ?? double.negativeInfinity,
            y = b.lastPracticed ?? double.negativeInfinity;
        return x != y ? y.compareTo(x) : newerFirst(a, b);
      case ListOrder.added:
        return newerFirst(a, b);
    }
  });
}

/// リストの名前・group・category・tags と単語に合う（Web 版の listOverview.ts の matchesQuery）。単語でもリストを探せる。
bool matchesQuery(WordList list, String query) {
  final needle = jsTrim(query).toLowerCase();
  if (needle.isEmpty) {
    return true;
  }
  return list.name.toLowerCase().contains(needle) ||
      (list.group?.toLowerCase().contains(needle) ?? false) ||
      (list.category?.toLowerCase().contains(needle) ?? false) ||
      (list.tags ?? const <String>[]).any(
        (t) => t.toLowerCase().contains(needle),
      ) ||
      list.words.any(
        (w) =>
            w.display.toLowerCase().contains(needle) ||
            w.input.toLowerCase().contains(needle),
      );
}

/// リストの名前だけに合う。ランキングとリストの選択の検索で、大文字小文字と前後の空白を見ず、空の検索は
/// どのリストにも合う（`matchesQuery` と同じ）。（アプリ独自：Web 版は今はそこでパックを検索する。）
bool matchesName(WordList list, String query) {
  final needle = jsTrim(query).toLowerCase();
  return needle.isEmpty || list.name.toLowerCase().contains(needle);
}

/// リストを category と tags で絞る（ListFilter）：`category` が null ならどのリストも、"" なら category の
/// ないリスト。リストは [tags] をすべて持つこと。どちらも大文字小文字を見ない。
class ListFilter {
  final String? category;
  final List<String> tags;

  const ListFilter({this.category, this.tags = const []});

  bool get isFiltered => category != null || tags.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is ListFilter &&
      other.category == category &&
      const ListEquality<String>().equals(other.tags, tags);

  @override
  int get hashCode => Object.hash(category, Object.hashAll(tags));
}

/// [category] と [tags] が [filter] に合う（Swift の `matchesFilter(category:tags:_:)`）。パックの絞り込みが使う。
bool matchesLabels(ListFilter filter, {String? category, List<String>? tags}) {
  final wanted = filter.category;
  if (wanted != null && nameKey(category ?? '') != nameKey(wanted)) {
    return false;
  }
  final have = {for (final t in tags ?? const <String>[]) nameKey(t)};
  return filter.tags.every((t) => have.contains(nameKey(t)));
}

bool matchesFilter(WordList list, ListFilter filter) =>
    matchesLabels(filter, category: list.category, tags: list.tags);

/// リストを記録ごと消す。フォローしている公式パックのリストは、パックごとにしか消えない（Web 版がフォローを外す）。
List<WordList> deleteList(List<WordList> lists, {required String id}) {
  if (lists.firstWhereOrNull((l) => l.id == id)?.isFollowed == true) {
    throw const TypleError('packFollowed');
  }
  return [
    for (final l in lists)
      if (l.id != id) l,
  ];
}

/// リストの最高記録を取る元の記録：今の単語数での普通の練習。
int currentRecordCount(WordList list) => recordsOfMode(
  list.records,
  PracticeMode.normal,
).where((r) => r.wordCount == list.words.length).length;

/// [suffix] は n 番目のコピーの印（（コピー）・（コピー2）など）を言語に合わせて作る。パックも同じに名付ける。
String copyName(
  List<String> names,
  String name, {
  required String Function(int n) suffix,
}) {
  final taken = {for (final n in names) jsTrim(n).toLowerCase()};
  var n = 1;
  while (true) {
    final mark = suffix(n);
    final room = (maxListName - mark.length).clamp(0, maxListName);
    var units = jsTrim(name).codeUnits;
    if (units.length > room) {
      units = units.sublist(0, room);
    }
    // 切り口が 2 単位の文字の途中なら、Swift の `String(decoding:)` と同じく U+FFFD にする。
    var base = String.fromCharCodes(units);
    if (units.isNotEmpty && units.last >= 0xD800 && units.last <= 0xDBFF) {
      base =
          '${String.fromCharCodes(units.sublist(0, units.length - 1))}\u{FFFD}';
    }
    final candidate = base + mark;
    if (!taken.contains(candidate.toLowerCase())) {
      return candidate;
    }
    n += 1;
  }
}

/// リストの名前から付ける（Swift の `copyName(_ lists: [WordList], …)`）。
String copyListName(
  List<WordList> lists,
  String name, {
  required String Function(int n) suffix,
}) => copyName([for (final l in lists) l.name], name, suffix: suffix);

/// コピーは単語・category・tags を引き継ぎ、記録なしで始まる。最高記録はコピーのもの。元のパックの終わりに
/// レベルなしで入り、名前はそのパックのほかのリストと違えばよい。フォローしているパックのリストは、その中に
/// コピーできない（packFollowed）。パックごとコピーする（copyPack）。
({List<WordList> lists, WordList copy}) duplicateList(
  List<WordList> lists, {
  required String id,
  required String copyId,
  required String Function(int n) suffix,
  DateTime? now,
}) {
  final source = lists.firstWhereOrNull((l) => l.id == id);
  if (source == null) {
    throw const TypleError('listDeleted');
  }
  if (source.origin != null) {
    throw const TypleError('packFollowed');
  }
  if (lists.where((l) => l.origin == null).length >= maxLists) {
    throw TypleError('listLimit', {'max': '$maxLists'});
  }
  // コピーはレベルを持たないので名前で選ばれる：パックの最初のレベルは、名前と同じく使われているものとする。
  final taken = [
    for (final l in lists)
      if (l.packId == source.packId) ...[
        l.name,
        if (l.levels?.firstOrNull case final level?) level,
      ],
  ];
  final copy = WordList(
    id: copyId,
    name: copyName(taken, source.name, suffix: suffix),
    words: source.words,
    createdAt: isoString(now ?? DateTime.now()),
    category: source.category,
    tags: source.tags,
    packId: source.packId,
    writing: source.writing,
  );
  return (lists: [...lists, copy], copy: copy);
}
