import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/widgets/toast.dart';
import 'package:typle/lists/pack_file_io.dart';
import 'package:typle/lists/pack_rows.dart';
import 'package:typle/lists/packs_page.dart';
import 'package:typle/platform/file_open.dart';
import 'package:typle/state/providers.dart';
import 'package:typle_core/typle_core.dart';

import 'harness.dart';

/// 選んだファイルの代わり。大きさは [size] と答え、中身を読んだ回数を数える。
class _FakeFile implements PickedFile {
  _FakeFile(this.name, this.bytes, {int? size}) : size = size ?? bytes.length;

  @override
  final String name;
  final Uint8List bytes;
  final int? size;
  int reads = 0;

  @override
  Future<int?> length() async => size;

  @override
  Future<Uint8List> readAsBytes() async {
    reads++;
    return bytes;
  }
}

class _FakeOpener implements FileOpener {
  _FakeOpener(this.file);

  final PickedFile? file;
  List<String>? extensions;
  int calls = 0;

  @override
  Future<({String name, Uint8List bytes})?> pickWordFile() =>
      throw UnimplementedError();

  @override
  Future<PickedFile?> pickFile({required List<String> extensions}) async {
    calls++;
    this.extensions = extensions;
    return file;
  }
}

_FakeFile _text(String text, {String name = 'pack.typle-pack.json'}) =>
    _FakeFile(name, Uint8List.fromList(utf8.encode(text)));

WordPack _pack(String id, String name) =>
    WordPack(id: id, name: name, createdAt: '2026-01-01T00:00:00.000Z');

WordList _list(String id, String pack, String name, List<String> words) =>
    makeList(id, name, words).copyWith(packId: pack);

Library get _own => Library(
  packs: [_pack('p1', 'English Basics'), _pack('p2', 'Kotlin')],
  lists: [
    _list('l1', 'p1', 'Greetings', ['hello', 'thanks']),
    _list('l2', 'p1', 'Numbers', ['one', 'two']),
    _list('l3', 'p2', 'Keywords', ['fun', 'val']),
  ],
);

/// 取り込むパックファイル：名前は「Travel」、リストは 1 つ。
String get _travelFile => encodePackFile(
  Library(
    packs: [_pack('t', 'Travel')],
    lists: [
      _list('t1', 't', 'Airport', ['gate', 'boarding']),
    ],
  ),
  packId: 't',
);

const _noLists =
    '{"format":"typle-pack","version":1,"pack":{"name":"Empty"},"lists":[]}';

