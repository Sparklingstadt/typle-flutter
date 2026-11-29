import 'package:collection/collection.dart';

import 'interests.dart' show defaultInterests;
import 'packs.dart' show Library, WordPack, normalizeLibrary, viewLists;
import 'records.dart' show isWeakReview;
import 'support.dart' show integralOrNull;
import 'writing.dart' show WritingMark;

const _listEq = ListEquality<Object?>();
const Object _unset = Object();

/// 文言そのものでなく `errors` の項目名を持つ例外。アプリが読み手の言語で見せる。
/// [values] は文言の `{name}` に入れる。
class TypleError implements Exception {
  final String key;
  final Map<String, String> values;

  const TypleError(this.key, [this.values = const {}]);

  @override
  bool operator ==(Object other) =>
      other is TypleError &&
      other.key == key &&
      const MapEquality<String, String>().equals(other.values, values);

  @override
  int get hashCode =>
      Object.hash(key, const MapEquality<String, String>().hash(values));

  @override
  String toString() => 'TypleError($key, $values)';
}

// --- JSON の読み方（Swift の Decoder と同じ厳しさ） ---

FormatException _bad(String what) => FormatException(what);

Map<String, Object?> _object(Object? json, String what) {
  if (json is Map<String, Object?>) return json;
  if (json is Map) return json.cast<String, Object?>();
  throw _bad('$what must be an object');
}

T _required<T>(Map<String, Object?> json, String key) {
  final v = json[key];
  if (v is T) return v;
  throw _bad('$key is missing or has the wrong type');
}

/// キーがない・null なら null（decodeIfPresent）。型が違えば例外。
T? _optional<T>(Map<String, Object?> json, String key) {
  final Object? v = json[key];
  if (v == null) return null;
  if (v is T) return v as T;
  throw _bad('$key has the wrong type');
}

/// 整数の値は整数で書く（Swift の JSONEncoder と JSON.stringify は `5` と書き、Dart の double は `5.0` と書く）。
/// 大きさの上限の計測が Web 版・Swift と同じバイト数になる。
num _jsonNumber(double value) =>
    value.isFinite &&
        value == value.truncateToDouble() &&
        value.abs() < 9007199254740992
    ? value.toInt()
    : value;

double _requiredDouble(Map<String, Object?> json, String key) {
  final v = json[key];
  if (v is num) return v.toDouble();
  throw _bad('$key is missing or has the wrong type');
}

double? _optionalDouble(Map<String, Object?> json, String key) {
  final v = json[key];
  if (v == null) return null;
  if (v is num) return v.toDouble();
  throw _bad('$key has the wrong type');
}

int? _optionalInt(Map<String, Object?> json, String key) {
  final v = json[key];
  if (v == null) return null;
  if (v is num) {
    final i = integralOrNull(v);
    if (i != null) return i;
  }
  throw _bad('$key has the wrong type');
}

List<String>? _optionalStrings(Map<String, Object?> json, String key) {
  final v = json[key];
  if (v == null) return null;
  if (v is List && v.every((e) => e is String)) return List<String>.from(v);
  throw _bad('$key has the wrong type');
}

List<Map<String, Object?>> _requiredObjects(
  Map<String, Object?> json,
  String key,
) {
  final v = json[key];
  if (v is List) return [for (final e in v) _object(e, key)];
  throw _bad('$key is missing or has the wrong type');
}

class Word {
  final String display;
  final String input;
  final String annotation;

  /// command・code・word（v0.108.0）。保存されたまま持ち、ないときは書き出さない。
  final String? inputType;

  const Word({
    required this.display,
    required this.input,
    this.annotation = '',
    this.inputType,
  });

  factory Word.fromJson(Map<String, Object?> json) => Word(
    display: _required<String>(json, 'display'),
    input: _required<String>(json, 'input'),
    annotation: _required<String>(json, 'annotation'),
    inputType: _optional<String>(json, 'input_type'),
  );

