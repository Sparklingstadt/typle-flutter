import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:typle_core/src/resources/catalog_json.g.dart';
import 'package:typle_core/src/resources/romaji_json.g.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('.g.dart の定数は同じ名前の .json と同じ中身', () {
    expect(
      jsonDecode(catalogJson),
      jsonDecode(read('lib/src/resources/catalog.json')),
    );
    expect(
      jsonDecode(romajiJson),
      jsonDecode(read('lib/src/resources/romaji.json')),
    );
  });

  final typleR = Platform.environment['TYPLE_R'];
  group('typle-r との同期', () {
    late Directory out;
    setUpAll(() {
      out = Directory.systemTemp.createTempSync('typle_sync');
      final result = Process.runSync('node', [
        '../../scripts/sync-from-typle-r.mjs',
        typleR!,
        out.path,
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
    });
    tearDownAll(() => out.deleteSync(recursive: true));

    test('catalog.json は typle-r から作ったものと同じ', () {
      expect(
        read('lib/src/resources/catalog.json'),
        read('${out.path}/catalog.json'),
      );
      expect(
        read('lib/src/resources/catalog_json.g.dart'),
        read('${out.path}/catalog_json.g.dart'),
      );
    });

    test('romaji.json は typle-r の romajiTable.json と同じ', () {
      expect(
        read('lib/src/resources/romaji.json'),
        read('$typleR/src/lib/romajiTable.json'),
      );
      expect(
        read('lib/src/resources/romaji_json.g.dart'),
        read('${out.path}/romaji_json.g.dart'),
      );
    });

    test('match.json は typle-r の fixture と同じ', () {
      expect(
        read('test/fixtures/writing/match.json'),
        read('$typleR/tests/fixtures/writing/match.json'),
      );
    });
  }, skip: typleR == null ? 'TYPLE_R が未設定' : false);
}
