import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

import 'support/packs.dart';

/// typle-ipad の FollowedPackTests.swift のうち関心の分（typle-r の tests/interests.test.cjs と
/// tests/fixtures/default-interests.json）。
void main() {
  test('testInterestOptionsFollowTheSpecTable', () {
    expect(
      [for (final o in interestOptions) '${o.id} ${o.category}'],
      ['language 語学', 'programming プログラミング'],
    );
    expect(
      [for (final c in interestOptions[0].children) c.id],
      [
        for (final id in ['zh', 'ru', 'ko', 'en', 'es', 'fr', 'de', 'cs', 'ja'])
          'language/$id',
      ],
    );
    expect(
      [for (final c in interestOptions[1].children) c.tag],
      [
        'Go',
        'Kotlin',
        'Java',
        'TypeScript',
        'PHP',
        'Ruby',
        'SQL',
        'Linux',
        'Vim',
        'テスト',
        'Node.js',
        'シェル',
        'クラウド',
      ],
    );
  });

  test('testMatchesInterests', () {
    expect(
      matchesInterests(category: '語学', tags: ['中国語'], ['language']),
      isTrue,
    );
    expect(
      matchesInterests(category: 'プログラミング', tags: ['Go'], ['language']),
      isFalse,
    );
    expect(
      matchesInterests(category: ' 語学 ', tags: null, ['language']),
      isTrue,
    );
    const both = ['language', 'language/zh'];
    expect(matchesInterests(category: '語学', tags: ['中国語'], both), isTrue);
    expect(matchesInterests(category: '語学', tags: null, both), isFalse);
    expect(matchesInterests(category: '語学', tags: ['ロシア語'], both), isFalse);
    expect(matchesInterests(category: 'プログラミング', tags: ['中国語'], both), isFalse);
    expect(
      matchesInterests(
        category: 'プログラミング',
        tags: ['go'],
        ['programming', 'programming/go'],
      ),
      isTrue,
    );
    expect(
      matchesInterests(
        category: 'プログラミング',
        tags: [' GO '],
        ['programming', 'programming/go'],
      ),
      isTrue,
    );
    expect(
      matchesInterests(
        category: 'プログラミング',
        tags: ['Go'],
        ['language', 'programming'],
      ),
      isTrue,
    );
    expect(matchesInterests(category: 'プログラミング', tags: ['Go'], []), isFalse);
    expect(
      matchesInterests(category: 'プログラミング', tags: ['Go'], ['x/y']),
      isFalse,
    );
    expect(matchesInterests(category: null, tags: null, ['language']), isFalse);
  });

  test('testToggleAndNormalizeInterests', () {
    expect(toggleInterest([], 'language'), ['language']);
    expect(toggleInterest(['language'], 'language/ru'), [
      'language',
      'language/ru',
    ]);
    expect(toggleInterest(['language', 'language/ru'], 'language/ru'), [
      'language',
    ]);
    expect(toggleInterest(['language'], 'language'), <String>[]);
    expect(
      toggleInterest(['language', 'language/ru', 'programming'], 'language'),
      ['programming'],
    );
    expect(toggleInterest([], 'language/ru'), <String>[]);
    expect(toggleInterest(['programming'], 'language/ru'), ['programming']);
    expect(toggleInterest(['x/y'], 'language'), ['language', 'x/y']);
    expect(toggleInterest(['language', 'x/y'], 'language'), ['x/y']);
    expect(toggleInterest(['programming', 'x/y'], 'language'), [
      'language',
      'programming',
      'x/y',
    ]);
    expect(
      normalizeInterests([
        'programming/go',
        'z',
        'language/ru',
        'language',
        'programming',
        'a',
        'z',
        'language',
      ]),
      ['language', 'language/ru', 'programming', 'programming/go', 'z', 'a'],
    );
  });

  test('testDecodeInterests', () {
    expect(decodeInterests(null), defaultInterests);
    expect(decodeInterests([]), <String>[]);
    expect(decodeInterests(['language', 'x']), ['language', 'x']);
    expect(decodeInterests([for (var i = 0; i < 50; i++) 'i$i']).length, 50);
    expect(decodeInterests(['a' * 50]).length, 1);
    for (final bad in [
      [for (var i = 0; i < 51; i++) 'i$i'],
      ['a' * 51],
      ['a', 'a'],
      [''],
    ]) {
      expect(thrownKey(() => decodeInterests(bad)), 'savedDataCorrupted');
    }
  });

  test('testTheDefaultInterestsAreEveryOptionAndEveryOfficialPackFitsThem', () {
    expect(defaultInterests, [
      for (final o in interestOptions) ...[
        o.id,
        for (final c in o.children) c.id,
      ],
    ]);
    expect(
      defaultInterests,
      (jsonDecode(
        File('test/fixtures/default-interests.json').readAsStringSync(),
      ) as List).cast<String>(),
    );
    for (final entry in officialPacks()) {
      expect(
        matchesInterests(
          category: entry.pack.category,
          tags: entry.pack.tags,
          defaultInterests,
        ),
        isTrue,
        reason: entry.pack.name,
      );
    }
  });
}
