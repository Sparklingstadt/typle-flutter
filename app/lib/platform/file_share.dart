import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:typle_core/typle_core.dart';

/// ファイルを OS の共有シートで渡す入口。テストで差し替える。
abstract interface class FileSharer {
  /// [text] を UTF-8 で [fileName] のファイルにして共有する。
  /// [origin] は iPad の共有シートの出る位置（押したボタンの、画面上の四角）。空でない。
  /// 共有シートを閉じただけではエラーにしない。失敗は `TypleError('saveFailed')`。
  Future<void> shareText({
    required String fileName,
    required String text,
    required Rect origin,
  });
}

class SharePlusFileSharer implements FileSharer {
  const SharePlusFileSharer();

  @override
  Future<void> shareText({
    required String fileName,
    required String text,
    required Rect origin,
  }) async {
    try {
      // 一時フォルダーの決まった typle-share に置く。同じ名前のファイルは上書きする（共有するのは最後に書いたもの）。
      final directory = await Directory(
        '${(await getTemporaryDirectory()).path}/typle-share',
      ).create(recursive: true);
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(utf8.encode(text), flush: true);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], sharePositionOrigin: origin),
      );
    } catch (_) {
      // プラグインの Error（null の結果など）も保存の失敗にする。
      throw const TypleError('saveFailed');
    }
  }
}

final fileSharerProvider = Provider<FileSharer>(
  (ref) => const SharePlusFileSharer(),
);
