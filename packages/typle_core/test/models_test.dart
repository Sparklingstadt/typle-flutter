import 'dart:convert';

import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

final minimalList = <String, Object?>{
  'id': 'x',
  'name': 'X',
  'createdAt': '2026-01-01',
  'words': [
    {'display': 'a', 'input': 'a', 'annotation': ''},
  ],
  'records': <Object?>[],
};

void main() {
  // Swift の DateTests.testStoredForms は dates_test.dart にある。
  test('testRecallModeSurvivesLocalAndAccountRoundTrip（モードは JSON の読み書きで残る）', () {
    // アカウント・ローカルのファイル包み（decodeAccountWorkspace・decodeWorkspaceFile）は WorkspaceFile を移す
    // Task 6 で足す。ここでは両方が使う StoredRecord と WordList の JSON の往復だけを確かめる。
    const records =
        '[{"id":"r1","time":5,"date":"2026-01-01T00:00:00.000Z","wordCount":1,"mode":"recall"},'
        '{"id":"r2","time":9,"date":"2026-01-02T00:00:00.000Z","wordCount":1}]';
    const lists =
        '[{"id":"x","name":"X","createdAt":"2026-01-01","words":[{"display":"a","input":"a","annotation":""}],"records":$records}]';
    final decoded = [
      for (final l in jsonDecode(lists) as List)
        WordList.fromJson(l as Map<String, Object?>),
    ];
    expect(decoded[0].records[0].mode, 'recall');
    expect(decoded[0].records[1].mode, isNull);
    final body = jsonEncode([for (final l in decoded) l.toJson()]);
    expect('"mode":"recall"'.allMatches(body).length, 1, reason: body);
    expect('"mode"'.allMatches(body).length, 1, reason: body);
  });

  test('mode と writing の null は拒む', () {
    expect(
      () => StoredRecord.fromJson({
        'time': 1.0,
        'date': '2026-01-01',
        'mode': null,
      }),
      throwsA(anything),
    );
    expect(
      () => WordList.fromJson({...minimalList, 'writing': null}),
      throwsA(anything),
    );
  });

  test('writing は language だけを持つ印を読む', () {
    final list = WordList.fromJson({
      ...minimalList,
      'writing': {'language': 'zh-Hans'},
    });
    expect(list.writing!.language, WritingLanguage.zhHans);
    expect(list.toJson()['writing'], {'language': 'zh-Hans'});
    expect(
      () => WordList.fromJson({
        ...minimalList,
        'writing': {'language': 'xx'},
      }),
      throwsA(anything),
    );
    expect(
      () => WordList.fromJson({
        ...minimalList,
        'writing': {'language': 'en', 'extra': 1},
      }),
      throwsA(anything),
    );
  });

  test('必須項目がない・型が違うと拒む', () {
    expect(
      () => StoredRecord.fromJson({'date': '2026-01-01'}),
      throwsA(anything),
    );
    expect(
      () => StoredRecord.fromJson({'time': '1', 'date': '2026-01-01'}),
      throwsA(anything),
    );
    expect(
      () => WordList.fromJson({...minimalList}..remove('records')),
      throwsA(anything),
    );
    expect(
      () => Word.fromJson({'display': 'a', 'input': 'a'}),
      throwsA(anything),
    );
  });

  test('ない項目は書き出さない・input_type のキー名', () {
    final json = Word(
      display: 'ls',
      input: 'ls',
      inputType: 'command',
    ).toJson();
    expect(json['input_type'], 'command');
    expect(
      Word(display: 'a', input: 'a').toJson().containsKey('input_type'),
      isFalse,
    );
    expect(const StoredRecord(time: 1, date: 'd').toJson(), {
      'time': 1.0,
      'date': 'd',
    });
    final list = WordList.fromJson(minimalList).toJson();
    for (final key in [
      'category',
      'tags',
      'group',
      'levels',
      'packId',
      'origin',
      'writing',
    ]) {
      expect(list.containsKey(key), isFalse, reason: key);
    }
  });

  test('等価性と copyWith とフォロー', () {
    final a = WordList.fromJson(minimalList);
    expect(a, WordList.fromJson(minimalList));
    expect(a.hashCode, WordList.fromJson(minimalList).hashCode);
    expect(a.isFollowed, isFalse);
    final followed = a.copyWith(
      origin: const ListOrigin(listId: 'o'),
      tags: ['Go'],
    );
    expect(followed.isFollowed, isTrue);
    expect(followed.copyWith(origin: null).isFollowed, isFalse);
    expect(followed, isNot(a));
    expect(WordList.fromJson(followed.toJson()), followed);
  });

  test('WordPack は id・name・createdAt を求め、知らない項目は保存されたまま持つ', () {
    expect(
      () => WordPack.fromJson({'id': 'p', 'name': 'P'}),
      throwsA(anything),
    );
    final pack = WordPack.fromJson({
      'id': 'p',
      'name': 'P',
      'createdAt': 'x',
      'extra': [1],
      'origin': {'catalogId': 'c', 'version': 1, 'followed': true},
    });
    expect(pack.isFollowed, isTrue);
    expect(pack.origin?.catalogId, 'c');
    expect(pack.extra, {
      'extra': [1],
    });
    expect(pack.toJson()['extra'], [1]);
  });

  test('stableSorted は100件の同点で元の順を保つ', () {
    final items = List.generate(100, (i) => (key: i % 2, order: i));
    final sorted = stableSorted(items, (a, b) => a.key.compareTo(b.key));
    expect(
      sorted.where((e) => e.key == 0).map((e) => e.order),
      List.generate(50, (i) => i * 2),
    );
    expect(
      sorted.where((e) => e.key == 1).map((e) => e.order),
      List.generate(50, (i) => i * 2 + 1),
    );
  });

  test('codePoints は絵文字とサロゲートペアを1文字にする', () {
    expect(codePoints('a👍𠮷'), ['a', '👍', '𠮷']);
  });

  test('jsTrim', () {
    expect(jsTrim(' \t\n　A B  '), 'A B');
    expect(jsTrim('   '), '');
  });

  test('compareNames', () {
    expect(compareNames('b', 'A'), greaterThan(0));
    expect(compareNames('a', 'A'), lessThan(0)); // ICU と同じく小文字が先
    expect(compareNames('list 10', 'list 2'), lessThan(0));
    expect(compareNames('list 10', 'list 2', numeric: true), greaterThan(0));
    expect(compareNames('list 02', 'list 2', numeric: true), isNot(0));
    expect(compareNames('x', 'x', numeric: true), 0);
  });

  // Web 版の Intl.Collator(locale, {numeric: true}) と同じ並び（ICU との突き合わせは collation_test.dart）。
  group('compareNames（Intl.Collator と同じ順）', () {
    List<String> sorted(List<String> names, {bool numeric = true}) =>
        stableSorted(names, (a, b) => compareNames(a, b, numeric: numeric));

    test('数字は数として比べる（リスト2 < リスト10）', () {
      expect(compareNames('リスト2', 'リスト10', numeric: true), lessThan(0));
      expect(sorted(['リスト10', 'リスト2', 'リスト1']), ['リスト1', 'リスト2', 'リスト10']);
    });

    test('カタカナとひらがなは同じ文字として混ざって並ぶ', () {
      expect(sorted(['うし', 'イカ', 'いぬ', 'アヒル']), ['アヒル', 'イカ', 'いぬ', 'うし']);
      expect(sorted(['ｲｶ', 'いぬ', 'あひる']), ['あひる', 'ｲｶ', 'いぬ']);
    });

    test('記号付きの文字は元の文字と並ぶ（Ä は A のところ）', () {
      expect(sorted(['Zebra', 'Banana', 'Apple', 'Äpfel']), [
        'Äpfel',
        'Apple',
        'Banana',
        'Zebra',
      ]);
      expect(sorted(['こうえん', 'がっこう', 'かき']), ['かき', 'がっこう', 'こうえん']);
    });

    test('全角の英数字は半角と同じに比べる', () {
      expect(sorted(['リスト１０', 'リスト２']), ['リスト２', 'リスト１０']);
      expect(sorted(['abd', 'ＡＢＣ']), ['ＡＢＣ', 'abd']);
      expect(compareNames('Ｌｉｓｔ 2', 'list 10', numeric: true), lessThan(0));
    });

    test('畳むと同じなら元の文字列で決める（0 にはしない）', () {
      expect(compareNames('あ', 'ア'), lessThan(0));
      expect(compareNames('ア', 'あ'), greaterThan(0));
      expect(compareNames('か', 'が'), lessThan(0));
      expect(compareNames('A', 'Ａ'), lessThan(0));
      expect(compareNames('Ä', 'A'), isNot(0));
    });
  });

  test('randomId は小文字の UUID v4', () {
    final id = randomId();
    expect(
      id,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
    expect(randomId(), isNot(id));
  });

  test('TypleError と WorkspaceDocument の等価性', () {
    expect(
      const TypleError('a', {'k': 'v'}),
      const TypleError('a', {'k': 'v'}),
    );
    expect(const TypleError('a'), isNot(const TypleError('b')));
    final doc = WorkspaceDocument.fromLists([WordList.fromJson(minimalList)]);
    expect(doc, WorkspaceDocument.fromLists([WordList.fromJson(minimalList)]));
    expect(
      doc.hashCode,
      WorkspaceDocument.fromLists([WordList.fromJson(minimalList)]).hashCode,
    );
    expect(doc.copyWith(library: Library.empty), isNot(doc));
    expect(doc.copyWith(interests: ['language']), isNot(doc));
  });

  test('整数の time・accuracy は整数で書き、読むと double に戻る', () {
    final whole = jsonEncode(
      const StoredRecord(time: 5, date: '2026-01-01', accuracy: 100).toJson(),
    );
    expect(whole, contains('"time":5,'));
    expect(whole, contains('"accuracy":100'));
    expect(whole, isNot(contains('5.0')));
    expect(
      jsonEncode(const StoredRecord(time: 5.5, date: '2026-01-01').toJson()),
      contains('"time":5.5'),
    );
    final back = StoredRecord.fromJson(
      jsonDecode(whole) as Map<String, Object?>,
    );
    expect(back.time, isA<double>());
    expect(back.accuracy, isA<double>());
    expect(back.time, 5.0);
  });
}
