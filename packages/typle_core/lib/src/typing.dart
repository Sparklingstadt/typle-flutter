import 'dart:math';

import 'package:collection/collection.dart';

import 'latin_bases.dart';
import 'models.dart';
import 'romaji.dart';
import 'support.dart';

const Object _unset = Object();

/// リストを 1 回打つ間の状態（src/lib/typing.ts）。時刻は 1970 年からのミリ秒。
class TypingSession {
  final int index;
  final String input;
  final double? startedAt;
  final double? finishedAt;
  final int attempts;
  final int mistakes;

  /// 練習を途中で止めた時刻。再開するまで時計は進まない。
  final double? pausedAt;

  /// 最後の判定が合わなかった（手書き）、または最後のキーがかなにならなかった（ローマ字）。
  /// 単語を判定し直す・正しいキーを打つ・次の単語に進むと消える。
  final bool missed;

  /// 今のかなに受け付けたキーのうち、まだ 1 つのかなにならないもの。かなになったものだけが input に入る。
  final String pendingKana;

  /// 今の単語に受け付けたローマ字のキーすべて（案内用）。次の単語に進むと消える。
  final String romajiTyped;

  const TypingSession({
    this.index = 0,
    this.input = '',
    this.startedAt,
    this.finishedAt,
    this.attempts = 0,
    this.mistakes = 0,
    this.pausedAt,
    this.missed = false,
    this.pendingKana = '',
    this.romajiTyped = '',
  });

  /// 渡した項目だけ変える。null を渡すと null にする（startedAt・finishedAt・pausedAt）。
  TypingSession copyWith({
    int? index,
    String? input,
    Object? startedAt = _unset,
    Object? finishedAt = _unset,
    int? attempts,
    int? mistakes,
    Object? pausedAt = _unset,
    bool? missed,
    String? pendingKana,
    String? romajiTyped,
  }) => TypingSession(
    index: index ?? this.index,
    input: input ?? this.input,
    startedAt: identical(startedAt, _unset)
        ? this.startedAt
        : (startedAt as num?)?.toDouble(),
    finishedAt: identical(finishedAt, _unset)
        ? this.finishedAt
        : (finishedAt as num?)?.toDouble(),
    attempts: attempts ?? this.attempts,
    mistakes: mistakes ?? this.mistakes,
    pausedAt: identical(pausedAt, _unset)
        ? this.pausedAt
        : (pausedAt as num?)?.toDouble(),
    missed: missed ?? this.missed,
    pendingKana: pendingKana ?? this.pendingKana,
    romajiTyped: romajiTyped ?? this.romajiTyped,
  );

  @override
  bool operator ==(Object other) =>
      other is TypingSession &&
      other.index == index &&
      other.input == input &&
      other.startedAt == startedAt &&
      other.finishedAt == finishedAt &&
      other.attempts == attempts &&
      other.mistakes == mistakes &&
      other.pausedAt == pausedAt &&
      other.missed == missed &&
      other.pendingKana == pendingKana &&
      other.romajiTyped == romajiTyped;

  @override
  int get hashCode => Object.hash(
    index,
    input,
    startedAt,
    finishedAt,
    attempts,
    mistakes,
    pausedAt,
    missed,
    pendingKana,
    romajiTyped,
  );

  @override
  String toString() =>
      'TypingSession(index: $index, input: $input, attempts: $attempts, mistakes: $mistakes)';
}

/// 動いている練習の時計を止める。最初の文字の前、最後の文字の後は止めるものがない。
TypingSession pauseSession(TypingSession session, double now) {
  if (session.startedAt == null ||
      session.finishedAt != null ||
      session.pausedAt != null) {
    return session;
  }
  return session.copyWith(pausedAt: now);
}

/// 止めていた間だけ startedAt を進める。経過時間・速さ・記録する時間から止めた間が抜ける。
TypingSession resumeSession(TypingSession session, double now) {
  final pausedAt = session.pausedAt;
  final startedAt = session.startedAt;
  if (pausedAt == null || startedAt == null) return session;
  return session.copyWith(
    startedAt: startedAt + max(0.0, now - pausedAt),
    pausedAt: null,
  );
}

