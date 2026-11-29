import 'dart:convert';

import 'dates.dart';
import 'devices.dart';
import 'followed_packs.dart';
import 'interests.dart';
import 'models.dart';
import 'packs.dart';
import 'support.dart';
import 'welcome.dart' show starterPacks;
import 'writing.dart' show composedText;
import 'word_lists.dart';

/// 何も保存していない端末が始めるもの：スターターパック（starterPacks）をフォローした状態。最初の保存がそれを残す。
/// 公式パックを全部フォローしても保存の大きさは変わらない（単語は保存しない）が、ツアー（welcome.dart）は人が選ぶ
/// パックを勧める。
Library startingLibrary({
  List<OfficialPack>? official,
  DateTime? now,
  String Function()? newId,
}) {
  final catalog = official ?? officialPacks();
  var library = Library.empty;
  for (final entry in starterPacks(official: catalog)) {
    // スターターパックは空のライブラリに入るので、フォローは失敗しない。
    try {
      library = followPack(
        library,
        official: catalog,
        catalogId: entry.catalogId,
        now: now,
        newId: newId,
      );
    } on TypleError {
      continue;
    }
  }
  return library;
}

/// ローカルの workspace ファイル。Web 版のブラウザ保存（`typle-r:guest-workspace:v1`、src/lib/storage/guest.ts）と
/// 同じ形：`{version: 1, accountId, revision, lists, packs, devices, interests}`。フォローしているパックのリストは
/// 単語なしで保存し、読むときにカタログが戻す。
class WorkspaceFile {
  final String accountId;
  final int revision;
  final WorkspaceDocument document;

  const WorkspaceFile({
    required this.accountId,
    required this.revision,
    required this.document,
  });

  /// 保存の形のリスト（Swift の `WorkspaceFile.lists`）。画面の形は `document.lists`。
  List<WordList> get lists => document.library.lists;
  List<WordPack> get packs => document.library.packs;
  List<PracticeDevice> get devices => document.devices;
  List<String> get interests => document.interests;

  @override
  bool operator ==(Object other) =>
      other is WorkspaceFile &&
      other.accountId == accountId &&
      other.revision == revision &&
      other.document == document;

  @override
  int get hashCode => Object.hash(accountId, revision, document);
}

/// 保存した workspace は、アカウントと同じく 1 MiB までのリストとパックを持てる。
const maxWorkspaceBytes = 1024 * 1024;

/// ファイルの中身。項目がない・型が違えば [FormatException]（Swift の Decodable と同じ厳しさ）。
class _WorkspaceBody {
  final int version;
  final String accountId;
  final int revision;
  final List<WordList> lists;

  /// パック以前（v0.67.0 まで）のファイルでは null。migrateLists が移す。
  final List<WordPack>? packs;
  final List<PracticeDevice> devices;

  /// 保存していなければ null：既定（全部の関心）。
  final List<String>? interests;

  _WorkspaceBody({
    required this.version,
    required this.accountId,
    required this.revision,
    required this.lists,
    required this.packs,
    required this.devices,
    required this.interests,
  });

  factory _WorkspaceBody.fromJson(Map<String, Object?> json) {
    final version = json['version'];
    final revision = json['revision'];
    final accountId = json['accountId'];
    final lists = json['lists'];
    final devices = json['devices'];
    final packs = json['packs'];
    final interests = json['interests'];
    if (version is! num ||
        revision is! num ||
        accountId is! String ||
        lists is! List ||
        devices is! List ||
        (packs != null && packs is! List) ||
        (interests != null &&
            (interests is! List || interests.any((i) => i is! String)))) {
      throw const FormatException('workspace file is malformed');
    }
    Map<String, Object?> object(Object? value) => value is Map
        ? value.cast<String, Object?>()
        : throw const FormatException('expected an object');
    return _WorkspaceBody(
      version: _int(version),
      accountId: accountId,
      revision: _int(revision),
      lists: [for (final l in lists) WordList.fromJson(object(l))],
      packs: packs == null
          ? null
          : [for (final p in packs as List) WordPack.fromJson(object(p))],
      devices: [for (final d in devices) PracticeDevice.fromJson(object(d))],
      interests: interests == null
          ? null
          : List<String>.from(interests as List),
    );
  }
}

int _int(num value) =>
    integralOrNull(value) ??
    (throw const FormatException('expected an integer'));

/// workspace ファイルを読む。パック以前のファイルは移し（migrateLists）、フォローしているパックはカタログにそろえる
/// （followOfficial）。そのリストの単語はカタログが戻す。
WorkspaceFile decodeWorkspaceFile(
  String json, {
  required String accountId,
  List<OfficialPack>? official,
  DateTime? now,
  String Function()? newId,
}) {
  final _WorkspaceBody body;
  try {
    final decoded = jsonDecode(json);
    if (decoded is! Map) {
      throw const FormatException('workspace file must be an object');
    }
    body = _WorkspaceBody.fromJson(decoded.cast<String, Object?>());
  } on FormatException {
    throw const TypleError('savedDataUnreadable');
  } on TypeError {
    throw const TypleError('savedDataUnreadable');
  }
  if (body.version != 1 || body.accountId != accountId || body.revision < 0) {
    throw const TypleError('savedDataUnreadable');
  }
  final devices = decodeDevices(body.devices);
  final interests = decodeInterests(body.interests);
  final catalog = official ?? officialPacks();
  final packs = body.packs;
  final Library library;
  if (packs != null) {
    library = followOfficial(
      normalizeLibrary(lists: body.lists, packs: packs),
      official: catalog,
    );
  } else {
    library = migrateLists(
      body.lists,
      official: catalog,
      now: now,
      newId: newId,
    );
  }
  validateLists(library.lists);
  return WorkspaceFile(
    accountId: accountId,
    revision: body.revision,
    document: WorkspaceDocument(
      library: library,
      devices: devices,
      interests: interests,
    ),
  );
}

