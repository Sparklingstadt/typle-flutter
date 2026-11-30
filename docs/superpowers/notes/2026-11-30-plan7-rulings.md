# 計画7の決めごとと残したもの（2026-11-30）

計画7（単語パック・公式パック・関心・単語一覧の画面とスケルトン）を自動で進めたときに決めたこと（Ruling）と、直さずに残したもの。最終レビューは2つに分けて行い、Important 3 件と Minor 4 件を直した。

## 決めたこと

- | 7 self | carries may be stale | Ruling: verify first, skip with reason |
- | env | sandbox | Ruling: disable on "Operation not permitted" |
- Ruling: followed pack menu also shows 練習/書き出す (Swift) though plan said コピー/フォロー解除 only; empty-state button 単語リストを作成 (Swift) not パックを作成; no 練習記録を見る for lists without records (Swift, closes plan 6 M2) — Swift is the model — cost: none vs Swift
- ~~Ruling: pack editor save bar at page end (matches Flutter list editor) vs Swift pinned bottom — consistency within the app — cost: cosmetic~~ → **Web に合わせた（2026-11-30、web-parity #10）**：パックとリストのエディタの保存の帯を画面の下に貼り付ける。共通の `design/widgets/editor_save_bar.dart`（`EditorLayout`・`EditorSaveBar`）。狭い幅は幅いっぱいの帯、640 以上は角丸の浮いた帯。リストの件数の変わる注意と保存できなかった理由も帯の中に出す（Web の WordListSaveBar）
- Ruling: General page gets no in-page interests link and loses the tour entry — Swift v0.68 GeneralSettingsView removed the card; interests via sidebar — plan said "link" — cost: one less entry point vs plan text, matches Swift
- ~~Ruling: words page hides 編集 for followed lists (plan + consistency with packs page list menu) though Swift WordsView shows it (editor then shows read-only notice) — cost: one fewer path to the notice~~ → **Web に合わせた（2026-11-30、web-parity #9）**：フォロー中のリストにも「編集」を出し、エディタが公式パックの注意を出す（Web の WordsView.tsx:100）
- Ruling: keep pack+level practice picker although Swift v0.68 ListPickerSheet is flat (my inventory was wrong) — reviewer rates Minor (one extra tap, no lost function) — cost: divergence from Swift; reversible, surface to user
- ~~Ruling: name sort stays non-ICU (Web/JS parity, same as existing sortOverviews) — cost: non-ideal order for some languages~~ → **Web に合わせた（2026-11-30、web-parity #11、Fix round 1）**：Web は `Intl.Collator(locale, {numeric: true})`。`scripts/gen-collation.mjs` が Node の ICU で ja と en の照合の表（`resources/collation_tables.g.dart`）を作り、`compareNames`・`collateNames`（`name_order.dart`）が 1 段目（数は値で）→ 2 段目 → 3 段目 → 元の文字列で比べる。ja の漢字は JIS の順（英語→社会→数学→日本語→理科）。表示言語を sortPacks・packLabels/listLabels・sortOverviews・sortRankings に渡し、照合で同じなら Web と同じ次の鍵（新しい順・元の順）。282 の名前の fixture（Node の期待値）と 3000 のランダムな名前で Node と一致を確かめた。近似が残るのは ICU の縮約と分けられない展開（ja 70 字・en 5 字、㈹ など）
- Ruling: /packs/create back with no changes closes app (sidebar destination, same as other roots; Swift leave()) — cost: none vs Swift

## 直さずに残したもの

- 単語一覧から開いた編集を戻ると単語パックへ行く（Swift と同じ）
- 端末の追加で「練習に使う」の保存が失敗したときの扱い（あとで）
- 長い絵文字のレベルが欄のエラーでなく保存のエラーになる（Swift も同じ。上流の課題）
- `catch (_)` が例外とスタックを記録しない、`RenderFitsOrStack` に `computeDryLayout` がない（Minor）
- ~~名前の並びが言語の照合でない（Web 版と同じ）~~ → Web の Collator と同じ表で並べる（上の決めごと）

## Web 版に合わせたもの（2026-11-30、`2026-11-30-web-parity.md`）

ユーザーの指示で、Swift 版ではなく Web 版（typle-r）を手本にした。

- #1 空の状態とパックの画面の「ファイルから取り込む」の印を上向き（`Icons.file_upload_outlined`、Web の `Upload`）にした
- #5 CSV の取り込みで名前が空なら、置き換え／足すの確認と 1000 語の上限を通って取り込めたときだけファイル名を入れる。取り消しと上限では名前を変えない。ファイル名は拡張子を外し、リスト名の上限（`maxListName`＝200、UTF-16 の単位で Web の `slice(0, 200)` と同じ）で切る
- #8 練習のリスト選びの検索欄の案内を Web の `practice.picker.filter`（`wordListsWordsFilter`「リスト名・カテゴリ・タグで絞り込む」）にした。検索の一致に Web の `matchesQuery` と同じくグループ（`group`）も足した
- #9・#10・#11 は上の決めごとのとおり
- Fix round 1：リストの保存の帯に「n件のエラーがあります」と「最初のエラーへ移動」（Web の WordListSaveBar。押すと最初の問題の欄へフォーカスして真ん中へ出す。保存したときも同じ）。リストの保存中のボタンは「保存中…」、広い幅のリストの保存のボタンに Web と同じ「Ctrl+Enter」（⌘Enter と Ctrl+Enter のどちらも効く）。Fix round 2 で、問題の数と「最初のエラーへ移動」の行き先を Web と同じく保存を試したあとは今の下書きから数え直すようにした。練習のリスト選びの案内は Web と同じキー（`practicePickerFilter` を上書き。英語は単語一覧の欄と句読点が違う）
- 残したもの（Fix round 1 の Minor）：帯は常に画面の下（Web は sticky で、短いフォームではフォームの直後）
