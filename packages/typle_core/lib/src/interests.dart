import 'models.dart';
import 'packs.dart';

// 人が選ぶ関心（typle-r の src/lib/interests.ts、Swift の Interests.swift）：どの公式パックが合うか、ツアーが何を
// 勧めるか。

/// 関心の子：id と、それに合う公式パックが持つタグ（Swift の `InterestOption.Child`）。
class InterestChild {
  final String id;
  final String tag;

  const InterestChild({required this.id, required this.tag});
}

/// 選べる関心（INTEREST_OPTIONS）。見せる順・保存する順に、親（合う公式パックのカテゴリつき）とその子。
class InterestOption {
  final String id;
  final String category;
  final List<InterestChild> children;

  const InterestOption({
    required this.id,
    required this.category,
    required this.children,
  });
}

const interestOptions = [
  InterestOption(
    id: 'language',
    category: '語学',
    children: [
      InterestChild(id: 'language/zh', tag: '中国語'),
      InterestChild(id: 'language/ru', tag: 'ロシア語'),
      InterestChild(id: 'language/ko', tag: '韓国語'),
      InterestChild(id: 'language/en', tag: '英語'),
      InterestChild(id: 'language/es', tag: 'スペイン語'),
      InterestChild(id: 'language/fr', tag: 'フランス語'),
      InterestChild(id: 'language/de', tag: 'ドイツ語'),
      InterestChild(id: 'language/cs', tag: 'チェコ語'),
      InterestChild(id: 'language/ja', tag: '日本語'),
    ],
  ),
  InterestOption(
    id: 'programming',
    category: 'プログラミング',
    children: [
      InterestChild(id: 'programming/go', tag: 'Go'),
      InterestChild(id: 'programming/kotlin', tag: 'Kotlin'),
      InterestChild(id: 'programming/java', tag: 'Java'),
      InterestChild(id: 'programming/typescript', tag: 'TypeScript'),
      InterestChild(id: 'programming/php', tag: 'PHP'),
      InterestChild(id: 'programming/ruby', tag: 'Ruby'),
      InterestChild(id: 'programming/sql', tag: 'SQL'),
      InterestChild(id: 'programming/linux', tag: 'Linux'),
      InterestChild(id: 'programming/vim', tag: 'Vim'),
      InterestChild(id: 'programming/test', tag: 'テスト'),
      InterestChild(id: 'programming/node', tag: 'Node.js'),
      InterestChild(id: 'programming/shell', tag: 'シェル'),
      InterestChild(id: 'programming/cloud', tag: 'クラウド'),
    ],
  ),
];

const maxInterests = 50;
const maxInterestLength = 50;

final List<String> _knownInterests = List.unmodifiable([
  for (final option in interestOptions) ...[
    option.id,
    for (final child in option.children) child.id,
  ],
]);
final Set<String> _knownInterestIds = _knownInterests.toSet();

/// 何も保存していない人の関心：選択肢の全部。どの公式パックも合う（DEFAULT_INTERESTS）。
final List<String> defaultInterests = _knownInterests;

/// 保存された関心を読む。ない（null）なら既定。重ならない、空でない、短い文字列でなければ壊れたデータ。保存の
/// 読み込み（decodeWorkspaceFile）もこれだけで確かめる。
List<String> decodeInterests(List<String>? value) {
  if (value == null) return defaultInterests;
  if (value.length > maxInterests ||
      value.any((i) => i.isEmpty || i.length > maxInterestLength) ||
      value.toSet().length != value.length) {
    throw const TypleError('savedDataCorrupted');
  }
  return value;
}

/// 知っている id を選択肢の順に、そのあと知らない id をそのままの順に。それぞれ 1 回。
List<String> normalizeInterests(List<String> interests) {
  final chosen = interests.toSet();
  final unknown = <String>[];
  for (final id in interests) {
    if (!_knownInterestIds.contains(id) && !unknown.contains(id)) {
      unknown.add(id);
    }
  }
  return [..._knownInterests.where(chosen.contains), ...unknown];
}

/// 関心を選ぶか外す。親を外すと子も外れる。子は親が選ばれているときだけ選べる。
List<String> toggleInterest(List<String> interests, String id) {
  final parent = interestOptions.where((o) => o.id == id).firstOrNull;
  if (parent != null) {
    if (!interests.contains(id)) return normalizeInterests([...interests, id]);
    final childIds = {for (final c in parent.children) c.id};
    return normalizeInterests([
      for (final i in interests)
        if (i != id && !childIds.contains(i)) i,
    ]);
  }
  final owner = interestOptions
      .where((o) => o.children.any((c) => c.id == id))
      .firstOrNull;
  if (owner != null && !interests.contains(owner.id)) {
    return normalizeInterests(interests);
  }
  return normalizeInterests(
    interests.contains(id)
        ? [
            for (final i in interests)
              if (i != id) i,
          ]
        : [...interests, id],
  );
}

/// パックが関心に合うか：選んだ親のカテゴリで、子を選んでいればそのタグのどれかを持つ。関心が空なら何も合わない。
/// Swift と同じく、関心は名前なしで最後に渡す（`matchesInterests(category:tags:_:)`）。
bool matchesInterests(
  List<String> interests, {
  required String? category,
  required List<String>? tags,
}) {
  final key = nameKey(category ?? '');
  final tagKeys = {for (final t in tags ?? const <String>[]) nameKey(t)};
  return interestOptions.any((option) {
    if (!interests.contains(option.id) || nameKey(option.category) != key) {
      return false;
    }
    final chosen = option.children.where((c) => interests.contains(c.id));
    return chosen.isEmpty ||
        chosen.any((c) => tagKeys.contains(nameKey(c.tag)));
  });
}

/// パックが関心に合うか（Swift の `matchesInterests(_ pack:, _:)`。Dart は同じ名前で重ねられないので名前を変えた）。
bool packMatchesInterests(WordPack pack, List<String> interests) =>
    matchesInterests(interests, category: pack.category, tags: pack.tags);