  Map<String, Object?> toJson() => {
    'display': display,
    'input': input,
    'annotation': annotation,
    if (inputType != null) 'input_type': inputType,
  };

  Word copyWith({
    String? display,
    String? input,
    String? annotation,
    Object? inputType = _unset,
  }) => Word(
    display: display ?? this.display,
    input: input ?? this.input,
    annotation: annotation ?? this.annotation,
    inputType: identical(inputType, _unset)
        ? this.inputType
        : inputType as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is Word &&
      other.display == display &&
      other.input == input &&
      other.annotation == annotation &&
      other.inputType == inputType;

  @override
  int get hashCode => Object.hash(display, input, annotation, inputType);
}

class PracticeDevice {
  final String id;
  final String name;
  final String layout;

  const PracticeDevice({
    required this.id,
    required this.name,
    this.layout = '',
  });

  factory PracticeDevice.fromJson(Map<String, Object?> json) => PracticeDevice(
    id: _required<String>(json, 'id'),
    name: _required<String>(json, 'name'),
    layout: _required<String>(json, 'layout'),
  );

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'layout': layout};

  PracticeDevice copyWith({String? id, String? name, String? layout}) =>
      PracticeDevice(
        id: id ?? this.id,
        name: name ?? this.name,
        layout: layout ?? this.layout,
      );

  @override
  bool operator ==(Object other) =>
      other is PracticeDevice &&
      other.id == id &&
      other.name == name &&
      other.layout == layout;

  @override
  int get hashCode => Object.hash(id, name, layout);
}

/// 保存された練習の記録。古い版の記録は `time` と `date` 以外がないことがある。
class StoredRecord {
  final String? id;
  final double time;
  final String date;
  final int? mistakes;
  final double? accuracy;
  final PracticeDevice? device;
  final int? wordCount;

  /// 練習のしかた（typle-r の "recall" など）。保存で消さないよう保存されたまま持つ。
  /// 普通の記録は null で、書き出さない。
  final String? mode;

  /// その回で間違えた単語。間違いの多い順（typle-r v2.42.0）。保存されたまま持ち、ないときは書き出さない。
  final List<MissedWord>? missed;

  const StoredRecord({
    this.id,
    required this.time,
    required this.date,
    this.mistakes,
    this.accuracy,
    this.device,
    this.wordCount,
    this.mode,
    this.missed,
  });

  /// `"mode": null` は Web 版と同じく拒む。キーがないか、モードを持つかのどちらか。
  factory StoredRecord.fromJson(Map<String, Object?> json) {
    final device = json['device'];
    if (json.containsKey('mode') && json['mode'] is! String) {
      throw _bad('mode must be a string when present');
    }
    return StoredRecord(
      id: _optional<String>(json, 'id'),
      time: _requiredDouble(json, 'time'),
      date: _required<String>(json, 'date'),
      mistakes: _optionalInt(json, 'mistakes'),
      accuracy: _optionalDouble(json, 'accuracy'),
      device: device == null
          ? null
          : PracticeDevice.fromJson(_object(device, 'device')),
      wordCount: _optionalInt(json, 'wordCount'),
      mode: json['mode'] as String?,
      // null は Web 版と同じく「なし」。
      missed: _optionalMissed(json, 'missed'),
    );
  }

  Map<String, Object?> toJson() => {
    if (id != null) 'id': id,
    'time': _jsonNumber(time),
    'date': date,
    if (mistakes != null) 'mistakes': mistakes,
    if (accuracy != null) 'accuracy': _jsonNumber(accuracy!),
    if (device != null) 'device': device!.toJson(),
    if (wordCount != null) 'wordCount': wordCount,
    if (mode != null) 'mode': mode,
    if (missed != null) 'missed': [for (final m in missed!) m.toJson()],
  };

