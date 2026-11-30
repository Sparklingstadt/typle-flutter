import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typle_core/typle_core.dart';

/// 選んだファイル。中身はまだ読んでいない：大きさを見てから読むかを決められる。
abstract interface class PickedFile {
  String get name;

  /// ファイルの大きさ（バイト）。分からなければ null。
  Future<int?> length();

  Future<Uint8List> readAsBytes();
}

/// ファイルを選ぶ入口。テストで差し替える。
abstract interface class FileOpener {
  /// 選んだ単語ファイル（csv・tsv・txt）の名前と中身。取り消したら null。
  /// 上限（[maxImportBytes]）より大きいと分かれば、読まずに `TypleError('importTooLarge')` を投げる。
  Future<({String name, Uint8List bytes})?> pickWordFile();

  /// 拡張子が [extensions] のどれかのファイルを選ぶ。読まずに返す。取り消したら null。
  /// [pickWordFile] と違い、失敗（ピッカーがすでに開いている PlatformException など）は TypleError に写さずにそのまま
  /// 投げる。呼ぶ側は TypleError だけでなく、どの失敗も受ける。
  Future<PickedFile?> pickFile({required List<String> extensions});
}

class FilePickerOpener implements FileOpener {
  const FilePickerOpener();

  @override
  Future<({String name, Uint8List bytes})?> pickWordFile() async {
    try {
      final file = await pickFile(extensions: const ['csv', 'tsv', 'txt']);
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

  @override
  Future<PickedFile?> pickFile({required List<String> extensions}) async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: extensions,
    );
    return file == null ? null : _PlatformPickedFile(file);
  }
}

class _PlatformPickedFile implements PickedFile {
  const _PlatformPickedFile(this.file);

  final PlatformFile file;

  @override
  String get name => file.name;

  @override
  Future<int?> length() => file.length();

  @override
  Future<Uint8List> readAsBytes() => file.readAsBytes();
}

final fileOpenerProvider = Provider<FileOpener>(
  (ref) => const FilePickerOpener(),
);
