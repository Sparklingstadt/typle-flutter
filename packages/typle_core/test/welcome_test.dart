import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

/// typle-r の tests/welcome.test.cjs（v2.61.0 と v2.65.0）と、ホームのプレビューのサンプルのリスト（v2.67.0）。
void main() {
  test('testEveryChildInterestHasAnEntryPackThatExists', () {
    final ids = {for (final p in officialPacks()) p.catalogId};
    for (final option in interestOptions) {
      for (final child in option.children) {
        final catalogId = welcomePackIds[child];
        expect(catalogId, isNotNull, reason: child);
        expect(ids.contains(catalogId), isTrue, reason: child);
      }
    }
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

  test('testAddOfficialListsKeepsTheListsTheDeviceHas', () {
    const mine = WordList(
      id: 'mine',
      name: 'Mine',
      words: [Word(display: 'a', input: 'a')],
      createdAt: '2026-01-01',
    );
    final packs = welcomePacks(['language/ja']);
    final added = addOfficialLists([mine], packs);
    expect(added.first, mine);
    expect(added.length, 1 + packs.expand((p) => p.lists).length);
    expect(addOfficialLists(added, packs), added);
    // 日本語の入り口のパックはローマ字で打つ。
    expect(
      added.skip(1).every((l) => l.words.every((w) => isRomajiTarget(w.input))),
      isTrue,
    );
  });

  // Swift の同名のテストは Dashboard の summarize で週の回数（8）を数える。ダッシュボードはこのタスクの範囲外なので、
  // 同じ数を、週の始まり以後で now 以前の記録として直に数える。
  test('testSampleListsFillTheWeekOnAnyDay', () {
    final weekStart = DateTime.utc(2027, 1, 11); // 月曜の 0:00（UTC）
    for (final offset in [0, 3600, 3 * 86400, 6 * 86400 + 3600]) {
      final now = weekStart.add(Duration(seconds: offset + 60));
      final lists = sampleLists(now: now, weekStart: weekStart);
      validateLists(lists);
      final records = lists.expand((l) => l.records).toList();
      expect(records.length, 11);
      final inWeek = records.where((r) {
        final date = parseDate(r.date)!;
        return !date.isBefore(weekStart) && !date.isAfter(now);
      });
      expect(inWeek.length, 8, reason: '$offset');
      expect(
        lists.every((l) => l.records.every((r) => r.device == sampleDevice)),
        isTrue,
      );
    }
  });
}