  StoredRecord copyWith({
    Object? id = _unset,
    double? time,
    String? date,
    Object? mistakes = _unset,
    Object? accuracy = _unset,
    Object? device = _unset,
    Object? wordCount = _unset,
    Object? mode = _unset,
    Object? missed = _unset,
  }) => StoredRecord(
    id: identical(id, _unset) ? this.id : id as String?,
    time: time ?? this.time,
    date: date ?? this.date,
    mistakes: identical(mistakes, _unset) ? this.mistakes : mistakes as int?,
    accuracy: identical(accuracy, _unset) ? this.accuracy : accuracy as double?,
    device: identical(device, _unset) ? this.device : device as PracticeDevice?,
    wordCount: identical(wordCount, _unset)
        ? this.wordCount
        : wordCount as int?,
    mode: identical(mode, _unset) ? this.mode : mode as String?,
    missed: identical(missed, _unset)
        ? this.missed
        : missed as List<MissedWord>?,
  );

  @override
  bool operator ==(Object other) =>
      other is StoredRecord &&
      other.id == id &&
      other.time == time &&
      other.date == date &&
      other.mistakes == mistakes &&
      other.accuracy == accuracy &&
      other.device == device &&
      other.wordCount == wordCount &&
      other.mode == mode &&
      _listEq.equals(other.missed, missed);

  @override
  int get hashCode => Object.hash(
    id,
    time,
    date,
    mistakes,
    accuracy,
    device,
    wordCount,
    mode,
    missed == null ? null : _listEq.hash(missed),
  );
}

List<MissedWord>? _optionalMissed(Map<String, Object?> json, String key) {
  final v = json[key];
  if (v == null) return null;
  if (v is List) {
    return [for (final e in v) MissedWord.fromJson(_object(e, key))];
  }
  throw _bad('$key has the wrong type');
}

/// 間違えた単語。入力する文字（`input`）で持つ：リストはあとで編集・並べ替えされるので、場所でなく文字で合わせる。
/// `count` は間違いの数で 1 以上（答えを見た・飛ばした単語は、間違ったキーがなくても 1）。
class MissedWord {
  final String word;
  final int count;

  const MissedWord({required this.word, required this.count});

  /// `word` と `count` だけ（Web 版の isMissedWords と同じ）。ほかのキーは拒む。
  factory MissedWord.fromJson(Map<String, Object?> json) {
    if (json.keys.any((k) => k != 'word' && k != 'count')) {
      throw _bad('unknown key in a missed word');
    }
    final count = json['count'];
    final n = count is num ? integralOrNull(count) : null;
    if (n == null) throw _bad('count is missing or has the wrong type');
    return MissedWord(word: _required<String>(json, 'word'), count: n);
  }

  Map<String, Object?> toJson() => {'word': word, 'count': count};

  @override
  bool operator ==(Object other) =>
      other is MissedWord && other.word == word && other.count == count;

  @override
  int get hashCode => Object.hash(word, count);

  @override
  String toString() => 'MissedWord($word, $count)';
}

/// リストの苦手な単語だけの最後の練習：いつ終わったかと、そこで間違えた単語（なければ null）。記録でなくリストに持つので、
/// 最高・ランキング・統計には入らない。
class WeakReview {
  final String date;
  final List<MissedWord>? missed;

  const WeakReview({required this.date, this.missed});

  /// `date` と `missed` だけ。`missed` のキーがあって null なら拒む（Swift と同じ）。
  factory WeakReview.fromJson(Map<String, Object?> json) {
    if (json.keys.any((k) => k != 'date' && k != 'missed')) {
      throw _bad('unknown key in a weak review');
    }
    final date = _required<String>(json, 'date');
    if (!json.containsKey('missed')) return WeakReview(date: date);
    final v = json['missed'];
    if (v is! List) throw _bad('missed has the wrong type');
    return WeakReview(
      date: date,
      missed: [for (final e in v) MissedWord.fromJson(_object(e, 'missed'))],
    );
  }

