import 'models.dart';
import 'support.dart';

// src/lib/wordDraft.ts

enum DraftProblemKind { name, display, input }

/// 下書きのリストが保存できない理由（DraftProblem）：名前、または単語の display・input。単語はエディタが行ごとに
/// 付ける key で指す。
class DraftProblem<K> {
  final DraftProblemKind kind;

  /// 単語の問題のときだけ。
  final K? key;

  const DraftProblem.name() : kind = DraftProblemKind.name, key = null;
  const DraftProblem.display(K this.key) : kind = DraftProblemKind.display;
  const DraftProblem.input(K this.key) : kind = DraftProblemKind.input;

  @override
  bool operator ==(Object other) =>
      other is DraftProblem && other.kind == kind && other.key == key;

  @override
  int get hashCode => Object.hash(kind, key);

  @override
  String toString() =>
      'DraftProblem.${kind.name}${kind == DraftProblemKind.name ? '' : '($key)'}';
}

/// draftProblems：先に名前、そのあとは単語ごとに多くても一つ：display が空なら display、でなければ input が空白だけの
/// とき input。input が空なのは問題でない（display の意味になる）。単語の前後の空白は、入力する文字かもしれないので
/// そのままにする。
List<DraftProblem<K>> draftProblems<K>({
  required String name,
  required List<({K key, Word word})> words,
}) {
  final problems = <DraftProblem<K>>[];
  if (jsTrim(name).isEmpty) {
    problems.add(DraftProblem<K>.name());
  }
  for (final (:key, :word) in words) {
    if (jsTrim(word.display).isEmpty) {
      problems.add(DraftProblem<K>.display(key));
    } else if (word.input.isNotEmpty && jsTrim(word.input).isEmpty) {
      problems.add(DraftProblem<K>.input(key));
    }
  }
  return problems;
}