/// パック名が maxPackName を超えるファイル（形は読めるが、保存の上限を超える）。
String get _tooLong {
  final root = jsonDecode(_travelFile) as Map<String, Object?>;
  (root['pack']! as Map<String, Object?>)['name'] = 'x' * (maxPackName + 1);
  return jsonEncode(root);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _finishToast(WidgetTester tester) async {
  await tester.pump(ToastNotifier.duration);
  await tester.pumpAndSettle();
}

Library get _saved => container.read(workspaceProvider).value!.library;

void main() {
  group('readPackFile', () {
    test('1 MiB を超えると分かれば、読まずに importTooLarge', () async {
      final file = _FakeFile(
        'big.typle-pack.json',
        Uint8List(0),
        size: maxImportBytes + 1,
      );
      await expectLater(
        readPackFile(file),
        throwsA(
          isA<TypleError>().having((e) => e.key, 'key', 'importTooLarge'),
        ),
      );
      expect(file.reads, 0);
    });

    test('大きさが分からなくても、読んだ中身が 1 MiB を超えれば importTooLarge', () async {
      final file = _FakeFile(
        'big.json',
        Uint8List(maxImportBytes + 1),
        size: null,
      );
      await expectLater(
        readPackFile(file),
        throwsA(
          isA<TypleError>().having((e) => e.key, 'key', 'importTooLarge'),
        ),
      );
    });

    test('ちょうど 1 MiB までは読む', () async {
      final text = _travelFile;
      final file = _FakeFile(
        'ok.json',
        Uint8List.fromList(utf8.encode(text)),
        size: maxImportBytes,
      );
      final pack = await readPackFile(file);
      expect(pack, decodePackFile(text));
      expect(file.reads, 1);
    });

    for (final (name, bytes) in [
      ('JSON でない', utf8.encode('{not json')),
      ('UTF-8 でない', [0xff, 0xfe, 0x00]),
      ('リストがない', utf8.encode(_noLists)),
    ]) {
      test('$name ファイルは packFileUnreadable', () async {
        await expectLater(
          readPackFile(_FakeFile('x.json', Uint8List.fromList(bytes))),
          throwsA(
            isA<TypleError>().having((e) => e.key, 'key', 'packFileUnreadable'),
          ),
        );
      });
    }

    test('pickPackFile は .json を選ばせ、取り消せば null', () async {
      final opener = _FakeOpener(null);
      expect(await pickPackFile(opener), isNull);
      expect(opener.extensions, ['json']);
    });
  });

  test('書き出しは wordFilename の名前と encodePackFile の中身', () {
    final export = packFileExport(_own, _own.packs.first);
    expect(
      export.fileName,
      wordFilename('English Basics', extension: 'typle-pack.json'),
    );
    expect(export.fileName, endsWith('.typle-pack.json'));
    expect(export.text, encodePackFile(_own, packId: 'p1'));
  });

  group('取り込み（単語パックの画面）', () {
    Future<_FakeOpener> open(
      WidgetTester tester,
      PickedFile? file, {
      Library? library,
      double width = 1400,
      double height = 1600,
    }) async {
      final opener = _FakeOpener(file);
      await pumpLists(
        tester,
        library: library ?? _own,
        width: width,
        height: height,
        overrides: [fileOpenerProvider.overrideWithValue(opener)],
      );
      return opener;
    }

    testWidgets('取り込めたらトーストが出て、新しいパックが強調される', (tester) async {
      final opener = await open(tester, _text(_travelFile));
      await _tap(tester, find.byKey(const Key('packs-import')));
      expect(opener.calls, 1);
      final travel = _saved.packs.singleWhere((p) => p.name == 'Travel');
      expect(_saved.packs, hasLength(3));
      expect(
        _saved.lists.where((l) => l.packId == travel.id).map((l) => l.name),
        ['Airport'],
      );
      expect(find.text('「Travel」を作成しました。'), findsOneWidget);
      expect(location, '/edit?pack=${travel.id}');
      expect(
        tester.widget<RowHighlight>(find.byKey(Key('pack-${travel.id}'))).on,
        isTrue,
      );
      await tester.pump(packHighlightDuration);
      await _finishToast(tester);
    });

    testWidgets('同じ名前のパックがあれば（2）が付く', (tester) async {
      final file = encodePackFile(_own, packId: 'p1');
      await open(tester, _text(file));
      await _tap(tester, find.byKey(const Key('packs-import')));
      expect(_saved.packs.map((p) => p.name), contains('English Basics（2）'));
      await tester.pump(packHighlightDuration);
      await _finishToast(tester);
    });

    testWidgets('1 MiB を超えるファイルは読まずに断り、ライブラリは変わらない', (tester) async {
      final file = _FakeFile(
        'big.typle-pack.json',
        Uint8List(0),
        size: maxImportBytes + 1,
      );
      await open(tester, file);
      final before = _saved;
      final revision = repo.revision;
      await _tap(tester, find.byKey(const Key('packs-import')));
      expect(file.reads, 0);
      expect(find.text('ファイルは1 MiB以内にしてください。'), findsOneWidget);
      expect(_saved, before);
      expect(repo.revision, revision);
    });

    for (final (name, text, message) in [
      ('壊れている', '{"format":', '単語パックのファイルとして読み込めませんでした'),
      ('リストがない', _noLists, '単語パックのファイルとして読み込めませんでした'),
      ('上限を超える', _tooLong, 'このファイルの中に、保存できる上限を超える項目があります'),
    ]) {
      testWidgets('$name ファイルは理由を出し、ライブラリは変わらない', (tester) async {
        await open(tester, _text(text));
        final before = _saved;
        final revision = repo.revision;
        await _tap(tester, find.byKey(const Key('packs-import')));
        expect(find.text(message), findsOneWidget);
        expect(_saved, before);
        expect(repo.revision, revision);
      });
    }

    testWidgets('自作のリストが上限なら、ファイルのリストを足せずに理由を出し、ライブラリは変わらない', (tester) async {
      final full = Library(
        packs: [_pack('p1', 'Many')],
        lists: [
          for (var i = 0; i < maxLists; i++)
            _list('m$i', 'p1', 'List $i', ['w']),
        ],
      );
      await open(tester, _text(_travelFile), library: full);
      final before = _saved;
      final revision = repo.revision;
      await _tap(tester, find.byKey(const Key('packs-import')));
      expect(find.text('単語リストは$maxLists件まで保存できます。'), findsWidgets);
      expect(_saved, before);
      expect(repo.revision, revision);
    });

    testWidgets('読めないときは「ファイルを読み込めませんでした。」', (tester) async {
      await open(tester, _ThrowingFile());
      await _tap(tester, find.byKey(const Key('packs-import')));
      expect(find.text('ファイルを読み込めませんでした。'), findsOneWidget);
    });

    testWidgets('取り消せば何も変わらない', (tester) async {
      await open(tester, null);
      final before = _saved;
      await _tap(tester, find.byKey(const Key('packs-import')));
      expect(_saved, before);
      expect(find.textContaining('作成しました'), findsNothing);
    });

    testWidgets('空のときの「ファイルから取り込む」でも取り込める', (tester) async {
      await open(tester, _text(_travelFile), library: Library.empty);
      await _tap(tester, find.byKey(const Key('empty-import')));
      final travel = _saved.packs.single;
      expect(travel.name, 'Travel');
      expect(location, '/edit?pack=${travel.id}');
      expect(find.text('「Travel」を作成しました。'), findsOneWidget);
      await tester.pump(packHighlightDuration);
      await _finishToast(tester);
    });

    testWidgets('幅 375 でも理由がはみ出さない', (tester) async {
      await open(tester, _text(_tooLong), width: 375, height: 812);
      await _tap(tester, find.byKey(const Key('packs-import')));
      expect(tester.takeException(), isNull);
    });
  });
}

/// 読もうとすると失敗するファイル（ディスクの誤りなど）。
class _ThrowingFile implements PickedFile {
  @override
  String get name => 'broken.json';

  @override
  Future<int?> length() async => 10;

  @override
  Future<Uint8List> readAsBytes() async =>
      throw const FileSystemExceptionLike();
}

class FileSystemExceptionLike implements Exception {
  const FileSystemExceptionLike();
}
