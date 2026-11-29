import 'dart:convert';

import 'package:collection/collection.dart';

import 'devices.dart';
import 'models.dart';
import 'support.dart' show integralOrNull;
import 'welcome.dart';
import 'word_lists.dart';

/// この端末が始まるときのリスト：スターターパック（starterPacks）のリスト。最初の保存までこれを見せ、保存がこの端末
/// 自身のリストとして残す。公式のリストを全部（typle-r v2.71.0 から 1.2 MB）は workspace に入らない。ツアー
/// （welcome.dart）は、選んだパックから始める。
List<WordList> initialLists() => officialLists(starterPacks());

const _listEq = ListEquality<Object?>();

/// ローカルの workspace ファイル。Web 版のブラウザ保存（`typle-r:guest-workspace:v1`）と同じ形。
class WorkspaceFile {
  final int version;
  final String accountId;
  final int revision;
  final List<WordList> lists;
  final List<PracticeDevice> devices;

  /// 保存された単語パックと関心。中身の意味づけは Library（計画5 のタスク6）で、ここでは読んだものをそのまま書き戻す。
  /// ないとき（パック以前の保存）は null で、書き出さない。
  final List<Map<String, Object?>>? packs;
  final List<String>? interests;

  const WorkspaceFile._({
    required this.version,
    required this.accountId,
    required this.revision,
    required this.lists,
    required this.devices,
    this.packs,
    this.interests,
  });

  WorkspaceFile({
    required String accountId,
    required int revision,
    required WorkspaceDocument document,
    List<Map<String, Object?>>? packs,
    List<String>? interests,
  }) : this._(
         version: 1,
         accountId: accountId,
         revision: revision,
         lists: document.lists,
         devices: document.devices,
         packs: packs,
         interests: interests,
       );

  /// Swift の Decodable と同じ厳しさ：項目がない・型が違えば [FormatException]。
  factory WorkspaceFile.fromJson(Map<String, Object?> json) {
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
        (json.containsKey('packs') && packs is! List) ||
        (json.containsKey('interests') &&
            (interests is! List || interests.any((i) => i is! String)))) {
      throw const FormatException('workspace file is malformed');
    }
    return WorkspaceFile._(
      version: _int(version),
      accountId: accountId,
      revision: _int(revision),
      lists: [
        for (final l in lists)
          WordList.fromJson((l as Map).cast<String, Object?>()),
      ],
      devices: [
        for (final d in devices)
          PracticeDevice.fromJson((d as Map).cast<String, Object?>()),
      ],
      packs: packs == null
          ? null
          : [
              for (final p in packs as List)
                (p is Map
                    ? p.cast<String, Object?>()
                    : throw const FormatException('pack must be an object')),
            ],
      interests: interests == null
          ? null
          : List<String>.from(interests as List),
    );
  }

  Map<String, Object?> toJson() => {
    'version': version,
    'accountId': accountId,
    'revision': revision,
    'lists': [for (final l in lists) l.toJson()],
    'devices': [for (final d in devices) d.toJson()],
    if (packs != null) 'packs': packs,
    if (interests != null) 'interests': interests,
  };

  WorkspaceDocument get document =>
      WorkspaceDocument(lists: lists, devices: devices);

  WorkspaceFile copyWith({
    List<WordList>? lists,
    List<PracticeDevice>? devices,
  }) => WorkspaceFile._(
    version: version,
    accountId: accountId,
    revision: revision,
    lists: lists ?? this.lists,
    devices: devices ?? this.devices,
    packs: packs,
    interests: interests,
  );

  @override
  bool operator ==(Object other) =>
      other is WorkspaceFile &&
      other.version == version &&
      other.accountId == accountId &&
      other.revision == revision &&
      _listEq.equals(other.lists, lists) &&
      _listEq.equals(other.devices, devices) &&
      const DeepCollectionEquality().equals(other.packs, packs) &&
      _listEq.equals(other.interests, interests);

  @override
  int get hashCode => Object.hash(
    version,
    accountId,
    revision,
    _listEq.hash(lists),
    _listEq.hash(devices),
    const DeepCollectionEquality().hash(packs),
    interests == null ? null : _listEq.hash(interests),
  );
}

int _int(num value) =>
    integralOrNull(value) ??
    (throw const FormatException('expected an integer'));

/// 保存した workspace は、アカウントと同じく 1 MiB までのリストを持てる。
const maxWorkspaceBytes = 1024 * 1024;

WorkspaceFile decodeWorkspaceFile(String json, {required String accountId}) {
  final WorkspaceFile file;
  try {
    final decoded = jsonDecode(json);
    if (decoded is! Map) {
      throw const FormatException('workspace file must be an object');
    }
    file = WorkspaceFile.fromJson(decoded.cast<String, Object?>());
  } on FormatException {
    throw const TypleError('savedDataUnreadable');
  } on TypeError {
    throw const TypleError('savedDataUnreadable');
  }
  if (file.version != 1 || file.accountId != accountId || file.revision < 0) {
    throw const TypleError('savedDataUnreadable');
  }
  validateLists(file.lists);
  return file.copyWith(devices: decodeDevices(file.devices));
}

/// 上限の 1 MiB を見るのは、Swift と同じくここ（書き出し）：リストの JSON が超えれば `guestQuotaExceeded`。
String encodeWorkspaceFile(WorkspaceFile file) {
  validateLists(file.lists);
  decodeDevices(file.devices);
  if (utf8.encode(jsonEncode([for (final l in file.lists) l.toJson()])).length >
      maxWorkspaceBytes) {
    throw const TypleError('guestQuotaExceeded');
  }
  return jsonEncode(file.toJson());
}