/// ここまでの練習のミリ秒。終わっていれば終わりまで、止めていれば止めた時刻まで。
double elapsedTime(TypingSession session, double now) {
  final startedAt = session.startedAt;
  if (startedAt == null) return 0;
  return max(0.0, (session.finishedAt ?? session.pausedAt ?? now) - startedAt);
}

class TypingOptions {
  /// かんたん入力: アクセント付き・キリル文字をラテン文字で、ß を ss で、¿ を ? で打てる。
  final bool ignoreAccents;

  /// 大文字と小文字を同じ文字として扱う（a と A、É と é）。
  final bool ignoreCase;

  const TypingOptions({this.ignoreAccents = false, this.ignoreCase = false});

  @override
  bool operator ==(Object other) =>
      other is TypingOptions &&
      other.ignoreAccents == ignoreAccents &&
      other.ignoreCase == ignoreCase;

  @override
  int get hashCode => Object.hash(ignoreAccents, ignoreCase);
}

/// ラテン文字のブロック（`\p{Script=Latin}` 相当。Swift の latinRanges と同じ）。
const List<(int, int)> _latinRanges = [
  (0x41, 0x5A),
  (0x61, 0x7A),
  (0xAA, 0xAA),
  (0xBA, 0xBA),
  (0xC0, 0xD6),
  (0xD8, 0xF6),
  (0xF8, 0x24F),
  (0x250, 0x2AF),
  (0x1D00, 0x1D7F),
  (0x1E00, 0x1EFF),
  (0x2C60, 0x2C7F),
  (0xA720, 0xA7FF),
  (0xAB30, 0xAB6F),
  (0xFF21, 0xFF3A),
  (0xFF41, 0xFF5A),
];

bool _inRanges(List<(int, int)> ranges, int v) {
  for (final (a, b) in ranges) {
    if (v >= a && v <= b) return true;
  }
  return false;
}

/// 記号やアクセントを外したラテン文字。ラテン文字以外は null。ラテン文字だけを畳む。
/// か のようなかなも基底と濁点に分かれるが、が を か とは数えない。
///
/// Dart の標準ライブラリには正規化がないので、Swift の `decomposedStringWithCanonicalMapping`
/// の代わりに、Node の NFD から作った表（latin_bases.dart）を使う。
String? latinBase(String char) {
  final base = <int>[];
  for (final v in char.runes) {
    if (_inRanges(combiningMarkRanges, v)) continue;
    base.add(latinBaseTable[v] ?? v);
  }
  if (base.length != 1 || !_inRanges(_latinRanges, base.first)) return null;
  return String.fromCharCode(base.first);
}

const Map<String, String> cyrillicLatin = {
  'а': 'a',
  'б': 'b',
  'в': 'v',
  'г': 'g',
  'д': 'd',
  'е': 'e',
  'ё': 'yo',
  'ж': 'zh',
  'з': 'z',
  'и': 'i',
  'й': 'y',
  'к': 'k',
  'л': 'l',
  'м': 'm',
  'н': 'n',
  'о': 'o',
  'п': 'p',
  'р': 'r',
  'с': 's',
  'т': 't',
  'у': 'u',
  'ф': 'f',
  'х': 'kh',
  'ц': 'ts',
  'ч': 'ch',
  'ш': 'sh',
  'щ': 'shch',
  'ъ': '"',
  'ы': 'y',
  'ь': "'",
  'э': 'e',
  'ю': 'yu',
  'я': 'ya',
};

List<String> cyrillicAlternatives(String target) {
  final lower = target.toLowerCase();
  final latin = cyrillicLatin[lower];
  if (latin == null) return const [];
  // 大文字はタイトルケース（Sh）と全部大文字（SH）を受け付ける。
  if (target == lower) return [latin];
  final first = codePoints(latin).first;
  return [
    first.toUpperCase() + latin.substring(first.length),
    latin.toUpperCase(),
  ];
}

/// 打った 1 文字が、打つ文字に合うか。コードポイントで比べる。
bool matchesCharacter(
  String typed,
  String target, {
  TypingOptions options = const TypingOptions(),
}) {
  if (options.ignoreCase) {
    typed = typed.toLowerCase();
    target = target.toLowerCase();
  }
  if (typed == target) return true;
  if (!options.ignoreAccents) return false;
  if (target == '¿' && typed == '?') return true;
  if (cyrillicAlternatives(target).contains(typed)) return true;
  final base = latinBase(target);
  return base != null && base == typed;
}

