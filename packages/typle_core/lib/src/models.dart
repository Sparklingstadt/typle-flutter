import 'package:collection/collection.dart';

export 'support.dart' show randomId;

const _listEq = ListEquality<Object?>();
const _deepEq = DeepCollectionEquality();
const Object _unset = Object();

/// 文言そのものでなく `errors` の項目名を持つ例外。アプリが読み手の言語で見せる。
/// [values] は文言の `{name}` に入れる。
class TypleError implements Exception {
  final String key;
  final Map<String, String> values;

  const TypleError(this.key, [this.values = const {}]);

  @override
  bool operator ==(Object other) =>
      other is TypleError && other.key == key && const MapEquality<String, String>().equals(other.values, values);

  @override
  int get hashCode => Object.hash(key, const MapEquality<String, String>().hash(values));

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
  if (v is int) return v;
  if (v is double && v == v.truncateToDouble() && v.isFinite) return v.toInt();
  throw _bad('$key has the wrong type');
}

List<String>? _optionalStrings(Map<String, Object?> json, String key) {
  final v = json[key];
  if (v == null) return null;
  if (v is List && v.every((e) => e is String)) return List<String>.from(v);
  throw _bad('$key has the wrong type');
}

List<Map<String, Object?>> _requiredObjects(Map<String, Object?> json, String key) {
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

  const Word({required this.display, required this.input, this.annotation = '', this.inputType});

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

  Word copyWith({String? display, String? input, String? annotation, Object? inputType = _unset}) => Word(
        display: display ?? this.display,
        input: input ?? this.input,
        annotation: annotation ?? this.annotation,
        inputType: identical(inputType, _unset) ? this.inputType : inputType as String?,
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

  const PracticeDevice({required this.id, required this.name, this.layout = ''});

  factory PracticeDevice.fromJson(Map<String, Object?> json) => PracticeDevice(
        id: _required<String>(json, 'id'),
        name: _required<String>(json, 'name'),
        layout: _required<String>(json, 'layout'),
      );

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'layout': layout};

  PracticeDevice copyWith({String? id, String? name, String? layout}) =>
      PracticeDevice(id: id ?? this.id, name: name ?? this.name, layout: layout ?? this.layout);

  @override
  bool operator ==(Object other) =>
      other is PracticeDevice && other.id == id && other.name == name && other.layout == layout;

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

  const StoredRecord({
    this.id,
    required this.time,
    required this.date,
    this.mistakes,
    this.accuracy,
    this.device,
    this.wordCount,
    this.mode,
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
      device: device == null ? null : PracticeDevice.fromJson(_object(device, 'device')),
      wordCount: _optionalInt(json, 'wordCount'),
      mode: json['mode'] as String?,
    );
  }

  Map<String, Object?> toJson() => {
        if (id != null) 'id': id,
        'time': time,
        'date': date,
        if (mistakes != null) 'mistakes': mistakes,
        if (accuracy != null) 'accuracy': accuracy,
        if (device != null) 'device': device!.toJson(),
        if (wordCount != null) 'wordCount': wordCount,
        if (mode != null) 'mode': mode,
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
  }) =>
      StoredRecord(
        id: identical(id, _unset) ? this.id : id as String?,
        time: time ?? this.time,
        date: date ?? this.date,
        mistakes: identical(mistakes, _unset) ? this.mistakes : mistakes as int?,
        accuracy: identical(accuracy, _unset) ? this.accuracy : accuracy as double?,
        device: identical(device, _unset) ? this.device : device as PracticeDevice?,
        wordCount: identical(wordCount, _unset) ? this.wordCount : wordCount as int?,
        mode: identical(mode, _unset) ? this.mode : mode as String?,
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
      other.mode == mode;

  @override
  int get hashCode => Object.hash(id, time, date, mistakes, accuracy, device, wordCount, mode);
}

/// 手書きの言語（WRITING_LANGUAGES）。[value] が保存の文字列。
/// 手書きの規則を移すタスクで Writing に合わせて置き直す。
enum WritingLanguage {
  en('en'),
  ja('ja'),
  zhHans('zh-Hans'),
  zhHant('zh-Hant'),
  ko('ko'),
  fr('fr'),
  de('de'),
  es('es'),
  ru('ru'),
  cs('cs');

