import 'package:typle_core/typle_core.dart';

/// リストの入力に、ラテン文字（ASCII とアクセント付きの文字、U+024F まで）以外が含まれるか。
///
/// 含まなければ練習欄は候補を切る（`enableSuggestions: false`）。Android ではこれが
/// 「表示するパスワード」の種類として IME に伝わり、Gboard は英字を変換中にしたまま持たない。
/// 含むときは日本語入力などを使えるように候補を有効にする。パスワード欄では Gboard が
/// 日本語に切り替えられないため。判定の規則（変換中は判定しない）はどちらでも同じ。
bool needsInputMethod(List<Word> words) {
  for (final word in words) {
    for (final rune in word.input.runes) {
      if (rune > 0x24F) {
        return true;
      }
    }
  }
  return false;
}
