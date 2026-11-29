/// 練習欄の値が変わったとき、判定に渡すかどうかの判断。Flutter に依存しない。
sealed class GateAction {
  const GateAction();
}

/// 判定に渡す。[committed] は欄の今の文字列。
class Judge extends GateAction {
  final String committed;
  const Judge(this.committed);
}

/// 変換中なので何もしない。
class Wait extends GateAction {
  const Wait();
}

/// 貼り付けなど、変換を経ない2文字以上の一度の増加。判定済みの入力に戻す。
class Reject extends GateAction {
  const Reject();
}

/// [judged] は直前の欄の文字列（欄は判定のたびに判定済みの入力に戻るので、変換中でなければ判定済みの入力と同じ）、[text] は欄の今の文字列、[composing] は今変換中か、
/// [wasComposing] は直前の値が変換中だったか。
GateAction gate({
  required String judged,
  required String text,
  required bool composing,
  required bool wasComposing,
}) {
  if (composing) {
    return const Wait();
  }
  // 変換の確定では、複数文字が一度に増える。
  if (!wasComposing && text.runes.length - judged.runes.length >= 2) {
    return const Reject();
  }
  return Judge(text);
}