  final String value;
  const WritingLanguage(this.value);

  static WritingLanguage? fromValue(String value) {
    for (final l in values) {
      if (l.value == value) return l;
    }
    return null;
  }
}

/// 手書きで練習できるリストの印。許すのは `language` だけ（isWritingMark）。
class WritingMark {
  final WritingLanguage language;

  const WritingMark({required this.language});

  factory WritingMark.fromJson(Map<String, Object?> json) {
    if (json.length != 1 || !json.containsKey('language')) {
      throw _bad('writing has only a language');
    }
    final language = WritingLanguage.fromValue(_required<String>(json, 'language'));
    if (language == null) throw _bad('unknown writing language');
    return WritingMark(language: language);
  }

  Map<String, Object?> toJson() => {'language': language.value};

  @override
  bool operator ==(Object other) => other is WritingMark && other.language == language;

  @override
  int get hashCode => language.hashCode;
}

class ListOrigin {
  final String listId;

  const ListOrigin({required this.listId});

  factory ListOrigin.fromJson(Map<String, Object?> json) => ListOrigin(listId: _required<String>(json, 'listId'));

  Map<String, Object?> toJson() => {'listId': listId};

  @override
  bool operator ==(Object other) => other is ListOrigin && other.listId == listId;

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
      words: [for (final w in _requiredObjects(json, 'words')) Word.fromJson(w)],
      records: [for (final r in _requiredObjects(json, 'records')) StoredRecord.fromJson(r)],
      createdAt: _required<String>(json, 'createdAt'),
      packId: _optional<String>(json, 'packId'),
      origin: origin == null ? null : ListOrigin.fromJson(_object(origin, 'origin')),
      writing: json.containsKey('writing') ? WritingMark.fromJson(_object(json['writing'], 'writing')) : null,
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
  }) =>
      WordList(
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
        writing: identical(writing, _unset) ? this.writing : writing as WritingMark?,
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
      other.writing == writing;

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
      );
}

/// 保存された単語パック。読むのは id・name・origin だけで、残りは保存されたまま持つ。
/// 単語パックの規則を移すタスク（Packs.swift）で、そちらの定義に合わせて置き直す。
class WordPack {
  final Map<String, Object?> fields;

  WordPack._(this.fields);

  factory WordPack.fromJson(Map<String, Object?> json) {
    final fields = Map<String, Object?>.of(json);
    if (fields['id'] is! String || (fields['id'] as String).isEmpty || fields['name'] is! String || fields['createdAt'] is! String) {
      throw _bad('A pack needs an id, a name and createdAt');
    }
    return WordPack._(fields);
  }

  String get id => fields['id'] as String;
  String get name => fields['name'] as String;

  /// フォローしている公式パックの id（isFollowed in src/lib/followedPacks.ts）。
  String? get followedCatalogId {
    final origin = fields['origin'];
    if (origin is Map && origin['followed'] == true) {
      final id = origin['catalogId'];
      return id is String ? id : null;
    }
    return null;
  }

  Map<String, Object?> toJson() => Map<String, Object?>.of(fields);

  @override
  bool operator ==(Object other) => other is WordPack && _deepEq.equals(other.fields, fields);

  @override
  int get hashCode => _deepEq.hash(fields);
}

class WorkspaceDocument {
  final List<WordList> lists;
  final List<PracticeDevice> devices;

  /// アカウントが保存した単語パック。ないとき（この端末、パック以前のアカウント）は null。
  final List<WordPack>? packs;

  const WorkspaceDocument({required this.lists, required this.devices, this.packs});

  WorkspaceDocument copyWith({List<WordList>? lists, List<PracticeDevice>? devices, Object? packs = _unset}) =>
      WorkspaceDocument(
        lists: lists ?? this.lists,
        devices: devices ?? this.devices,
        packs: identical(packs, _unset) ? this.packs : packs as List<WordPack>?,
      );

  @override
  bool operator ==(Object other) =>
      other is WorkspaceDocument &&
      _listEq.equals(other.lists, lists) &&
      _listEq.equals(other.devices, devices) &&
      _listEq.equals(other.packs, packs);

  @override
  int get hashCode => Object.hash(_listEq.hash(lists), _listEq.hash(devices), packs == null ? null : _listEq.hash(packs));
}
