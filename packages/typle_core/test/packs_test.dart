import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

import 'support/account.dart';

const _word = '{"display":"a","input":"a","annotation":""}';

/// /api/workspace の typle-r v2.1.0 からの答え：フォローしているパック Vimコマンド（2）（pack-vim-beginner）の
/// リストのうち一つだけを単語なしで保存したものと、アカウント自身のパックの二つのリスト。
String answer([String extraPacks = '']) =>
    '''
{"lists":[
  {"id":"mine-1","name":"A","packId":"p-own","createdAt":"2026-01-01","words":[$_word],"records":[]},
  {"id":"f:vim-intermediate","name":"old","packId":"p-vim","origin":{"listId":"vim-intermediate"},"createdAt":"2026-01-01","words":[],
   "records":[{"id":"r","time":5,"date":"2026-01-02T00:00:00.000Z"}]},
  {"id":"mine-2","name":"B","packId":"p-own","createdAt":"2026-01-01","words":[{"display":"b","input":"b","annotation":"","input_type":"code"}],"records":[]}
],"packs":[
  {"id":"p-own","name":"Mine","createdAt":"2026-01-01","shared":true},
  {"id":"p-vim","name":"Vim","createdAt":"2026-01-01","origin":{"catalogId":"pack-vim-beginner","version":1,"followed":true}}$extraPacks
],"devices":[],"interests":["language"],"revision":3,"accountId":"github:1"}
''';

Matcher _error(String key) => throwsA(TypleError(key));

