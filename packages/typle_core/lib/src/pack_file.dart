// パックファイル（Swift の PackFile.swift）。
//
// 計画5 のタスク7 は、フォローが使う NewPackIds だけをここに置く。パックファイルの読み書き（addPackFile・
// importPackFile・copyPack）はタスク9 で足す。

/// 新しいパックと、そのリストの id。リストごとに順に 1 つずつ。
class NewPackIds {
  final String pack;
  final List<String> lists;

  const NewPackIds({required this.pack, required this.lists});

  @override
  bool operator ==(Object other) =>
      other is NewPackIds &&
      other.pack == pack &&
      other.lists.length == lists.length &&
      [for (var i = 0; i < lists.length; i++) lists[i] == other.lists[i]]
          .every((e) => e);

  @override
  int get hashCode => Object.hash(pack, Object.hashAll(lists));
}
