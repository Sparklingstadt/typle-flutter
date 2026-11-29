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

    test('fixture の写しは typle-r と同じ', () {
      for (final dir in [
        'writing',
        'records',
        'packs',
        'follow',
        'pack-file',
      ]) {
        final names =
            Directory('$typleR/tests/fixtures/$dir')
                .listSync()
                .map((e) => e.uri.pathSegments.last)
                .where((n) => n.endsWith('.json'))
                .toList()
              ..sort();
        final copied = Directory(
          'test/fixtures/$dir',
        ).listSync().map((e) => e.uri.pathSegments.last).toList()..sort();
        expect(copied, names, reason: dir);
        for (final name in names) {
          expect(
            read('test/fixtures/$dir/$name'),
            read('$typleR/tests/fixtures/$dir/$name'),
            reason: '$dir/$name',
          );
        }
      }
      expect(
        read('test/fixtures/default-interests.json'),
        read('$typleR/tests/fixtures/default-interests.json'),
      );
      final ipad =
          Platform.environment['TYPLE_IPAD'] ?? '$typleR/../typle-ipad';
      final before = File(
        '$ipad/TypleCore/Tests/TypleCoreTests/Fixtures/migration/before-packs.json',
      );
      if (!before.existsSync()) {
        markTestSkipped('typle-ipad が見つからない（TYPLE_IPAD）');
        return;
      }
      expect(
        read('test/fixtures/migration/before-packs.json'),
        before.readAsStringSync(),
      );
    });
  }, skip: typleR == null ? 'TYPLE_R が未設定' : false);
}