  Map<String, Object?> toJson() => {
    'date': date,
    if (missed != null) 'missed': [for (final m in missed!) m.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      other is WeakReview &&
      other.date == date &&
      _listEq.equals(other.missed, missed);

  @override
  int get hashCode =>
      Object.hash(date, missed == null ? null : _listEq.hash(missed));

  @override
  String toString() => 'WeakReview($date, $missed)';
}

class ListOrigin {
  final String listId;

  const ListOrigin({required this.listId});

  factory ListOrigin.fromJson(Map<String, Object?> json) =>
      ListOrigin(listId: _required<String>(json, 'listId'));

  Map<String, Object?> toJson() => {'listId': listId};

  @override
  bool operator ==(Object other) =>
      other is ListOrigin && other.listId == listId;

  @override
  int get hashCode => listId.hashCode;
}

class WordList {
  final String id;
  final String name;

  /// 大きな分け方（プログラミング など）と中身（Kotlin など）（v0.78.0）。ないときは書き出さない。
  final String? category;
  final List<String>? tags;

  /// 同じ group のリストは Web 版では一つの選択肢で、そのあとレベルを選ぶ（v0.79.0）。
  final String? group;
  final List<String>? levels;
  final List<Word> words;
  final List<StoredRecord> records;
  final String createdAt;

  /// アカウントのリストの単語パック（v0.91.0）。
  final String? packId;

  /// 公式パックをフォローしているリストの、そろえる先の公式リスト。
  final ListOrigin? origin;

  /// 作者が手書きの練習を許すとき。ないときは書き出さない。
  final WritingMark? writing;

  /// 苦手な単語だけの最後の練習。まだないときは書き出さない。
  final WeakReview? weakReview;

  const WordList({
    required this.id,
    required this.name,
    required this.words,
    this.records = const [],
    required this.createdAt,
    this.category,
    this.tags,
    this.group,
    this.levels,
    this.packId,
    this.origin,
    this.writing,
    this.weakReview,
  });

  /// `writing` のキーは正しい印を持つこと（null は Web 版の isWritingMark と同じく拒む）。
  factory WordList.fromJson(Map<String, Object?> json) {
    final origin = json['origin'];
    return WordList(
      id: _required<String>(json, 'id'),
      name: _required<String>(json, 'name'),
      category: _optional<String>(json, 'category'),
      tags: _optionalStrings(json, 'tags'),
      group: _optional<String>(json, 'group'),
      levels: _optionalStrings(json, 'levels'),
      words: [
        for (final w in _requiredObjects(json, 'words')) Word.fromJson(w),
      ],
      records: [
        for (final r in _requiredObjects(json, 'records'))
          StoredRecord.fromJson(r),
      ],
      createdAt: _required<String>(json, 'createdAt'),
      packId: _optional<String>(json, 'packId'),
      origin: origin == null
          ? null
          : ListOrigin.fromJson(_object(origin, 'origin')),
      writing: json.containsKey('writing')
          ? WritingMark.fromJson(_object(json['writing'], 'writing'))
          : null,
      weakReview: _weakReview(json['weakReview']),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    if (category != null) 'category': category,
    if (tags != null) 'tags': tags,
    if (group != null) 'group': group,
    if (levels != null) 'levels': levels,
    'words': [for (final w in words) w.toJson()],
    'records': [for (final r in records) r.toJson()],
    'createdAt': createdAt,
    if (packId != null) 'packId': packId,
    if (origin != null) 'origin': origin!.toJson(),
    if (writing != null) 'writing': writing!.toJson(),
    if (weakReview != null) 'weakReview': weakReview!.toJson(),
  };

  /// フォローしている公式パックのリスト。変えられるのはカタログだけ（Web 版は編集を拒む）。
  bool get isFollowed => origin != null;

  WordList copyWith({
    String? id,
    String? name,
    Object? category = _unset,
    Object? tags = _unset,
    Object? group = _unset,
    Object? levels = _unset,
    List<Word>? words,
    List<StoredRecord>? records,
    String? createdAt,
    Object? packId = _unset,
    Object? origin = _unset,
    Object? writing = _unset,
    Object? weakReview = _unset,
  }) => WordList(
    id: id ?? this.id,
    name: name ?? this.name,
    category: identical(category, _unset) ? this.category : category as String?,
    tags: identical(tags, _unset) ? this.tags : tags as List<String>?,
    group: identical(group, _unset) ? this.group : group as String?,
    levels: identical(levels, _unset) ? this.levels : levels as List<String>?,
    words: words ?? this.words,
    records: records ?? this.records,
    createdAt: createdAt ?? this.createdAt,
    packId: identical(packId, _unset) ? this.packId : packId as String?,
    origin: identical(origin, _unset) ? this.origin : origin as ListOrigin?,
    writing: identical(writing, _unset)
        ? this.writing
        : writing as WritingMark?,
    weakReview: identical(weakReview, _unset)
        ? this.weakReview
        : weakReview as WeakReview?,
  );

  @override
  bool operator ==(Object other) =>
      other is WordList &&
      other.id == id &&
      other.name == name &&
      other.category == category &&
      _listEq.equals(other.tags, tags) &&
      other.group == group &&
      _listEq.equals(other.levels, levels) &&
      _listEq.equals(other.words, words) &&
      _listEq.equals(other.records, records) &&
      other.createdAt == createdAt &&
      other.packId == packId &&
      other.origin == origin &&
      other.writing == writing &&
      other.weakReview == weakReview;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    category,
    tags == null ? null : _listEq.hash(tags),
    group,
    levels == null ? null : _listEq.hash(levels),
    _listEq.hash(words),
    _listEq.hash(records),
    createdAt,
    packId,
    origin,
    writing,
    weakReview,
  );
}

/// 形の違う weakReview は捨てる（Web 版と同じ）：失うのは苦手な単語がもとに戻ることだけ。
WeakReview? _weakReview(Object? value) {
  if (value == null) return null;
  try {
    final review = WeakReview.fromJson(_object(value, 'weakReview'));
    return isWeakReview(review) ? review : null;
  } on FormatException {
    return null;
  }
}

/// workspace が持つもの：ライブラリ（保存の形のパックとリスト）、端末、関心。
class WorkspaceDocument {
  final Library library;
  final List<PracticeDevice> devices;

  /// 選んだ関心（interests.dart）。保存するまでは全部。
  final List<String> interests;

  WorkspaceDocument({
    required this.library,
    this.devices = const [],
    List<String>? interests,
  }) : interests = interests ?? defaultInterests;

  /// テストとデモ用：パックのないリストから作る。どのリストも自分の名前のパックを持ち、リストのラベルはパックへ
  /// 移る（normalizeLibrary）。
  factory WorkspaceDocument.fromLists(
    List<WordList> lists, {
    List<PracticeDevice> devices = const [],
    List<String>? interests,
  }) => WorkspaceDocument(
    library: normalizeLibrary(lists: lists),
    devices: devices,
    interests: interests,
  );

  List<WordPack> get packs => library.packs;

  /// 画面が見るリスト（viewLists）：パックのラベルつき。保存の形は `library.lists`。
  late final List<WordList> lists = viewLists(library);

  WorkspaceDocument copyWith({
    Library? library,
    List<PracticeDevice>? devices,
    List<String>? interests,
  }) => WorkspaceDocument(
    library: library ?? this.library,
    devices: devices ?? this.devices,
    interests: interests ?? this.interests,
  );

  @override
  bool operator ==(Object other) =>
      other is WorkspaceDocument &&
      other.library == library &&
      _listEq.equals(other.devices, devices) &&
      _listEq.equals(other.interests, interests);

  @override
  int get hashCode =>
      Object.hash(library, _listEq.hash(devices), _listEq.hash(interests));
}