void main() {
  test('testFollowedPacksTakeTheirWordsFromTheCatalog', () {
    final decoded = decodeAccountWorkspace(answer());
    final lists = decoded.lists;
    // フォローしているパックのリストは、最初のリストがあった場所に公式のものが入る。保存してあるものは id と記録を残す。
    expect(lists.map((l) => l.id), [
      'mine-1',
      'p-vim:vim-beginner',
      'f:vim-intermediate',
      'p-vim:vim-advanced',
      'mine-2',
    ]);
    expect(lists.map((l) => l.words.length), [1, 38, 37, 37, 1]);
    expect(lists[2].name, 'Vimコマンド（中級）');
    expect(lists[2].levels, ['中級']);
    expect(lists[2].records.map((r) => r.id), ['r']);
    expect(lists.map((l) => l.isFollowed), [false, true, true, true, false]);
    expect(lists[4].words[0].inputType, 'code');
    expect(decoded.packs?.map((p) => p.id), ['p-own', 'p-vim']);

    // 保存は、読んだままのパックと、単語なしのフォローしているリストを送る。
    final body = encodeAccountWorkspace(decoded);
    final packs = (body['packs'] as List).cast<Map<String, Object?>>();
    expect(packs.map((p) => p['id']), ['p-own', 'p-vim']);
    expect(packs[0]['shared'], true);
    expect((packs[1]['origin'] as Map)['followed'], true);
    expect(packs[1]['category'], 'プログラミング');
    final sent = (body['lists'] as List).cast<Map<String, Object?>>();
    expect(sent.map((l) => (l['words'] as List).length), [1, 0, 0, 0, 1]);
    expect(sent.map((l) => l['packId']), [
      'p-own',
      'p-vim',
      'p-vim',
      'p-vim',
      'p-own',
    ]);
    expect(((sent[4]['words'] as List)[0] as Map)['input_type'], 'code');
    expect(
      sent.any(
        (l) => l['group'] != null || l['category'] != null || l['tags'] != null,
      ),
      isFalse,
    );
  });

  test('testCopiesBeforeV0_98AreRemoved', () {
    const unfollowed =
        ',{"id":"p-old","name":"Old","createdAt":"2026-01-01","origin":{"catalogId":"pack-vim","version":1}}';
    const official =
        ',{"id":"pack-vim","name":"Vimコマンド","createdAt":"2026-01-01"}';
    final decoded = decodeAccountWorkspace(answer(unfollowed + official));
    expect(decoded.packs?.map((p) => p.id), ['p-own', 'p-vim']);
  });

  test('testFollowedListsAreNotChanged', () {
    final lists = decodeAccountWorkspace(answer()).lists;
    final edited = lists[1].copyWith(name: 'Mine now');
    expect(
      () => saveList(lists, edited, editing: true),
      _error('packFollowed'),
    );
    expect(() => deleteList(lists, id: lists[1].id), _error('packFollowed'));
    expect(
      deleteList(lists, id: 'mine-1').map((l) => l.id),
      lists.skip(1).map((l) => l.id),
    );
    // コピーはアカウント自身のリストで、保存がそれ自身のパックに入れる。
    final copy = duplicateList(
      lists,
      id: lists[1].id,
      copyId: 'c',
      suffix: (_) => '（コピー）',
    ).copy;
    expect(copy.packId, isNull);
    expect(copy.isFollowed, isFalse);
    expect(copy.words.length, 38);
  });

  test('testNewListsGetAPackOfTheirOwn', () {
    final decoded = decodeAccountWorkspace(answer());
    // 名前は同じパックのリストとだけ照らす。
    var lists = saveList(
      decoded.lists,
      WordList(
        id: 'new',
        name: 'mine',
        words: const [Word(display: 'x', input: 'x')],
        createdAt: '2026-02-01',
      ),
      editing: false,
    );
    lists = saveList(
      lists,
      WordList(
        id: 'new-2',
        name: 'A',
        words: const [Word(display: 'x', input: 'x')],
        createdAt: '2026-02-01',
      ),
      editing: false,
    );
    final renamed = lists[0].copyWith(name: 'B');
    expect(
      () => saveList(lists, renamed, editing: true),
      _error('listNameDuplicate'),
    );
    // リストのないパックは送らない。保存はそれを持てない。
    lists = deleteList(lists, id: 'mine-1');
    lists = deleteList(lists, id: 'mine-2');
    final body = encodeAccountWorkspace(decoded.withLists(lists));
    final packs = (body['packs'] as List).cast<Map<String, Object?>>();
    expect(packs.map((p) => p['id']), ['p-vim', 'pack-new', 'pack-new-2']);
    expect(packs.map((p) => p['name']), ['Vim', 'mine（2）', 'A']);
    expect(
      (body['lists'] as List)
          .cast<Map<String, Object?>>()
          .reversed
          .take(2)
          .toList()
          .reversed
          .map((l) => l['packId']),
      ['pack-new', 'pack-new-2'],
    );
  });

  // 単語パックより前に保存したアカウントは、これまでどおり保存する：バックエンドがパックを作る。
  test('testListsWithoutPacks', () {
    final decoded = decodeAccountWorkspace(
      '{"lists":[{"id":"x","name":"X","createdAt":"2026-01-01","words":[$_word],"records":[]}],"packs":null,"devices":[],"revision":2,"accountId":"github:1"}',
    );
    expect(decoded.packs, isNull);
    expect(encodeAccountWorkspace(decoded).containsKey('packs'), isFalse);
  });

  // 名前の重なり除けと長さの切り詰めは libraryToSave を通して確かめる。
  test('libraryToSave は小文字の重なりを避ける', () {
    WordList list(String id, String name) => WordList(
      id: id,
      name: name,
      words: const [Word(display: 'x', input: 'x')],
      createdAt: '2026-02-01',
    );
    final saved = libraryToSave(
      packs: const [],
      lists: [list('1', 'a'), list('2', 'A'), list('3', 'A')],
    );
    expect(saved.packs.map((p) => p.name), ['a', 'A（2）', 'A（3）']);
  });

  test('libraryToSave は長い名前を切って重なりを避け、サロゲートを割らない', () {
    WordList list(String id, String name) => WordList(
      id: id,
      name: name,
      words: const [Word(display: 'x', input: 'x')],
      createdAt: '2026-02-01',
    );
    final name = '${'a' * 199} b';
    final saved = libraryToSave(
      packs: const [],
      lists: [list('1', name), list('2', name)],
    );
    expect(saved.packs.map((p) => p.name), [name, '${'a' * 197}（2）']);
    final emoji = '${'a' * 196}😀';
    final more = libraryToSave(
      packs: const [],
      lists: [list('1', emoji), list('2', emoji)],
    );
    expect(more.packs[1].name, '${'a' * 196}（2）');
  });

  test('startingLibrary は公式パックを全部フォローし、最初の保存は単語なしで送る', () {
    var n = 0;
    final start = startingLibrary(
      now: DateTime.utc(2026, 1, 1),
      newId: () => 'p${n++}',
    );
    expect(start.packs.length, officialPacks().length);
    expect(start.packs.length, 80);
    expect(
      start.lists.map((l) => l.origin?.listId),
      officialLists().map((l) => l.id),
    );
    expect(
      start.lists.map((l) => l.words),
      officialLists().map((l) => l.words),
    );
    expect(
      start.lists.map((l) => l.writing),
      officialLists().map((l) => l.writing),
    );
    expect(start.lists.every((l) => l.isFollowed), isTrue);
    expect(start.packs.first.id, 'p0');
    expect(
      start.packs.first.followedCatalogId,
      officialPacks().first.catalogId,
    );
    expect(start.lists.first.id, 'p0:${officialPacks().first.lists.first.id}');
    expect(start.lists.first.createdAt, '2026-01-01T00:00:00.000Z');
    final first = encodeAccountWorkspace(
      AccountWorkspace(revision: 0, lists: start.lists, packs: start.packs),
    );
    expect((first['packs'] as List).length, 80);
    expect(
      (first['lists'] as List).cast<Map<String, Object?>>().every(
        (l) => (l['words'] as List).isEmpty,
      ),
      isTrue,
    );
  });

  test('followOfficial は続けて当てても変わらず、カタログにないフォローは消す', () {
    final decoded = decodeAccountWorkspace(answer());
    final again = followOfficial(packs: decoded.packs!, lists: decoded.lists);
    expect(again.packs, decoded.packs);
    expect(again.lists, decoded.lists);
    final gone = WordPack.fromJson({
      'id': 'p-gone',
      'name': 'Gone',
      'createdAt': 'x',
      'origin': {'catalogId': 'pack-nothing', 'version': 1, 'followed': true},
    });
    expect(followOfficial(packs: [gone], lists: const []).packs, isEmpty);
  });

  test('WordPack.create はラベルの空を書き出さず、origin はフォローの印を持つ', () {
    final pack = WordPack.create(
      id: 'i',
      name: 'N',
      createdAt: 'c',
      category: '',
      tags: const [],
      description: '',
      origin: (catalogId: 'x', version: 2),
    );
    expect(pack.toJson(), {
      'id': 'i',
      'name': 'N',
      'createdAt': 'c',
      'origin': {'catalogId': 'x', 'version': 2, 'followed': true},
    });
    expect(pack.followedCatalogId, 'x');
  });
}
