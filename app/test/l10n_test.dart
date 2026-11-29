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
    RegExp(r'\{(\w+)\}').allMatches(message).map((m) => m.group(1)!).toSet();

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

  test('知らないキーでも例外にならず、キーを返す', () {
    final l = lookupAppLocalizations(const Locale('ja'));
    expect(errorText(l, const TypleError('noSuchKey')), 'noSuchKey');
  });
}
