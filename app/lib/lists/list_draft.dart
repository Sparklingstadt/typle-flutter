import 'package:typle_core/typle_core.dart';

/// エディタが持つ単語の行。[key] は行ごとの目印で、並べ替えや削除をしても同じ行を指す。
typedef DraftRow = ({Object key, Word word});

/// 編集中のリスト（Swift 版の `ListEditorView` の `name`・`chosenPack`・`level`・`rows`・`writing`）。
/// 入力する文字が空欄のあいだは表示と同じ意味で、保存するときに表示と同じにする。
/// カテゴリ・タグなどは編集せず、元のリストのまま残す（保存では `saveListInPack` がパックのものとして外す）。
class ListDraft {
  const ListDraft({
    this.name = '',
    this.category,
    this.tags,
    this.packId,
    this.level = '',
    this.writing,
    required this.rows,
  });

  /// 新しいリストの下書き：空の名前と空の行が 1 つ。[packId] は入れるパック（null なら新しいパック）。
  factory ListDraft.empty({String? packId}) =>
      ListDraft(packId: packId, rows: [emptyRow()]);

  /// 保存済みのリストを編集する形にする：入力する文字が表示と同じなら空欄で見せる。レベルは最初の 1 つ。
  /// [packId] は選んでいるパック（自作でなければ null にして渡す）。
  factory ListDraft.fromList(WordList list, {String? packId}) => ListDraft(
    name: list.name,
    category: list.category,
    tags: list.tags,
    packId: packId,
    level: list.levels?.firstOrNull ?? '',
    writing: list.writing,
    rows: [
      for (final word in list.words)
        (
          key: Object(),
          word: Word(
            display: word.display,
            input: word.input == word.display ? '' : word.input,
            annotation: word.annotation,
            inputType: word.inputType,
          ),
        ),
    ],
  );

  static DraftRow emptyRow() =>
      (key: Object(), word: const Word(display: '', input: ''));

  final String name;
  final String? category;
  final List<String>? tags;

  /// 入れるパック。null なら、リスト名の新しいパック。
  final String? packId;

  /// 難易度（初級など）。1 つまでで、空ならなし。
  final String level;
  final WritingMark? writing;
  final List<DraftRow> rows;

  /// 何か書いてある行（インポートで残す行と、保存する語数の数え方）。
  static bool filled(Word word) =>
      word.display.isNotEmpty ||
      word.input.isNotEmpty ||
      word.annotation.isNotEmpty;

  int get filledCount => rows.where((r) => filled(r.word)).length;

  ListDraft copyWith({
    String? name,
    Object? packId = _unset,
    String? level,
    Object? writing = _unset,
    List<DraftRow>? rows,
  }) => ListDraft(
    name: name ?? this.name,
    category: category,
    tags: tags,
    packId: identical(packId, _unset) ? this.packId : packId as String?,
    level: level ?? this.level,
    writing: identical(writing, _unset)
        ? this.writing
        : writing as WritingMark?,
    rows: rows ?? this.rows,
  );

  ListDraft addRow() => copyWith(rows: [...rows, emptyRow()]);

  /// [index] の行を [word] に替える。
  ListDraft setWord(int index, Word word) => copyWith(
    rows: [
      for (final (i, row) in rows.indexed)
        if (i == index) (key: row.key, word: word) else row,
    ],
  );

  ListDraft moveRow(int from, int to) {
    if (from == to ||
        from < 0 ||
        to < 0 ||
        from >= rows.length ||
        to >= rows.length) {
      return this;
    }
    final next = [...rows];
    next.insert(to, next.removeAt(from));
    return copyWith(rows: next);
  }

  /// 行を消す。全部なくなったら空の行を 1 つ置く。
  ListDraft removeRow(int index) {
    if (index < 0 || index >= rows.length) {
      return this;
    }
    final next = [...rows]..removeAt(index);
    return copyWith(rows: next.isEmpty ? [emptyRow()] : next);
  }

  /// 取り込んだ [words] を入れた下書き。[replacing] なら今の行を捨て、そうでなければ中身のある行の後ろに足す。
  /// 合わせて [maxWords] を超えるなら `TypleError('importTooManyRows')`。
  ListDraft importWords(List<Word> words, {required bool replacing}) {
    final kept = replacing
        ? const <DraftRow>[]
        : rows.where((r) => filled(r.word)).toList();
    if (kept.length + words.length > maxWords) {
      throw const TypleError('importTooManyRows');
    }
    return copyWith(
      rows: [
        ...kept,
        for (final word in words)
          (
            key: Object(),
            word: Word(
              display: word.display,
              input: word.input == word.display ? '' : word.input,
              annotation: word.annotation,
              inputType: word.inputType,
            ),
          ),
      ],
    );
  }

  /// 名前・パック・レベル・単語・手書きの印が同じか（行のキーは見ない）。保存や読み込みのあとと比べて、
  /// 変更の有無を決める。
  bool sameContent(ListDraft other) =>
      name == other.name &&
      packId == other.packId &&
      level == other.level &&
      writing == other.writing &&
      rows.length == other.rows.length &&
      [for (final r in rows) r.word].indexed
          .every((e) => e.$2 == other.rows[e.$1].word);

  /// 保存するリスト。入力する文字が空欄なら表示と同じにする。[original] があれば、記録・パックなどはそのまま残す。
  /// レベルは空白だけならなし（前後の空白は `saveListInPack` が落とす）。パックは [packId] として別に渡す。
  WordList toList({
    required String id,
    required String createdAt,
    WordList? original,
  }) {
    final words = [
      for (final row in rows)
        Word(
          display: row.word.display,
          input: row.word.input.isEmpty ? row.word.display : row.word.input,
          annotation: row.word.annotation,
          inputType: row.word.inputType,
        ),
    ];
    if (original != null) {
      return original.copyWith(
        name: name,
        words: words,
        writing: writing,
        levels: _levels,
      );
    }
    return WordList(
      id: id,
      name: name,
      words: words,
      createdAt: createdAt,
      category: category,
      tags: tags,
      levels: _levels,
      writing: writing,
    );
  }

  List<String>? get _levels => jsTrim(level).isEmpty ? null : [level];
}

const Object _unset = Object();