/// 上限の 1 MiB を見るのは、Swift と同じくここ（書き出し）：リストとパックの JSON が超えれば `guestQuotaExceeded`。
/// フォローしているパックのリストの単語は保存しないので数えない。
String encodeWorkspaceFile(WorkspaceFile file) {
  validateLists(file.lists);
  validateLibrary(file.document.library);
  decodeDevices(file.devices);
  final saved = withoutFollowedWords(file.document.library);
  final lists = [for (final l in saved.lists) l.toJson()];
  final packs = [for (final p in saved.packs) p.toJson()];
  if (utf8.encode(jsonEncode({'lists': lists, 'packs': packs})).length >
      maxWorkspaceBytes) {
    throw const TypleError('guestQuotaExceeded');
  }
  return jsonEncode({
    'version': 1,
    'accountId': file.accountId,
    'revision': file.revision,
    'lists': lists,
    'packs': packs,
    'devices': [for (final d in file.devices) d.toJson()],
    'interests': file.interests,
  });
}

/// パック以前に保存したファイルのリストを移す。この端末は公式のリストを自分のリストに写していた：
/// - id が公式リストの id で、名前と単語が公式リストと同じリストは、その公式パックのリストになり、フォローする
///   （公式パックごとに 1 つのパックを、最初のリストがあった場所に）。記録・苦手な単語の練習・createdAt は、
///   followPack が作るのと同じ id `<pack id>:<official list id>` で残る。パックのほかのリストはカタログから来る
///   （パックをフォローすると全部のリストが来る）。単語・名前・レベルはカタログのもの。
/// - それ以外のリストは、そのリストの名前・category・tags で自分のパックを持つ（repairLibrary）。名前か単語
///   （display・input・annotation・input_type）を変えた公式リストの写しも同じで、単語を残す。その公式パックの
///   ほかのリストはフォローしてもよく、パックの名前の重なりは repairLibrary が分ける。
/// 記録・端末・設定は残る。
Library migrateLists(
  List<WordList> lists, {
  List<OfficialPack>? official,
  DateTime? now,
  String Function()? newId,
}) {
  final catalog = official ?? officialPacks();
  final make = newId ?? randomId;
  final entryOf = <String, OfficialPack>{};
  final itemOf = <String, OfficialPackList>{};
  for (final entry in catalog) {
    for (final item in entry.lists) {
      if (!entryOf.containsKey(item.id)) {
        entryOf[item.id] = entry;
        itemOf[item.id] = item;
      }
    }
  }
  final packs = <WordPack>[];
  final followed = <String, String>{};
  // 自分のパックに公式パックの id は付けない。followOfficial が古い写しと取り違える。
  final packIds = {for (final e in catalog) e.catalogId};
  final created = isoString(now ?? DateTime.now());
  final placed = <WordList>[];
  for (final list in lists) {
    var moved = withoutLabels(list).copyWith(origin: null);
    final entry = entryOf[list.id];
    final item = itemOf[list.id];
    // この端末で単語か名前を変えた写しは、カタログに従うと変更を失う：記録ごと自分のリストのまま。
    if (entry != null && item != null && !isEditedCopy(list, item)) {
      var packId = followed[entry.catalogId];
      if (packId == null) {
        packId = make();
        followed[entry.catalogId] = packId;
        packIds.add(packId);
        packs.add(
          WordPack(
            id: packId,
            name: entry.pack.name,
            createdAt: created,
            origin: PackOrigin(
              catalogId: entry.catalogId,
              version: entry.version,
            ),
          ),
        );
      }
      placed.add(
        moved.copyWith(
          id: '$packId:${list.id}',
          packId: packId,
          origin: ListOrigin(listId: list.id),
        ),
      );
      continue;
    }
    // リストの場所に、リストが持っていたラベルで自分のパック。
    var id = 'pack-${list.id}';
    var n = 2;
    while (packIds.contains(id)) {
      id = 'pack-${list.id}-$n';
      n += 1;
    }
    packIds.add(id);
    final labels = labelsOf(category: list.category, tags: list.tags);
    packs.add(
      WordPack(
        id: id,
        name: jsTrim(list.name),
        createdAt: list.createdAt,
        category: labels.category,
        tags: labels.tags,
      ),
    );
    moved = moved.copyWith(packId: id);
    placed.add(moved);
  }
  return followOfficial(
    repairLibrary(Library(packs: packs, lists: placed)),
    official: catalog,
  );
}

/// パック以前に保存したリストが、写した公式リストと、名前か単語（display・input・annotation・input_type）で違うか。
/// Swift の String の == と同じく正準等価で比べる（カタログには濁点を分けて書いた名前がある）。
bool isEditedCopy(WordList list, OfficialPackList item) {
  if (!_sameText(list.name, item.name) ||
      list.words.length != item.words.length) {
    return true;
  }
  for (final (i, word) in list.words.indexed) {
    final other = item.words[i];
    if (!_sameText(word.display, other.display) ||
        !_sameText(word.input, other.input) ||
        !_sameText(word.annotation, other.annotation) ||
        word.inputType != other.inputType) {
      return true;
    }
  }
  return false;
}

bool _sameText(String a, String b) =>
    a == b || composedText(a) == composedText(b);
