import 'dates.dart';
import 'models.dart';

// src/lib/sampleLists.ts（typle-r v2.67.0）：最初の記録の前のホーム画面のプレビューに使う、1 週間分の練習がある
// 二つのリスト。日付以外の値は固定で、日付は weekStart から始まる週とその前の週に置く。どの言語でも日本語で、Web 版の
// サンプルと同じ。

const sampleDevice = PracticeDevice(
  id: 'demo-device',
  name: 'MacBook',
  layout: 'US',
);

/// now 時点のサンプルのリスト。weekStart（now より後でない）から始まる週に、その始まりから now まで等間隔に 8 回、
/// その前の週に 3 回の練習を置く。週のまとめがどの日でも埋まり、先週との比べにも相手がある。
List<WordList> sampleLists({
  required DateTime now,
  required DateTime weekStart,
}) {
  final start = weekStart.millisecondsSinceEpoch.toDouble();
  final span = now.millisecondsSinceEpoch.toDouble() - start;
  const day = 24.0 * 3600 * 1000;
  DateTime at(double ms) =>
      DateTime.fromMillisecondsSinceEpoch(ms.floor(), isUtc: true);
  DateTime thisWeek(double slot) => at(start + span * slot / 9);
  DateTime lastWeek(double daysBefore) =>
      at(start - daysBefore * day + 21 * 3600 * 1000);
  Word word(String input, String annotation) =>
      Word(display: input, input: input, annotation: annotation);
  StoredRecord run(
    String id,
    DateTime when,
    double time,
    double accuracy,
    int wordCount, [
    List<String> missed = const [],
  ]) => StoredRecord(
    id: id,
    time: time,
    date: isoString(when),
    mistakes: missed.length,
    accuracy: accuracy,
    device: sampleDevice,
    wordCount: wordCount,
    missed: missed.isEmpty
        ? null
        : [for (final w in missed) MissedWord(word: w, count: 1)],
  );
  final created = isoString(at(start - 7 * day));
  return [
    WordList(
      id: 'demo-git',
      name: 'よく使う Git コマンド',
      words: [
        word('git status', '作業ツリーの状態を見る'),
        word('git add -p', '変更を少しずつステージする'),
        word('git commit --amend', '直前のコミットを直す'),
        word('git switch -c', '新しいブランチを作って移る'),
        word('git log --oneline', '履歴を1行ずつ見る'),
        word('git rebase -i', 'コミットを並べ替える・まとめる'),
        word('git stash', '変更を一時的に退避する'),
      ],
      records: [
        run('demo-git-1', lastWeek(3), 42.8, 91.4, 7, [
          'git rebase -i',
          'git commit --amend',
        ]),
        run('demo-git-2', lastWeek(1), 38.1, 94.2, 7, ['git rebase -i']),
        run('demo-git-3', thisWeek(1), 33.5, 97.1, 7, ['git add -p']),
        run('demo-git-4', thisWeek(3), 31.9, 97.6, 7, ['git rebase -i']),
        run('demo-git-5', thisWeek(5), 29.4, 100, 7),
        run('demo-git-6', thisWeek(7), 27.6, 100, 7),
      ],
      createdAt: created,
      category: 'プログラミング',
      tags: ['Git'],
      group: 'Git',
    ),
    WordList(
      id: 'demo-words',
      name: 'ITの英単語',
      words: [
        word('deploy', '配置する・公開する'),
        word('deprecate', '非推奨にする'),
        word('idempotent', '何度実行しても同じ結果になる'),
        word('latency', '遅延'),
        word('throughput', '処理量'),
        word('fallback', '代わりの手段'),
      ],
      records: [
        run('demo-words-1', lastWeek(2), 35.2, 88.9, 6, [
          'idempotent',
          'throughput',
        ]),
        run('demo-words-2', thisWeek(2), 30.7, 93.8, 6, ['idempotent']),
        run('demo-words-3', thisWeek(4), 28.3, 95.5, 6, ['deprecate']),
        run('demo-words-4', thisWeek(6), 26.1, 97.0, 6, ['idempotent']),
        run('demo-words-5', thisWeek(8), 24.8, 100, 6),
      ],
      createdAt: created,
      category: '語学',
      tags: ['英語'],
      group: '英単語',
    ),
  ];
}
