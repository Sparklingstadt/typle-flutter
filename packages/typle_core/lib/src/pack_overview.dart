import 'package:collection/collection.dart';

import 'models.dart';
import 'name_order.dart';
import 'packs.dart';
import 'support.dart';
import 'word_lists.dart';

// リストと練習の画面が見せるパック（typle-r の src/lib/packOverview.ts・packPractice.ts・practiceView.ts）：
// そのリスト・数・最後の練習とともに、検索で探し、並べ替える。

class PackOverview {
  final WordPack pack;

  /// 中のリスト。画面の形（viewLists）で、保存された順。
  final List<ListOverview> lists;

  /// ライブラリのパックの中の位置（保存された順）。
  final int position;
  final int wordCount;
  final int practiceCount;
  final int practicedListCount;

  /// 1970 年からのミリ秒。
  final double? lastPracticed;

  const PackOverview({
    required this.pack,
    required this.lists,
    required this.position,
    required this.wordCount,
    required this.practiceCount,
    required this.practicedListCount,
    this.lastPracticed,
  });

  String get id => pack.id;
}

List<PackOverview> packOverviews(Library library) {
  final overviews = listOverviews(viewLists(library));
  return [
    for (final (position, pack) in library.packs.indexed)
      _overview(pack, position, [
        for (final o in overviews)
          if (o.list.packId == pack.id) o,
      ]),
  ];
}

PackOverview _overview(WordPack pack, int position, List<ListOverview> lists) {
  final times = [
    for (final o in lists)
      if (o.lastPracticed case final t?) t,
  ];
  return PackOverview(
    pack: pack,
    lists: lists,
    position: position,
    wordCount: lists.fold(0, (n, o) => n + o.list.words.length),
    practiceCount: lists.fold(0, (n, o) => n + o.practiceCount),
    practicedListCount: lists.where((o) => o.practiceCount > 0).length,
    lastPracticed: times.isEmpty ? null : times.reduce((a, b) => a > b ? a : b),
  );
}

/// パックの名前・category・tags と、中のリストの名前と単語で探す。大文字小文字を見ない。
bool matchesPackQuery(PackOverview item, String query) {
  final needle = jsTrim(query).toLowerCase();
  return needle.isEmpty ||
      item.pack.name.toLowerCase().contains(needle) ||
      item.lists.any((o) => matchesQuery(o.list, query));
}

/// リストの名前か単語で見つかった中のリスト。画面はパックを開いてそれを見せる。
List<String> matchingListIds(PackOverview item, String query) {
  final needle = jsTrim(query).toLowerCase();
  if (needle.isEmpty) return const [];
  return [
    for (final o in item.lists)
      if (o.list.name.toLowerCase().contains(needle) ||
          o.list.words.any(
            (w) =>
                w.display.toLowerCase().contains(needle) ||
                w.input.toLowerCase().contains(needle),
          ))
        o.list.id,
  ];
}

/// `added` は新しい順。`practiced` は、記録のないパックを練習したパックのあとに置く。
/// 名前は表示言語 [locale] の照合で、数を数として比べ、同じなら新しい順（Web 版の sortPacks）。
List<PackOverview> sortPacks(
  List<PackOverview> items, {
  required ListOrder order,
  String locale = 'ja',
}) {
  int newerFirst(PackOverview a, PackOverview b) =>
      b.position.compareTo(a.position);
  return stableSorted(items, (a, b) {
    switch (order) {
      case ListOrder.name:
        final c = collateNames(
          a.pack.name,
          b.pack.name,
          locale: locale,
          numeric: true,
        );
        return c != 0 ? c : newerFirst(a, b);
      case ListOrder.words:
        return a.wordCount != b.wordCount
            ? b.wordCount.compareTo(a.wordCount)
            : newerFirst(a, b);
      case ListOrder.practiced:
        final x = a.lastPracticed ?? double.negativeInfinity,
            y = b.lastPracticed ?? double.negativeInfinity;
        return x != y ? y.compareTo(x) : newerFirst(a, b);
      case ListOrder.added:
        return newerFirst(a, b);
    }
  });
}

