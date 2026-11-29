# 計画7の決めごとと残したもの（2026-11-30）

計画7（単語パック・公式パック・関心・単語一覧の画面とスケルトン）を自動で進めたときに決めたこと（Ruling）と、直さずに残したもの。最終レビューは2つに分けて行い、Important 3 件と Minor 4 件を直した。

## 決めたこと

- | 7 self | carries may be stale | Ruling: verify first, skip with reason |
- | env | sandbox | Ruling: disable on "Operation not permitted" |
- Ruling: followed pack menu also shows 練習/書き出す (Swift) though plan said コピー/フォロー解除 only; empty-state button 単語リストを作成 (Swift) not パックを作成; no 練習記録を見る for lists without records (Swift, closes plan 6 M2) — Swift is the model — cost: none vs Swift
- Ruling: pack editor save bar at page end (matches Flutter list editor) vs Swift pinned bottom — consistency within the app — cost: cosmetic
- Ruling: General page gets no in-page interests link and loses the tour entry — Swift v0.68 GeneralSettingsView removed the card; interests via sidebar — plan said "link" — cost: one less entry point vs plan text, matches Swift
- Ruling: words page hides 編集 for followed lists (plan + consistency with packs page list menu) though Swift WordsView shows it (editor then shows read-only notice) — cost: one fewer path to the notice
- Ruling: keep pack+level practice picker although Swift v0.68 ListPickerSheet is flat (my inventory was wrong) — reviewer rates Minor (one extra tap, no lost function) — cost: divergence from Swift; reversible, surface to user
- Ruling: name sort stays non-ICU (Web/JS parity, same as existing sortOverviews) — cost: non-ideal order for some languages
- Ruling: /packs/create back with no changes closes app (sidebar destination, same as other roots; Swift leave()) — cost: none vs Swift

## 直さずに残したもの

- 単語一覧から開いた編集を戻ると単語パックへ行く（Swift と同じ）
- 端末の追加で「練習に使う」の保存が失敗したときの扱い（あとで）
- 長い絵文字のレベルが欄のエラーでなく保存のエラーになる（Swift も同じ。上流の課題）
- `catch (_)` が例外とスタックを記録しない、`RenderFitsOrStack` に `computeDryLayout` がない（Minor）
- 名前の並びが言語の照合でない（Web 版と同じ）
