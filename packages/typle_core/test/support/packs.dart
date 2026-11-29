import 'dart:convert';
import 'dart:io';

import 'package:typle_core/typle_core.dart';

// typle-ipad の PackSupport.swift（typle-r の tests/helpers.cjs）。

/// 見せるとおりで、小文字で打つ単語。
List<Word> words(List<String> texts) => [
  for (final t in texts) Word(display: t, input: t.toLowerCase()),
];

const stamp = '2026-10-01T00:00:00.000Z';

WordList list(
  String id,
  String name,
  String? packId, {
  List<Word>? words,
  List<StoredRecord> records = const [],
  String createdAt = stamp,
  List<String>? levels,
  WritingMark? writing,
}) => WordList(
  id: id,
  name: name,
  words: words ?? const [Word(display: 'ls', input: 'ls')],
  records: records,
  createdAt: createdAt,
  levels: levels,
  packId: packId,
  writing: writing,
);

WordPack pack(
  String id,
  String name, {
  String? category,
  List<String>? tags,
  String? description,
  PackOrigin? origin,
}) => WordPack(
  id: id,
  name: name,
  createdAt: stamp,
  description: description,
  category: category,
  tags: tags,
  origin: origin,
);

/// [body] が投げる TypleError の key。投げなければ null。
String? thrownKey(Object? Function() body) {
  try {
    body();
    return null;
  } on TypleError catch (e) {
    return e.key;
  } catch (e) {
    return '$e';
  }
}

List<String> fixtureNames(String directory) =>
    Directory('test/fixtures/$directory')
        .listSync()
        .map((e) => e.uri.pathSegments.last)
        .where((n) => n.endsWith('.json'))
        .toList()
      ..sort();

String fixtureText(String directory, String name) =>
    File('test/fixtures/$directory/$name').readAsStringSync();

Map<String, Object?> _object(Object? v) => (v as Map).cast<String, Object?>();

/// fixture のライブラリ（`{packs, lists}`。packs は null のこともある）。
({List<WordPack>? packs, List<WordList> lists}) library(Object? value) {
  final object = _object(value);
  final packs = object['packs'];
  return (
    packs: packs == null
        ? null
        : [for (final p in packs as List) WordPack.fromJson(_object(p))],
    lists: [
      for (final l in object['lists'] as List) WordList.fromJson(_object(l)),
    ],
  );
}

Object? json(String text) => jsonDecode(text);
