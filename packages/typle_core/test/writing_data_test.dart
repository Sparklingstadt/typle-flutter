import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

// src/lib/wordLists.ts・src/lib/records.ts が読んで持つ、リストの印 `writing` と記録の `mode`。
void main() {
  String file({
    String list = '"writing":{"language":"zh-Hans"}',
    String record = '"mode":"writing"',
  }) =>
      '{"version":1,"accountId":"g","revision":1,"devices":[],"lists":[{"id":"l","name":"L",$list,"words":[{"display":"爱护","input":"aihu","annotation":""}],"records":[{"id":"r","time":1,"date":"2026-11-02T00:00:00.000Z","accuracy":100,"mistakes":0,"wordCount":1,$record}],"createdAt":"2026-11-02T00:00:00.000Z"}]}';

  String? errorKey(void Function() body) {
    try {
      body();
      return null;
    } on TypleError catch (e) {
      return e.key;
    }
  }

  WorkspaceFile decode(String json) =>
      decodeWorkspaceFile(json, accountId: 'g');

  test('testWritingMarkRoundTrips', () {
    final decoded = decode(file());
    expect(
      decoded.lists[0].writing,
      const WritingMark(language: WritingLanguage.zhHans),
    );
    final again = decode(encodeWorkspaceFile(decoded));
    expect(again.lists, decoded.lists);
    const unmarked = WordList(
      id: 'x',
      name: 'X',
      words: [Word(display: 'a', input: 'a')],
      createdAt: '2026-11-02T00:00:00.000Z',
    );
    expect(unmarked.toJson().containsKey('writing'), isFalse);
  });

  test('testWritingMarkRefusesExtraKeysAndUnknownLanguages', () {
    for (final mark in [
      '"writing":{"language":"xx"}',
      '"writing":{"language":"en","x":1}',
      '"writing":{}',
      '"writing":null',
    ]) {
      expect(
        errorKey(() => decode(file(list: mark))),
        'savedDataUnreadable',
        reason: mark,
      );
    }
  });

  test('testWritingModeRoundTrips', () {
    final decoded = decode(file());
    expect(decoded.lists[0].records[0].mode, 'writing');
    expect(encodeWorkspaceFile(decoded).contains('"mode":"writing"'), isTrue);
  });

  test('testNullModeIsRefused', () {
    expect(
      errorKey(() => decode(file(record: '"mode":null'))),
      'savedDataUnreadable',
    );
  });

  test('testUnknownModeIsRefused', () {
    expect(
      errorKey(() => decode(file(record: '"mode":"x"'))),
      'savedDataCorrupted',
    );
  });

  test('testDuplicateKeepsWritingMark', () {
    final list = decode(file()).lists;
    final copy = duplicateList(
      list,
      id: 'l',
      copyId: 'c',
      suffix: (n) => '（コピー$n）',
    ).copy;
    expect(copy.writing, const WritingMark(language: WritingLanguage.zhHans));
  });

  test('testSaveListKeepsWritingMark', () {
    var lists = decode(file()).lists;
    var edited = lists[0].copyWith(
      writing: const WritingMark(language: WritingLanguage.ja),
    );
    lists = saveList(lists, edited, editing: true);
    expect(lists[0].writing, const WritingMark(language: WritingLanguage.ja));
    edited = edited.copyWith(writing: null);
    expect(saveList(lists, edited, editing: true)[0].writing, isNull);
  });
}