const _codePointsEq = ListEquality<String>();

/// 入力欄の新しい値を反映する。前の値から増えた文字だけが試行で、増えた文字がその位置の文字と違えば間違い。
TypingSession typeInput(
  TypingSession session,
  List<Word> words,
  String value,
  double now,
) {
  if (session.finishedAt != null || session.index >= words.length) {
    return session;
  }
  if (isRomajiTarget(words[session.index].input)) {
    return _typeRomaji(session, words, value, now);
  }
  final target = codePoints(words[session.index].input);
  final previous = codePoints(session.input);
  final next = codePoints(value);
  var common = 0;
  while (common < previous.length &&
      common < next.length &&
      previous[common] == next[common]) {
    common++;
  }
  final inserted = next.sublist(common);
  var mistakes = session.mistakes;
  for (final (offset, char) in inserted.indexed) {
    final index = common + offset;
    if (index >= target.length || char != target[index]) mistakes++;
  }
  var updated = session.copyWith(
    input: value,
    startedAt: session.startedAt ?? (value.isEmpty ? null : now),
    attempts: session.attempts + inserted.length,
    mistakes: mistakes,
  );
  // JavaScript と同じくコードポイントで比べるので、合成形と分解形は別の文字。
  if (!_codePointsEq.equals(next, target)) return updated;
  if (session.index == words.length - 1) {
    return updated.copyWith(finishedAt: now);
  }
  return updated.copyWith(
    index: updated.index + 1,
    input: '',
    pendingKana: '',
    romajiTyped: '',
  );
}

/// かなの単語の typeInput（typle-r v2.64.0）。かなはローマ字で打つか、入力方式で確定したかなとして打つ。
/// Web 版と同じく、1 つのかなになったものだけが `input` に入り、まだなっていないキーは `pendingKana` に
/// 待つ。何も打てないキーは入力に入らない間違いで、それまでのキーは残る。単語の最後のかなの後のキーは
/// 次の単語へ進む。
TypingSession _typeRomaji(
  TypingSession session,
  List<Word> words,
  String value,
  double now,
) {
  final previous = codePoints(session.input);
  final next = codePoints(value);
  var common = 0;
  while (common < previous.length &&
      common < next.length &&
      previous[common] == next[common]) {
    common++;
  }
  var updated = session;
  if (common < previous.length) {
    // 削除: 残ったところまでかなが戻り、途中のかなのキーは捨てる。
    updated = updated.copyWith(
      input: previous.sublist(0, common).join(),
      pendingKana: '',
      missed: false,
    );
  }
  final inserted = next.sublist(common);
  if (inserted.isEmpty) return updated;
  updated = updated.copyWith(startedAt: updated.startedAt ?? now);
  final target = words[updated.index].input;
  final chars = codePoints(target);
  for (final (offset, char) in inserted.indexed) {
    final inputPoints = codePoints(updated.input);
    final position = inputPoints.length;
    // 入力に間違いがある（入力方式での以前の入力）ときは、打ったままのキーとして比べる。
    final startsWith =
        inputPoints.length <= chars.length &&
        _codePointsEq.equals(chars.sublist(0, inputPoints.length), inputPoints);
    if (!startsWith || position >= chars.length) {
      updated = updated.copyWith(
        input: updated.input + char,
        attempts: updated.attempts + 1,
        mistakes: updated.mistakes + 1,
      );
      continue;
    }
    updated = updated.copyWith(attempts: updated.attempts + 1);
    if (char == chars[position]) {
      updated = updated.copyWith(
        input: updated.input + char,
        pendingKana: '',
        missed: false,
      );
    } else {
      final step = feedKana(
        chars,
        position,
        pending: updated.pendingKana,
        key: char,
      );
      if (step != null) {
        updated = updated.copyWith(
          input: updated.input + step.committed,
          pendingKana: step.pending,
        );
        if (step.ok) {
          updated = updated.copyWith(
            romajiTyped: updated.romajiTyped + char.toLowerCase(),
            missed: false,
          );
        } else {
          updated = updated.copyWith(
            mistakes: updated.mistakes + 1,
            missed: true,
          );
        }
      } else {
        // そのまま打つ文字（ラテン文字・漢字）が合わなかった。
        updated = updated.copyWith(
          mistakes: updated.mistakes + 1,
          missed: true,
        );
      }
    }
    if (updated.input != target) continue;
    if (updated.index == words.length - 1) {
      return updated.copyWith(finishedAt: now);
    }
    updated = updated.copyWith(
      index: updated.index + 1,
      input: '',
      pendingKana: '',
      romajiTyped: '',
      missed: false,
    );
    final rest = inserted.sublist(offset + 1).join();
    return rest.isEmpty ? updated : typeInput(updated, words, rest, now);
  }
  return updated;
}

