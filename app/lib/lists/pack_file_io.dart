import 'dart:convert';

import 'package:typle_core/typle_core.dart';

import '../platform/file_open.dart';

/// パックファイルの拡張子（`<パック名>.typle-pack.json`）。
const packFileExtension = 'typle-pack.json';

/// パックを書き出すファイルの名前と中身。書き出せないパックなら `encodePackFile` が投げる。
({String fileName, String text}) packFileExport(
  Library library,
  WordPack pack,
) => (
  fileName: wordFilename(pack.name, extension: packFileExtension),
  text: encodePackFile(library, packId: pack.id),
);

/// パックファイルを選んで読む。取り消したら null。読めなければ [readPackFile] と同じに投げる。
Future<PackFile?> pickPackFile(FileOpener opener) async {
  // `.typle-pack.json` も拡張子としては `.json`。
  final file = await opener.pickFile(extensions: const ['json']);
  return file == null ? null : readPackFile(file);
}

/// 選んだパックファイルを読む（Swift 版の `readPackFile`）：1 MiB を超えると分かれば読む前に断る
/// （importTooLarge）。UTF-8 でなければ packFileUnreadable。形は `decodePackFile` が確かめる。
Future<PackFile> readPackFile(PickedFile file) async {
  const tooLarge = TypleError('importTooLarge');
  final size = await file.length();
  if (size != null && size > maxImportBytes) {
    throw tooLarge;
  }
  final bytes = await file.readAsBytes();
  if (bytes.length > maxImportBytes) {
    throw tooLarge;
  }
  final String text;
  try {
    text = utf8.decode(bytes);
  } on FormatException {
    throw const TypleError('packFileUnreadable');
  }
  return decodePackFile(text);
}