/// 検索で画面が見せるパックのリスト：検索がリストの名前か単語で見つけたもの。パックの名前かラベルで見つけた
/// ときは全部。
List<ListOverview> visibleListRows(PackOverview item, String query) {
  final found = matchingListIds(item, query).toSet();
  final needle = jsTrim(query).toLowerCase();
  final byName =
      needle.isNotEmpty && item.pack.name.toLowerCase().contains(needle);
  return found.isNotEmpty && !byName
      ? [
          for (final o in item.lists)
            if (found.contains(o.list.id)) o,
        ]
      : item.lists;
}

/// 最近練習した順（新しい順）のパック。練習していないパックは最後に、保存された順で。
List<PackOverview> packsByRecentPractice(List<PackOverview> items) =>
    stableSorted(items, (a, b) {
      final x = a.lastPracticed, y = b.lastPracticed;
      if (x != null && y != null) {
        return x != y ? y.compareTo(x) : a.position.compareTo(b.position);
      }
      if (x == null && y == null) return a.position.compareTo(b.position);
      return x == null ? 1 : -1;
    });

/// パックが練習に出すもの：レベルのあるリストが先、ないリストがあと。それぞれ保存された順。
List<WordList> packChoices(PackOverview item) {
  bool hasLevels(WordList l) => (l.levels ?? const <String>[]).isNotEmpty;
  final lists = [for (final o in item.lists) o.list];
  return [...lists.where(hasLevels), ...lists.whereNot(hasLevels)];
}

/// パックの中でのリストの名前（typle-r の levelName）：レベル、なければリストの名前。
String levelName(WordList list) {
  final levels = list.levels ?? const <String>[];
  return levels.isEmpty ? list.name : levels.join('・');
}

/// [category]（null ならどの category も）のパックのうち、[query] が見つけるもの。渡された順で。
List<PackOverview> matchingPacks(
  List<PackOverview> items, {
  required String? category,
  required String query,
}) => [
  for (final o in items)
    if (matchesLabels(
          ListFilter(category: category),
          category: o.pack.category,
          tags: o.pack.tags,
        ) &&
        matchesPackQuery(o, query))
      o,
];

/// 使われている category か tag と、それを持つパック（かリスト）の数。
class LabelCount {
  final String name;
  final int count;

  const LabelCount({required this.name, required this.count});

  @override
  bool operator ==(Object other) =>
      other is LabelCount && other.name == name && other.count == count;

  @override
  int get hashCode => Object.hash(name, count);

  @override
  String toString() => 'LabelCount($name, $count)';
}

/// 使われている category と tags（src/lib/listOverview.ts の listLabels）：大文字小文字を見ずに名前ごとに 1 つ、
/// 最初に書かれた形で、数を数として名前順に。category のない数も。
class Labels {
  final List<LabelCount> categories;
  final List<LabelCount> tags;
  final int uncategorized;

  const Labels({
    required this.categories,
    required this.tags,
    required this.uncategorized,
  });

  @override
  bool operator ==(Object other) =>
      other is Labels &&
      const ListEquality<LabelCount>().equals(other.categories, categories) &&
      const ListEquality<LabelCount>().equals(other.tags, tags) &&
      other.uncategorized == uncategorized;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(categories),
    Object.hashAll(tags),
    uncategorized,
  );
}

/// カテゴリとタグの数。名前は表示言語 [locale] の照合で、同じなら最初に出た順（Web 版の listLabels）。
Labels listLabels(
  List<({String? category, List<String>? tags})> items, {
  String locale = 'ja',
}) {
  List<LabelCount> count(Iterable<String> values) {
    final found = <LabelCount>[];
    final index = <String, int>{};
    for (final value in values) {
      final name = jsTrim(value);
      if (name.isEmpty) continue;
      final key = name.toLowerCase();
      final at = index[key];
      if (at != null) {
        found[at] = LabelCount(
          name: found[at].name,
          count: found[at].count + 1,
        );
      } else {
        index[key] = found.length;
        found.add(LabelCount(name: name, count: 1));
      }
    }
    return stableSorted(
      found,
      (a, b) => collateNames(a.name, b.name, locale: locale, numeric: true),
    );
  }

  return Labels(
    categories: count([for (final i in items) i.category ?? '']),
    tags: count([for (final i in items) ...?i.tags]),
    uncategorized: items.where((i) => jsTrim(i.category ?? '').isEmpty).length,
  );
}

/// パックのラベル。パックの一覧がこれで絞り、パックの編集が出す。
Labels packLabels(List<WordPack> packs, {String locale = 'ja'}) => listLabels([
  for (final p in packs) (category: p.category, tags: p.tags),
], locale: locale);