class SessionResult {
  final double time;
  final int mistakes;
  final double accuracy;
  const SessionResult({
    required this.time,
    required this.mistakes,
    required this.accuracy,
  });

  @override
  bool operator ==(Object other) =>
      other is SessionResult &&
      other.time == time &&
      other.mistakes == mistakes &&
      other.accuracy == accuracy;

  @override
  int get hashCode => Object.hash(time, mistakes, accuracy);

  @override
  String toString() =>
      'SessionResult(time: $time, mistakes: $mistakes, accuracy: $accuracy)';
}

SessionResult sessionResult(TypingSession session) {
  final accuracy = session.attempts > 0
      ? ((session.attempts - session.mistakes) / session.attempts * 10000)
                .roundToDouble() /
            100
      : 100.0;
  return SessionResult(
    time: max(
      0.0,
      ((session.finishedAt ?? 0) - (session.startedAt ?? 0)) / 1000,
    ),
    mistakes: session.mistakes,
    accuracy: accuracy,
  );
}

enum CharacterState { done, current, error, currentError, pending }

class InputComparison {
  final List<String> characters;
  final List<CharacterState> states;
  final List<String> extra;

  /// 最初に間違った位置。ここまでに打った分がすべて合っていれば null。
  final int? errorIndex;

  const InputComparison({
    required this.characters,
    required this.states,
    required this.extra,
    required this.errorIndex,
  });

  @override
  bool operator ==(Object other) =>
      other is InputComparison &&
      _codePointsEq.equals(other.characters, characters) &&
      const ListEquality<CharacterState>().equals(other.states, states) &&
      _codePointsEq.equals(other.extra, extra) &&
      other.errorIndex == errorIndex;

  @override
  int get hashCode => Object.hash(
    _codePointsEq.hash(characters),
    const ListEquality<CharacterState>().hash(states),
    _codePointsEq.hash(extra),
    errorIndex,
  );
}

/// 確定した入力だけを、打つ文字と比べる。最初の不一致から先はすべて間違いで、後ろでたまたま合う文字は
/// 正しいとは見せない。
InputComparison compareInput({required String target, required String typed}) {
  final characters = codePoints(target);
  final actual = codePoints(typed);
  int? errorIndex;
  for (var i = 0; i < actual.length; i++) {
    if (i < characters.length && actual[i] != characters[i]) {
      errorIndex = i;
      break;
    }
  }
  if (errorIndex == null && actual.length > characters.length) {
    errorIndex = characters.length;
  }
  final states = [
    for (var index = 0; index < characters.length; index++)
      if (index < actual.length)
        (errorIndex == null || index < errorIndex
            ? CharacterState.done
            : CharacterState.error)
      else if (index == actual.length)
        (errorIndex == null
            ? CharacterState.current
            : CharacterState.currentError)
      else
        CharacterState.pending,
  ];
  return InputComparison(
    characters: characters,
    states: states,
    extra: actual.length > characters.length
        ? actual.sublist(characters.length)
        : const [],
    errorIndex: errorIndex,
  );
}

/// 1 分あたりの正しく打った文字数。1 秒たつまでは null。
int? typingSpeed(TypingSession session, double now) {
  final startedAt = session.startedAt;
  if (startedAt == null) return null;
  final elapsed = (session.finishedAt ?? now) - startedAt;
  return elapsed < 1000
      ? null
      : ((session.attempts - session.mistakes) / (elapsed / 60000)).round();
}
