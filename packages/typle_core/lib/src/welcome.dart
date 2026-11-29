import 'dart:math';

import 'models.dart';
import 'packs.dart';

// 初めての人のツアー（typle-r の src/lib/welcome.ts と src/lib/interests.ts、v2.61.0 と v2.65.0）：興味を選び、
// それぞれの入り口のパックを選び、練習を始める。この端末ではパックはフォローでなく、そのリストをこの端末の
// リストにコピーする（初めのリストがいつもそうだったように）。

/// 選べる興味（INTEREST_OPTIONS）。親（語学・プログラミング）とその子を、見せる順に。
class InterestOption {
  final String id;
  final List<String> children;

  const InterestOption({required this.id, required this.children});
}

const interestOptions = [
  InterestOption(
    id: 'language',
    children: [
      'language/zh',
      'language/ru',
      'language/ko',
      'language/en',
      'language/es',
      'language/fr',
      'language/de',
      'language/cs',
      'language/ja', //
    ],
  ),
  InterestOption(
    id: 'programming',
    children: [
      'programming/go',
      'programming/kotlin',
      'programming/java',
      'programming/typescript',
      'programming/php',
      'programming/ruby',
      'programming/sql',
      'programming/linux',
      'programming/vim',
      'programming/test',
      'programming/node',
      'programming/shell',
      'programming/cloud', //
    ],
  ),
];

/// 子の興味 -> 始めやすいカタログのパック（WELCOME_PACKS）。
const welcomePackIds = {
  'language/zh': 'pack-chinese-basics',
  'language/ru': 'pack-russian-basic-words',
  'language/ko': 'pack-korean-basics',
  'language/en': 'pack-english-basic-words',
  'language/es': 'pack-spanish-basics',
  'language/fr': 'pack-french-basics',
  'language/de': 'pack-german-basics',
  'language/cs': 'pack-czech-basics',
  'language/ja': 'pack-japanese-romaji-beginner',
  'programming/go': 'pack-go-syntax-beginner',
  'programming/kotlin': 'pack-kotlin-syntax-beginner-1',
  'programming/java': 'pack-java-syntax-beginner',
  'programming/typescript': 'pack-typescript-syntax-beginner',
  'programming/php': 'pack-php-syntax-beginner',
  'programming/ruby': 'pack-rails-methods-beginner',
  'programming/sql': 'pack-postgresql-syntax-beginner',
  'programming/linux': 'pack-0b27f311-38aa-40aa-9c29-ea17e374e1fe',
  'programming/vim': 'pack-vim-beginner',
  'programming/test': 'pack-jest-syntax-beginner',
  'programming/node': 'pack-express-methods-beginner',
  // programming/linux と重ならないよう、Linux でなく zsh
  'programming/shell': 'pack-8f3cf116-1f9f-4579-a071-e600094b104d',
  'programming/cloud': 'pack-ef974a4b-3c7a-4eeb-9979-6721a0a1c81a',
};

/// ツアーのキーに、訳した名前の上に見せる、各言語の自分の文字での名前。
const nativeLanguageNames = {
  'language/zh': '中文',
  'language/ru': 'Русский',
  'language/ko': '한국어',
  'language/en': 'English',
  'language/es': 'Español',
  'language/fr': 'Français',
  'language/de': 'Deutsch',
  'language/cs': 'Čeština',
  'language/ja': '日本語',
};

/// 選んだ子の興味のパック。選択肢の順で、重ならない。
List<OfficialPack> welcomePacks(
  List<String> interests, {
  List<OfficialPack>? official,
}) {
  final packs = official ?? officialPacks();
  final wanted = <String>[];
  for (final option in interestOptions) {
    for (final child in option.children) {
      final catalogId = welcomePackIds[child];
      if (catalogId != null &&
          interests.contains(child) &&
          !wanted.contains(catalogId)) {
        wanted.add(catalogId);
      }
    }
  }
  return [
    for (final catalogId in wanted)
      for (final p in packs.where((p) => p.catalogId == catalogId).take(1)) p,
  ];
}

bool hasChildInterest(List<String> interests) =>
    interestOptions.any((option) => option.children.any(interests.contains));

/// ツアーは親を見出しに見せる：子を選ぶと親も選ばれ、最後の子を外すと親も外れる。結果は normalizeInterests と同じく
/// 選択肢の順。
List<String> toggleWelcomeInterest(List<String> interests, String childId) {
  final option = interestOptions
      .where((o) => o.children.contains(childId))
      .firstOrNull;
  if (option == null) {
    return interests;
  }
  final next = interests.toSet();
  if (next.contains(childId)) {
    next.remove(childId);
    if (!option.children.any(next.contains)) {
      next.remove(option.id);
    }
  } else {
    next.add(childId);
    next.add(option.id);
  }
  return [
    for (final o in interestOptions) ...[o.id, ...o.children],
  ].where(next.contains).toList();
}

/// 興味が変わったあとのチェック：残るパックはチェックを保ち、新しいパックはチェック済みで出る。
Set<String> carryChecks(
  Set<String> previous, {
  required List<String> before,
  required List<String> after,
}) => {
  for (final id in after)
    if (!before.contains(id) || previous.contains(id)) id,
};

/// ツアーの入力のデモが、[elapsed] ミリ秒でどこまで打ったか（コードポイント単位）。
String demoProgress(
  String input, {
  required double elapsed,
  required double perCharacter,
}) {
  final runes = input.runes.toList();
  final count = min(runes.length, max(0, (elapsed / perCharacter).floor()));
  return String.fromCharCodes(runes.take(count));
}

/// 公式パックを持たない人に勧めるパック（src/lib/packs/starters.ts の STARTER_CATALOG_IDS）：初心者向けの言語と
/// プログラミングのパックと、公式パックが一番多い言語である中国語の学習者向けの一つ。ツアーを閉じた人のために、最初の
/// 保存までこの端末のリストにする。
const starterCatalogIds = [
  'pack-english-basic-words',
  'pack-0b27f311-38aa-40aa-9c29-ea17e374e1fe',
  'pack-chinese-hsk5-words-1',
];

List<OfficialPack> starterPacks({List<OfficialPack>? official}) {
  final packs = official ?? officialPacks();
  return [
    for (final catalogId in starterCatalogIds)
      for (final p in packs.where((p) => p.catalogId == catalogId).take(1)) p,
  ];
}

/// この端末が持つ形の公式パックのリスト：公式リストの id と、そのパックの category・tags。
List<WordList> officialLists([List<OfficialPack>? entries]) => [
  for (final entry in entries ?? officialPacks())
    for (final item in entry.lists)
      WordList(
        id: item.id,
        name: item.name,
        words: item.words,
        createdAt: item.createdAt,
        category: entry.pack.category,
        tags: entry.pack.tags,
        levels: (item.levels ?? []).isEmpty ? null : item.levels,
        writing: item.writing,
      ),
];

/// 選んだパックのリストを終わりに足したリスト。この端末にある（id が同じ）リストはそのまま。
List<WordList> addOfficialLists(
  List<WordList> lists,
  List<OfficialPack> entries,
) {
  final ids = {for (final l in lists) l.id};
  return [
    ...lists,
    ...officialLists(entries).where((l) => !ids.contains(l.id)),
  ];
}

/// ツアーを見せるか：この端末にまだ何も保存がなく、ツアーを閉じていない（shouldWelcome）。
bool shouldWelcome({required int? revision, required bool dismissed}) =>
    revision == 0 && !dismissed;
