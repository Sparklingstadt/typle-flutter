import 'followed_packs.dart';
import 'pack_editing.dart';
import 'pack_file.dart';
import 'packs.dart';

// カタログの画面が公式パックですること（typle-r の src/lib/catalogChoices.ts）。

/// 公式パックと、ライブラリがフォローしているか。
class CatalogEntry {
  final OfficialPack entry;
  final bool followed;

  const CatalogEntry({required this.entry, required this.followed});
}

/// カタログの各パックに `followed`：ライブラリにそのパックのフォロー中のパックがあるか。
List<CatalogEntry> catalogEntries(
  Library library, {
  List<OfficialPack>? official,
}) => [
  for (final entry in official ?? officialPacks())
    CatalogEntry(
      entry: entry,
      followed: library.packs.any(
        (p) => p.isFollowed && p.origin?.catalogId == entry.catalogId,
      ),
    ),
];

/// 関心の画面のスイッチ：ライブラリがその公式パックをフォローするか。
class CatalogChoice {
  final String catalogId;
  final bool follow;

  const CatalogChoice({required this.catalogId, required this.follow});

  @override
  bool operator ==(Object other) =>
      other is CatalogChoice &&
      other.catalogId == catalogId &&
      other.follow == follow;

  @override
  int get hashCode => Object.hash(catalogId, follow);
}

/// 選びの中の公式パックを、選んだとおりにフォローする：入れて、まだフォローしていないパックは（選びの順に）終わりに
/// フォローし、切ってフォローしているパックはフォローを外す（パックとリストと記録を消す）。[ids] はフォローする
/// パックの id。
Library applyCatalogChoices(
  Library library,
  List<CatalogChoice> choices, {
  List<OfficialPack>? official,
  NewPackIds Function(OfficialPack entry)? ids,
  DateTime? now,
}) {
  final catalog = official ?? officialPacks();
  var next = library;
  for (final choice in choices) {
    final followed = next.packs
        .where((p) => p.isFollowed && p.origin?.catalogId == choice.catalogId)
        .firstOrNull;
    if (choice.follow && followed == null) {
      final entry = catalog
          .where((e) => e.catalogId == choice.catalogId)
          .firstOrNull;
      next = followPack(
        next,
        official: catalog,
        catalogId: choice.catalogId,
        ids: entry == null
            ? const NewPackIds(pack: '', lists: [])
            : (ids ?? (e) => followIds(e))(entry),
        now: now,
      );
    } else if (!choice.follow && followed != null) {
      next = deletePack(next, packId: followed.id);
    }
  }
  return next;
}
