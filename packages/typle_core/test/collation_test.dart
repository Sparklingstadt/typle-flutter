import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

/// scripts/gen-collation.mjs が Node の `Intl.Collator(locale, {numeric: true})` で並べた期待値
/// （0 なら UTF-16 の順）。Web 版の名前の並びと同じになるかを見る。
void main() {
  final names = (jsonDecode(
    File('test/fixtures/collation_names.json').readAsStringSync(),
  ) as List).cast<String>();
  final expected = jsonDecode(
    File('test/fixtures/collation_order.json').readAsStringSync(),
  ) as Map<String, Object?>;

  List<String> sorted(List<String> items, String locale) => stableSorted(
    items,
    (a, b) => compareNames(a, b, numeric: true, locale: locale),
  );

  for (final locale in ['ja', 'en']) {
    test('$locale：${names.length} の名前を Web 版（ICU）と同じ順に並べる', () {
      expect(sorted(names, locale), (expected[locale]! as List).cast<String>());
      // 逆から並べても同じ（入力の順によらない）。
      expect(
        sorted(names.reversed.toList(), locale),
        (expected[locale]! as List).cast<String>(),
      );
    });
  }

  test('ja：漢字は JIS の順（英語→社会→数学→日本語→理科）', () {
    expect(sorted(['英語', '数学', '日本語', '理科', '社会'], 'ja'), [
      '英語',
      '社会',
      '数学',
      '日本語',
      '理科',
    ]);
    expect(sorted(['中1 英単語', '中2 英単語', '高1 英単語', '小学生'], 'ja'), [
      '高1 英単語',
      '小学生',
      '中1 英単語',
      '中2 英単語',
    ]);
  });

  test('記号は数字と文字より前、小文字は大文字より前、ー は前のかなの母音', () {
    for (final locale in ['ja', 'en']) {
      expect(sorted(['あいさつ', 'Basic', '1年', '【初級】英単語'], locale), [
        '【初級】英単語',
        '1年',
        'Basic',
        'あいさつ',
      ]);
      expect(sorted(['APPLE', 'Apple', 'apple'], locale), [
        'apple',
        'Apple',
        'APPLE',
      ]);
    }
    expect(sorted(['らいおん', 'ラーメン', 'らあ'], 'ja'), ['らあ', 'ラーメン', 'らいおん']);
  });

  test('数は値で比べ、前の 0 だけ違うものは元の文字列で決める', () {
    expect(compareNames('リスト2', 'リスト10', numeric: true), lessThan(0));
    expect(compareNames('リスト２', 'リスト１０', numeric: true), lessThan(0));
    expect(compareNames('list 10', 'list 2'), lessThan(0));
    expect(compareNames('list 01', 'list 1', numeric: true), lessThan(0));
    expect(compareNames('list 1', 'list 01', numeric: true), greaterThan(0));
    expect(compareNames('x', 'x', numeric: true), 0);
  });

  test('ロケールは ja が既定で、ja 以外は en の表', () {
    expect(compareNames('英語', '数学'), compareNames('英語', '数学', locale: 'ja'));
    expect(compareNames('英語', '数学', locale: 'ja'), lessThan(0));
    expect(compareNames('英語', '数学', locale: 'en'), greaterThan(0));
    expect(
      compareNames('英語', '数学', locale: 'fr'),
      compareNames('英語', '数学', locale: 'en'),
    );
  });
}
