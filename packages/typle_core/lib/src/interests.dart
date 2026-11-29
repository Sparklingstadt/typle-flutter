import 'models.dart';
import 'welcome.dart' show interestOptions;

// 人が選ぶ関心（typle-r の src/lib/interests.ts）。ここにあるのは保存の読み書きが使う分だけ（計画5 のタスク6）。
// 関心の選び方と公式パックとの合わせ方（normalizeInterests・toggleInterest・matchesInterests）はタスク9 で足す。

const maxInterests = 50;
const maxInterestLength = 50;

/// 何も保存していない人の関心：選択肢の全部。どの公式パックも合う（DEFAULT_INTERESTS）。
final List<String> defaultInterests = List.unmodifiable([
  for (final option in interestOptions) ...[option.id, ...option.children],
]);

/// 保存された関心を読む。ない（null）なら既定。重ならない、空でない、短い文字列でなければ壊れたデータ。
List<String> decodeInterests(List<String>? value) {
  if (value == null) return defaultInterests;
  if (value.length > maxInterests ||
      value.any((i) => i.isEmpty || i.length > maxInterestLength) ||
      value.toSet().length != value.length) {
    throw const TypleError('savedDataCorrupted');
  }
  return value;
}
