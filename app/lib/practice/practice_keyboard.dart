import 'package:typle_core/typle_core.dart';

/// 練習欄で日本語入力などの入力方式を使えるようにするか。
///
/// false なら練習欄は候補を切る（`enableSuggestions: false`）。Android ではこれが「表示する
/// パスワード」の種類として IME に伝わり、Gboard は英字を変換中に持たず、日本語にも切り替わらない。
///
/// - 英字（ラテン文字。ASCII とアクセント付き、U+024F まで）だけのリスト：false
/// - かなだけのリスト（ローマ字で打つ。[isRomajiTarget]）：false。候補ありの欄では、ローマ字で
///   かなにならないキーを欄から消しても Gboard に伝わらず、Gboard が覚えている文字を付けて
///   次のキーを送ってくるため、同じキーが何度も判定に入る（2026-11-29、Android エミュレーターで確認）
/// - それ以外（漢字・中国語・キリル文字・ハングルなど）：true。日本語入力などで確定して打つ
///
/// 判定の規則（変換中は判定しない）はどちらでも同じ。
bool needsInputMethod(List<Word> words) {
  if (words.isNotEmpty && words.every((w) => isRomajiTarget(w.input))) {
    return false;
  }
  for (final word in words) {
    for (final rune in word.input.runes) {
      if (rune > 0x24F) {
        return true;
      }
    }
  }
  return false;
}
