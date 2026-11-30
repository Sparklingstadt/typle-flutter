import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:typle/l10n/app_localizations.dart';
import 'package:typle/l10n/error_text.g.dart';
import 'package:typle_core/typle_core.dart';

Map<String, String> _messages(String locale) {
  final json = jsonDecode(
    File('lib/l10n/app_$locale.arb').readAsStringSync(),
  ) as Map<String, dynamic>;
  return {
    for (final e in json.entries)
      if (!e.key.startsWith('@')) e.key: e.value as String,
  };
}

Set<String> _placeholders(String message) =>
    // plural/select の枝（=1{run}・other{runs}）は引数ではない。
    RegExp(r'(?<!=\d|other)\{(\w+)\}')
        .allMatches(message)
        .map((m) => m.group(1)!)
        .toSet();

void main() {
  final ja = _messages('ja');
  final en = _messages('en');

  test('ja と en のキーが同じ', () {
    expect(en.keys.toSet(), ja.keys.toSet());
    expect(ja, isNotEmpty);
  });

  test('各キーのプレースホルダー名が ja と en で同じ', () {
    for (final key in ja.keys) {
      expect(_placeholders(en[key]!), _placeholders(ja[key]!), reason: key);
    }
  });

  test('Swift 版にない文言（l10n-overrides.json の additions）が両方の言語にある', () {
    final overrides = jsonDecode(
      File('../scripts/l10n-overrides.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final additions = overrides['additions'] as Map<String, dynamic>;
    for (final locale in ['ja', 'en']) {
      final messages = locale == 'ja' ? ja : en;
      for (final entry in (additions[locale] as Map<String, dynamic>).entries) {
        final name = entry.key
            .split('.')
            .indexed
            .map(
              (e) =>
                  e.$1 == 0 ? e.$2 : e.$2[0].toUpperCase() + e.$2.substring(1),
            )
            .join();
        expect(messages[name], entry.value, reason: '$locale $name');
      }
    }
    expect(
      (additions['ja'] as Map).keys.toSet(),
      (additions['en'] as Map).keys.toSet(),
    );
  });

  test('端末を限る言い方（iPad・Mac）が残っていない', () {
    for (final m in [ja, en]) {
      for (final e in m.entries) {
        expect(e.value, isNot(contains('iPad')), reason: e.key);
        expect(e.value, isNot(contains('Mac')), reason: e.key);
      }
    }
  });

  test('保存先を指す文言は「この端末」でなく「このアプリ」と言う', () {
    const keys = [
      'dashboardSourceLocal',
      'storageLocal',
      'settingsLanguageNote',
      'errorsLocalReadFailed',
      'errorsLocalWriteFailed',
      'devicesCurrentHeading',
      'devicesCurrentChangeLabel',
      'devicesDialogUse',
      'devicesDescription',
    ];
    for (final k in keys) {
      expect(ja[k], isNotNull, reason: k);
      expect(ja[k], isNot(contains('この端末')), reason: k);
    }
  });

  test('errorText は {name} を埋める', () {
    final l = lookupAppLocalizations(const Locale('ja'));
    expect(
      errorText(l, const TypleError('listLimit', {'max': '150'})),
      '単語リストは150件まで保存できます。',
    );
    final e = lookupAppLocalizations(const Locale('en'));
    expect(
      errorText(e, const TypleError('listLimit', {'max': '150'})),
      'You can save up to 150 word lists.',
    );
  });

  test('英語の数の文言は 1 のとき単数になる', () {
    final e = lookupAppLocalizations(const Locale('en'));
    expect(e.practiceHeaderWordCount(1), '1 word');
    expect(e.practiceHeaderWordCount(2), '2 words');
    expect(e.practiceHeaderWordCount(0), '0 words');
    expect(e.devicesUsage(1, 'x'), startsWith('Practised 1 time · '));
    expect(e.devicesUsage(3, 'x'), startsWith('Practised 3 times · '));
    expect(e.dashboardWeekTimes(1), '1 run');
    expect(e.devicesCount(1), '1 device');
    expect(e.recordsFilterCount(1), '1 record');
    expect(e.practiceResultMistakes(1), '1 mistake');
    expect(e.practiceResultCorrect(1), '1 character');
    expect(e.wordListsRowPracticed(1, 'x'), startsWith('Practiced 1 time · '));
    expect(e.wordListsRowPracticed(2, 'x'), startsWith('Practiced 2 times'));
    expect(e.recordsDaySummary(1, 'x'), '1 run · x');
    expect(e.practiceProgressValue(1, 1), '1 / 1 word');
    expect(e.practiceProgressValue(1, 5), '1 / 5 words');
    expect(e.wordListsImportAppendHint(3, 1), contains('add 1 word after'));
    expect(e.tourPacksStats(1, 2), '1 list · 2 words');
    // 日本語はそのまま。
    final j = lookupAppLocalizations(const Locale('ja'));
    expect(j.practiceHeaderWordCount(1), '1語');
  });

  test('知らないキーでも例外にならず、キーを返す', () {
    final l = lookupAppLocalizations(const Locale('ja'));
    expect(errorText(l, const TypleError('noSuchKey')), 'noSuchKey');
  });

  test('英語の単位は 1 のとき単数（1 run・1 day・1 word・1 time）', () {
    final e = lookupAppLocalizations(const Locale('en'));
    expect(e.dashboardWeekCountUnit(1), 'run');
    expect(e.dashboardWeekCountUnit(2), 'runs');
    expect(e.dashboardWeekStreakUnit(1), 'day');
    expect(e.dashboardWeekStreakUnit(0), 'days');
    expect(e.rankingsDetailStatsRunsUnit(1), 'run');
    expect(e.practiceResultMissedReview(1), 'Practice the 1 missed word');
    expect(e.practiceResultMissedReview(5), 'Practice the 5 missed words');
    expect(e.practiceResultMissedCount(1), '1 time');
    expect(e.practiceResultMissedCount(2), '2 times');
    final j = lookupAppLocalizations(const Locale('ja'));
    expect(j.dashboardWeekCountUnit(1), '回');
    expect(j.dashboardWeekStreakUnit(3), '日');
  });

  test('en の plural はどれも =1 と other の枝を持つ（stringsdict 由来のものも含め全部）', () {
    var count = 0;
    for (final e in en.entries) {
      for (final (one, other) in _pluralBranches(e.value)) {
        count++;
        expect(one, isNotNull, reason: '${e.key}: =1 の枝がない');
        expect(other, isNotNull, reason: '${e.key}: other の枝がない');
      }
    }
    // パック・関心・単語一覧の文言が入って増えた。数が減ったら、plural が消えたことになる。
    expect(count, greaterThanOrEqualTo(69));
  });

  test('ja の plural は other だけ（日本語は数で形を変えない）', () {
    for (final e in ja.entries) {
      for (final (one, other) in _pluralBranches(e.value)) {
        expect(one, isNull, reason: e.key);
        expect(other, isNotNull, reason: e.key);
      }
    }
  });
}

/// `{pN, plural, =1{…} other{…}}` を見つけ、枝の中身を返す。枝の中の入れ子の波括弧も数える。
List<(String?, String?)> _pluralBranches(String message) {
  final found = <(String?, String?)>[];
  for (final m in RegExp(r'\{p\d+, plural, ').allMatches(message)) {
    var i = m.end;
    String? one, other;
    while (i < message.length && message[i] != '}') {
      if (message[i] == ' ') {
        i++;
        continue;
      }
      final open = message.indexOf('{', i);
      final name = message.substring(i, open);
      var depth = 0, j = open;
      for (; j < message.length; j++) {
        if (message[j] == '{') depth++;
        if (message[j] == '}' && --depth == 0) break;
      }
      final body = message.substring(open + 1, j);
      if (name == '=1') one = body;
      if (name == 'other') other = body;
      i = j + 1;
    }
    found.add((one, other));
  }
  return found;
}
