import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

/// typle-r の tests/welcome.test.cjs（v2.61.0 と v2.65.0）と、ホームのプレビューのサンプルのリスト（v2.67.0）。
void main() {
  test('testEveryChildInterestHasAnEntryPackThatExists', () {
    final ids = {for (final p in officialPacks()) p.catalogId};
    for (final option in interestOptions) {
      for (final child in option.children) {
        final catalogId = welcomePackIds[child.id];
        expect(catalogId, isNotNull, reason: child.id);
        expect(ids.contains(catalogId), isTrue, reason: child.id);
        // そのパックは、勧める関心に合う。
        final entry = officialPacks()
            .where((p) => p.catalogId == catalogId)
            .firstOrNull;
        expect(
          matchesInterests(
            category: entry?.pack.category,
            tags: entry?.pack.tags,
            [option.id, child.id],
          ),
          isTrue,
          reason: child.id,
        );
      }
    }
    expect(welcomePackIds.keys.toSet(), {
      for (final o in interestOptions)
        for (final c in o.children) c.id,
    });
    for (final catalogId in starterCatalogIds) {
      expect(ids.contains(catalogId), isTrue, reason: catalogId);
    }
  });

  test('testWelcomePacksFollowTheOrderOfTheOptionsWithoutDuplicates', () {
    final packs = welcomePacks([
      'programming/go',
      'language/en',
      'programming/go',
    ]);
    expect(packs.map((p) => p.catalogId), [
      'pack-english-basic-words',
      'pack-go-syntax-beginner',
    ]);
    expect(welcomePacks([]).length, 0);
    expect(welcomePacks(['language']).length, 0);
  });

  test('testToggleWelcomeInterestPicksAndDropsTheParent', () {
    var interests = toggleWelcomeInterest([], 'programming/go');
    expect(interests, ['programming', 'programming/go']);
    interests = toggleWelcomeInterest(interests, 'language/ja');
    expect(interests, [
      'language',
      'language/ja',
      'programming',
      'programming/go',
    ]);
    interests = toggleWelcomeInterest(interests, 'programming/go');
    expect(interests, ['language', 'language/ja']);
    expect(hasChildInterest(interests), isTrue);
    expect(hasChildInterest(['language']), isFalse);
    expect(toggleWelcomeInterest(['language'], 'unknown'), ['language']);
  });

  test('testCarryChecks', () {
    expect(carryChecks({'a'}, before: ['a', 'b'], after: ['a', 'b', 'c']), {
      'a',
      'c',
    });
    expect(carryChecks({}, before: [], after: ['a']), {'a'});
  });

  test('testDemoProgress', () {
    expect(demoProgress('かんじ', elapsed: 0, perCharacter: 120), '');
    expect(demoProgress('かんじ', elapsed: 250, perCharacter: 120), 'かん');
    expect(demoProgress('かんじ', elapsed: 9999, perCharacter: 120), 'かんじ');
    expect(demoProgress('a😀b', elapsed: 250, perCharacter: 120), 'a😀');
  });

  test('testShouldWelcome', () {
    expect(shouldWelcome(revision: 0, dismissed: false), isTrue);
    expect(shouldWelcome(revision: 0, dismissed: true), isFalse);
    expect(shouldWelcome(revision: 1, dismissed: false), isFalse);
    expect(shouldWelcome(revision: null, dismissed: false), isFalse);
  });

  test('testFollowOfficialPacksKeepsTheLibraryAndThePacksFollowedAlready', () {
    final mine = Library(
      packs: const [WordPack(id: 'own', name: 'Mine', createdAt: '2026-01-01')],
      lists: [
        WordList(
          id: 'mine',
          name: 'Mine',
          words: const [Word(display: 'a', input: 'a')],
          createdAt: '2026-01-01',
          packId: 'own',
        ),
      ],
    );
    final packs = welcomePacks(['language/ja']);
    final added = followOfficialPacks(mine, packs);
    expect(added.lists.first, mine.lists[0]);
    expect(added.lists.length, 1 + packs.expand((p) => p.lists).length);
    expect(added.packs.last.origin?.catalogId, 'pack-japanese-romaji-beginner');
    expect(added.packs.last.isFollowed, isTrue);
    expect(followOfficialPacks(added, packs), added);
    // 日本語の入り口のパックはローマ字で打つ。
    expect(
      added.lists
          .skip(1)
          .every((l) => l.words.every((w) => isRomajiTarget(w.input))),
      isTrue,
    );
  });

  test('testToggleWelcomeInterestKeepsUnknownIds', () {
    expect(toggleWelcomeInterest(['x/y'], 'language/en'), [
      'language',
      'language/en',
      'x/y',
    ]);
  });

  test('testSampleListsFillTheWeekOnAnyDay', () {
    final weekStart = startOfWeek(
      DateTime.fromMillisecondsSinceEpoch(1800000000000, isUtc: true),
    );
    for (final offset in [0, 3600, 3 * 86400, 6 * 86400 + 3600]) {
      final now = weekStart.add(Duration(seconds: offset + 60));
      final lists = sampleLists(now: now, weekStart: weekStart);
      validateLists(lists);
      expect(lists.expand((l) => l.records).length, 11);
      expect(summarize(lists, now: now).weekCount, 8, reason: '$offset');
      expect(
        lists.every((l) => l.records.every((r) => r.device == sampleDevice)),
        isTrue,
      );
      // 間違えた単語が苦手な単語になる（Web 版のサンプルと同じ）。
      expect(
        [
          for (final w in weakLists(lists))
            [for (final x in w.words) x.word.input],
        ],
        [
          ['git rebase -i', 'git add -p', 'git commit --amend'],
          ['idempotent', 'deprecate', 'throughput'],
        ],
      );
    }
  });
}
