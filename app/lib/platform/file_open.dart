import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typle_core/typle_core.dart';

/// 単語ファイルを選ぶ入口。テストで差し替える。
abstract interface class FileOpener {
  /// 選んだファイルの名前と中身。取り消したら null。
  /// 上限（[maxImportBytes]）より大きいと分かれば、読まずに `TypleError('importTooLarge')` を投げる。
  Future<({String name, Uint8List bytes})?> pickWordFile();
}

class FilePickerOpener implements FileOpener {
  const FilePickerOpener();

  @override
  Future<({String name, Uint8List bytes})?> pickWordFile() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['csv', 'tsv', 'txt'],
      );
      if (file == null) {
        return null;
      }
      final length = await file.length();
      if (length != null && length > maxImportBytes) {
        throw const TypleError('importTooLarge');
      }
      return (name: file.name, bytes: await file.readAsBytes());
    } on TypleError {
      rethrow;
    } on Exception {
      // PlatformException・FileSystemException など。画面には一般の失敗の文言を出す。
      throw const TypleError('workspaceRequestFailed');
    }
  }
}

final fileOpenerProvider = Provider<FileOpener>(
  (ref) => const FilePickerOpener(),
);
