import 'dart:convert';

import 'package:typle_core/typle_core.dart';

/// アカウントの workspace の読み書き（Swift の AccountWorkspace）は typle_core の範囲外。
/// Packs の規則（followOfficial・startingLibrary・libraryToSave）を通して試すための、テスト用の最小の再現。
class AccountWorkspace {
  final int revision;
  final List<WordList> lists;
  final List<WordPack>? packs;

  const AccountWorkspace({
    required this.revision,
    required this.lists,
    required this.packs,
  });

  AccountWorkspace withLists(List<WordList> lists) =>
      AccountWorkspace(revision: revision, lists: lists, packs: packs);
}

Map<String, Object?> _object(Object? v) => (v as Map).cast<String, Object?>();

AccountWorkspace decodeAccountWorkspace(String json) {
  final body = _object(jsonDecode(json));
  final lists = [
    for (final l in body['lists'] as List) WordList.fromJson(_object(l)),
  ];
  final packs = body['packs'] == null
      ? null
      : [for (final p in body['packs'] as List) WordPack.fromJson(_object(p))];
  final revision = body['revision'] as int;
  if (revision == 0) {
    final start = startingLibrary();
    validateLists(start.lists);
    return AccountWorkspace(
      revision: revision,
      lists: start.lists,
      packs: start.packs,
    );
  }
  if (packs != null) {
    final followed = followOfficial(packs: packs, lists: lists);
    validateLists(followed.lists);
    return AccountWorkspace(
      revision: revision,
      lists: followed.lists,
      packs: followed.packs,
    );
  }
  validateLists(lists);
  return AccountWorkspace(revision: revision, lists: lists, packs: null);
}

Map<String, Object?> encodeAccountWorkspace(AccountWorkspace workspace) {
  var lists = workspace.lists;
  var packs = workspace.packs;
  if (packs != null) {
    final saved = libraryToSave(packs: packs, lists: lists);
    packs = saved.packs;
    lists = saved.lists;
  }
  return {
    'lists': [for (final l in lists) l.toJson()],
    if (packs != null) 'packs': [for (final p in packs) p.toJson()],
    'revision': workspace.revision,
  };
}
