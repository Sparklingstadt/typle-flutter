import 'dart:convert';
import 'dart:typed_data';

import 'models.dart';
import 'support.dart';
import 'word_lists.dart';

// src/lib/wordFormat.ts

/// これより大きな単語ファイルは、読む前に断る。
const maxImportBytes = 1024 * 1024;

enum WordFileFormat {
  csv('csv'),
  tsv('tsv');

  final String value;
  const WordFileFormat(this.value);

  int get _delimiter => this == csv ? 0x2C : 0x09;

  /// ファイル名の拡張子の形式。ほかのファイルは null。
  static WordFileFormat? fromFileName(String fileName) {
    final base = fileName.split('/').last;
    final dot = base.lastIndexOf('.');
    if (dot <= 0 || dot == base.length - 1) {
      return null;
    }
    final extension = base.substring(dot + 1).toLowerCase();
    for (final f in values) {
      if (f.value == extension) {
        return f;
      }
    }
    return null;
  }
}

const _unsafe = {
  0x3C,
  0x3E,
  0x3A,
  0x22,
  0x2F,
  0x5C,
  0x7C,
  0x3F,
  0x2A,
}; // < > : " / \ | ? *
final _reserved = RegExp(
  r'^(con|prn|aux|nul|com[1-9]|lpt[1-9])(\.|$)',
  caseSensitive: false,
);

bool _isDotOrSpace(int rune) => rune == 0x2E || rune == 0x20;

/// wordFilename（src/lib/wordFormat.ts）：どの OS でも保存できる、リストの単語のファイル名。パスに使えない文字と
/// 制御文字は `_` にする。両端の点と空白は落とす。80 UTF-16 単位で切る（JavaScript の `slice` と同じ。ただし
/// 文字は割らない：JavaScript は半分残す）。空なら `word-list`。Windows の装置名（`CON` など）は前に `_` を置く。
///
/// 拡張子は [format] か [extension] のどちらか 1 つで決める。[extension] はパックファイルの `typle-pack.json`
/// など（downloadPackFile）。Swift は `wordFilename(_:format:)` と `wordFilename(_:extension:)` の 2 つ。
String wordFilename(String name, {WordFileFormat? format, String? extension}) {
  if ((format == null) == (extension == null)) {
    throw ArgumentError('pass either format or extension');
  }
  final ext = extension ?? format!.value;
  var runes = [
    for (final r in name.runes) r < 32 || _unsafe.contains(r) ? 0x5F : r,
  ];
  var start = 0;
  while (start < runes.length && _isDotOrSpace(runes[start])) {
    start++;
  }
  var end = runes.length;
  while (end > start && _isDotOrSpace(runes[end - 1])) {
    end--;
  }
  runes = runes.sublist(start, end);
  var units = 0;
  final kept = <int>[];
  for (final r in runes) {
    units += r > 0xFFFF ? 2 : 1;
    if (units > 80) {
      break;
    }
    kept.add(r);
  }
  while (kept.isNotEmpty && _isDotOrSpace(kept.last)) {
    kept.removeLast();
  }
  final base = kept.isEmpty ? 'word-list' : String.fromCharCodes(kept);
  return '${_reserved.hasMatch(base) ? '_' : ''}$base.$ext';
}

/// UTF-8 の単語ファイルを読む。ほかの文字コードと、上限を超える大きさは断る。
List<Word> parseWordData(Uint8List data, WordFileFormat format) {
  if (data.length > maxImportBytes) {
    throw const TypleError('importTooLarge');
  }
  final String text;
  try {
    text = const Utf8Decoder().convert(data);
  } on FormatException {
    throw const TypleError('importFileEncoding');
  }
  return parseWordFile(text, format);
}

/// CSV と TSV を読む。引用符のエスケープと、引用された複数行の欄も読む。
List<Word> parseWordFile(String source, WordFileFormat format) {
  if (utf8.encode(source).length > maxImportBytes) {
    throw const TypleError('importTooLarge');
  }
  final delimiter = format._delimiter;
  final text = source.runes.toList();
  var i = 0;
  if (text.isNotEmpty && text.first == 0xFEFF) {
    i = 1;
  }
  final rows = <({List<String> cells, int line})>[];
  var cells = <String>[];
  var value = StringBuffer();
  var quoted = false, closed = false;
  var line = 1, start = 1;
  TypleError fail() => TypleError('importQuote', {'line': '$line'});
  void field() {
    cells.add(value.toString());
    value = StringBuffer();
    closed = false;
  }

  void row() {
    final explicit = closed;
    field();
    if (cells.length > 1 ||
        cells.any((c) => jsTrim(c).isNotEmpty) ||
        explicit) {
      rows.add((cells: cells, line: start));
    }
    cells = [];
  }

  while (i < text.length) {
    final c = text[i];
    final next = i + 1 < text.length ? text[i + 1] : null;
    if (quoted) {
      if (c == 0x22) {
        if (next == 0x22) {
          value.writeCharCode(0x22);
          i += 1;
        } else {
          quoted = false;
          closed = true;
        }
      } else {
        value.writeCharCode(c);
        if (c == 0x0A || (c == 0x0D && next != 0x0A)) {
          line += 1;
        }
      }
    } else if (c == delimiter) {
      field();
    } else if (c == 0x0D || c == 0x0A) {
      row();
      if (c == 0x0D && next == 0x0A) {
        i += 1;
      }
      line += 1;
      start = line;
    } else if (closed) {
      throw fail();
    } else if (c == 0x22) {
      if (value.isNotEmpty) {
        throw fail();
      }
      quoted = true;
    } else {
      value.writeCharCode(c);
    }
    i += 1;
  }
  if (quoted) {
    throw fail();
  }
  row();
  final header = rows.isEmpty
      ? <String>[]
      : [
          for (final c in rows.removeAt(0).cells)
            jsTrim(c) == 'anotation' ? 'annotation' : jsTrim(c),
        ];
  if (!header.contains('input') || !header.contains('display')) {
    throw const TypleError('importHeaderRequired');
  }
  if (header.toSet().length != header.length) {
    throw const TypleError('importHeaderDuplicate');
  }
  if (header.any(
    (h) => !const ['input', 'display', 'annotation'].contains(h),
  )) {
    throw const TypleError('importHeaderUnknown');
  }
  if (rows.isEmpty) {
    throw const TypleError('importNoRows');
  }
  if (rows.length > maxWords) {
    throw const TypleError('importTooManyRows');
  }
  return [
    for (final (:cells, :line) in rows)
      () {
        if (cells.length != header.length) {
          throw TypleError('importColumnCount', {'line': '$line'});
        }
        String get(String name) {
          final index = header.indexOf(name);
          return index < 0 ? '' : cells[index];
        }

        final word = Word(
          display: get('display'),
          input: get('input'),
          annotation: get('annotation'),
        );
        if (jsTrim(word.input).isEmpty || jsTrim(word.display).isEmpty) {
          throw TypleError('importFieldRequired', {'line': '$line'});
        }
        if (word.input.length > maxWordField ||
            word.display.length > maxWordField ||
            word.annotation.length > maxAnnotation) {
          throw TypleError('importFieldTooLong', {'line': '$line'});
        }
        return word;
      }(),
  ];
}

/// 入力する文字をそのまま残す：空白・引用符・改行も。
String encodeWordCsv(List<Word> words) {
  String cell(String value) => '"${value.replaceAll('"', '""')}"';
  return '\u{FEFF}input,display,annotation\r\n'
      '${words.map((w) => [w.input, w.display, w.annotation].map(cell).join(',')).join('\r\n')}\r\n';
}
