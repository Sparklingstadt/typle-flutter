# Typle Flutter 版 計画7：単語パック・公式パック・関心・単語一覧の画面とスケルトン（typle-ipad v0.68.0）

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 計画5で入れたパックの規則（Library・フォロー・パックの編集・パックファイル・関心）を、画面から使えるようにする。

- 「単語リスト」の画面を「単語パック」に置き換える。
- リストの編集を v0.68 の形にする。
- パックの作成・編集・コピー・書き出し・取り込みの画面を作る。
- 公式パックの画面、関心の画面、単語一覧の画面を足す。
- 練習のリスト選びを、パック・レベルの形にする。
- 読み込み中にスケルトンを出す。

これで typle-ipad v0.68.0 への追いかけを終える。

**Architecture:**
- 規則は typle_core（計画5）を呼ぶだけにする。
- 画面の手本は Swift 版：
  - `Shared/Lists/`：`PacksView`・`PackEditorView`・`PackParts`・`PackRows`・`PackToolbar`・`WordListOptions`・`ListEditorView`・`ListEditorParts`・`CatalogView`・`WordsView`
  - `Shared/Settings/InterestsView.swift`
  - `Shared/Welcome/WelcomeTourView.swift`
  - `Shared/Practice/ListPickerSheet.swift`・`PracticeAside.swift`
  - `Shared/Design/Skeleton.swift`
  - `Shared/Shell/{Route,NavList,RootView}.swift`（トースト）
- 保存は `WorkspaceNotifier.updateLibrary` を通す。

**Tech Stack:** Flutter 3.47.9、flutter_riverpod 3、go_router 18、file_picker、share_plus、typle_core（計画5）。

**Spec:** `docs/superpowers/specs/2026-11-29-flutter-app-design.md`（「typle-ipad v0.68.0 への追いかけ」）。参照するメモ：
- 棚卸し `docs/superpowers/notes/2026-11-30-catch-up-v0.68.md`（F9〜F12・F13 のトースト）
- 計画5から回したもの `docs/superpowers/notes/2026-11-30-plan5-carry.md`
- 計画6から回したもの `docs/superpowers/notes/2026-11-30-plan6-carry.md`

全3回（計画5〜7）の最後。ブランチは `feat/catch-up` のまま続ける。

## Global Constraints

- **計画2〜6の Global Constraints は、すべてそのまま有効。** とくに次のもの。
  - 規則は typle_core に置き、画面に規則を書かない。
  - Riverpod はコード生成なしで使う。
  - `Platform.isIOS` を画面に書かない。
  - 文言は `scripts/strings-to-arb.mjs --ref origin/main` で作る。Swift にない文は overrides に入れる。生成した `.arb` は手で直さない。
  - 英語で数を含む文は ICU plural にする。
  - コミットは日本語で書き、末尾に `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` を付ける。
- **手本は typle-ipad v0.68.0**（`git -C ../typle-ipad show origin/main:<path>`）。見た目・文言・ふるまいは Swift 版に合わせる。Mac 専用のメニューとショートカットは対象外。
- **ルート**：Swift の `Route` に合わせる。
  - `/edit`（パック。`?pack=<id>` で開く）
  - `/words`（`?list=<id>`）
  - `/create`（`?pack=<id>`）
  - `/edit/list/<id>`
  - `/packs/create`、`/packs/edit/<id>`
  - `/packs/catalog`
  - `/interests`

  サイドバーは「単語パック」「単語一覧」「パックを作成」に変え、設定の節に「関心」を足す。今ある `/lists` へのリンク（ホーム・記録・ツアーなど）は新しいルートに直す。
- **フォロー中のパックとリスト**は、編集・コピー・削除できない（`packFollowed`）。メニューにも出さない（計画5 M1）。パックごとのコピーかフォロー解除だけができる。フォロー解除は記録ごと消えるので、確かめを出す。
- **パックファイル**：
  - 拡張子は `.typle-pack.json`。
  - 取り込みでは、1 MiB を超えるファイルを読む前に拒む（計画5の Ruling：Swift の `readPackFile` と同じく、画面の層に置く）。
  - 書き出しの名前は `wordFilename(name, extension:)` で決める。
  - 書き出しは `FileSharer`、取り込みは `FileOpener` を使う（計画3）。
- **トースト**：保存したことを、画面の下に 4 秒出して読み上げる（Swift の `AppModel.toast`）。
- **保存したあとの強調**：該当の行を 2.4 秒だけ緑にして開く（`/edit?pack=<id>`）。
- **一時の文言を消す**：計画6の Task 1 で一時的に残した次の文言を消し、新しいキーに置き換える。
  - `settings.packs.*`
  - `wordLists.row.official`・`wordLists.row.practiceThis`
  - ja の `wordLists.manager.count`・`wordLists.manager.countFiltered`
  - そのほか overrides の一時のもの（計画6 M5）

## Review Focus

1. **フォロー中のパック・リストに対して、編集・コピー・削除がどの入口からも出ない。** どの入口から入っても `packFollowed` を画面に出す。
   - 入口：行のメニュー、リストの編集画面、パックの編集画面、練習の脇、単語一覧の「編集」。
   - フォローを解除すると記録が消えることを、確かめのダイアログで伝える。
   - → Task 2・Task 3・Task 4 にテストを足す。
2. **パックファイルの取り込み**で、次のときに理由を出し、ライブラリを変えない。
   - 1 MiB を超える
   - 壊れている
   - リストがない
   - 上限を超える

   取り込めたときは、名前を（2）（3）と付け直し、レベルを 1 つにまとめる。→ Task 4 にテストを足す。
3. **リストの編集で**、次のときに理由がその欄に出て、保存しない。
   - パックを変えた結果、名前が重なる
   - レベルがぶつかる
   - 上限を超える

   1 リストだけのパックからリストを動かすと、元のパックが消える（`loneListPack`）。→ Task 3 にテストを足す。
4. **関心の画面**の切り替えはすぐ保存する。
   - 親を外すと子も外れる。子は、親を選んでいるときだけ選べる。
   - 合う公式パックのスイッチで、フォローとフォロー解除をまとめて行える（解除は確かめてから）。
   - ツアーで選んだ関心が、ここに出る。
   - → Task 5 にテストを足す。
5. **既存の動きが壊れていない。** 次のものが、新しいルートで今までどおり動く。
   - 練習のリスト選び（パックをまたいでも、レベルで選んでも）
   - ベスト記録・練習記録の絞り込み
   - ホームの「次に練習するリスト」と苦手な単語
   - CSV の取り込み・書き出し

   旧 `/lists` のブックマーク・リンクは `/edit` に移す。→ Task 1・Task 6 にテストを足す。

---

### Task 1: ルート・ナビ・トースト・スケルトンの土台（F12・F13）

**Files:**
- Modify：`app/lib/app/router.dart`、`app/lib/shell/nav_list.dart`（と、ドロワーの中身）、`app/lib/shell/shell_scaffold.dart`（読み込み中の表示）
- Create：`app/lib/design/widgets/toast.dart`（`toastProvider` と表示）、`app/lib/design/widgets/skeleton.dart`
- Test：`app/test/app/router_v068_test.dart`、`app/test/design/toast_test.dart`、`app/test/design/skeleton_test.dart`

- [ ] **Step 1:** テスト。
  - 新しいルートがそれぞれ開く。まだない画面は仮の画面でよい。
  - 旧 `/lists` は `/edit` に、旧 `/lists/<id>` は `/edit/list/<id>` に移る。
  - サイドバーの並びが Swift 版の `NavList` と同じ。
  - トーストは 4 秒で消え、読み上げられる。
  - 読み込み中はスケルトンが出る。
    - 練習・ホーム・作成と編集・そのほかで、それぞれの形になる。
    - 脈動は 2 秒で、視差効果を減らす設定では止まる。
    - 「読み込み中」の読み上げは 1 回だけ。
- [ ] **Step 2:** FAIL → Swift の `Route`・`NavList`・`RootView.ToastView`・`Skeleton.swift`（と typle-r の `*Loading.tsx`）に合わせて実装する → PASS。
- [ ] **Step 3:** コミットする（「単語パックの画面のルート・ナビ・トースト・スケルトンを足す」）。

### Task 2: 単語パックの画面（F9 の一覧）

**Files:**
- Create：`app/lib/lists/packs_page.dart`、`app/lib/lists/pack_rows.dart`、`app/lib/lists/pack_toolbar.dart`
- Modify：`app/lib/lists/lists_page.dart` を置き換えて消す（CSV の書き出し・「練習記録を見る」・削除の確かめなど今ある動きは、新しい行に移す）
- Test：`app/test/lists/packs_page_test.dart`

- [ ] **Step 1:** テスト（Review Focus 1）。
  - パックの行を開くと、中のリストが見える。フォロー中には「公式」の印が付く。
  - 検索の対象は、パック名・ラベル・中のリスト名・単語。
  - カテゴリ・タグで絞り込める（`ListFilter`）。
  - 並び順を「追加順」と「練習した順」で切り替えられる。
  - 自作とフォローの件数が出る。上限に達したら案内が出る。
  - パックのメニュー：練習・編集・リストを追加・コピー・書き出し・削除。
    - フォロー中は「コピー」と「フォロー解除」だけにする。
    - フォロー解除の確かめに、記録が消えることを出す。
  - リストのメニュー：練習・編集・コピー・CSV を書き出す・練習記録を見る・削除。フォロー中は編集・コピー・削除を出さない。
  - 削除の確かめに、単語数・記録数・「最後のリストならパックも消える」が出る。
  - 保存したあと、行が 2.4 秒緑になって開く。
  - 空のときは「公式パックをフォロー」「パックを作成」「ファイルから復元」が出る。
  - 375 pt 幅ではみ出さない。
- [ ] **Step 2:** FAIL → Swift の `PacksView`・`PackRows`・`PackToolbar`・`PackParts` に合わせて実装する → PASS。
- [ ] **Step 3:** コミットする（「単語リストの画面を単語パックの画面に置き換える」）。

### Task 3: リストの編集を v0.68 の形にする（F9）

**Files:**
- Modify：`app/lib/lists/list_editor_page.dart`、`list_draft.dart`、`editor_guard.dart`
- Test：`app/test/lists/list_editor_v068_test.dart`

- [ ] **Step 1:** テスト（Review Focus 1・3）。
  - パックの選び：自作のパックか、新しいパックを選ぶ。
  - レベルは 1 つで、手書きの印と同じカードに並ぶ。
  - 名前の重なりとレベルのぶつかりは、その欄に出る。
  - 保存の完了はトーストで出す。
  - フォロー中のリストを開くと、編集できず案内が出る。
  - `/create?pack=<id>` で開くと、そのパックが選ばれている。
  - 1 リストだけのパックからリストを動かすと、元のパックが消える。
  - CSV の取り込みは今までどおり動く。
- [ ] **Step 2:** FAIL → Swift の `ListEditorView`・`ListEditorParts` に合わせて実装する → PASS。
- [ ] **Step 3:** コミットする（「リストの編集をパックとレベルの形にする」）。

### Task 4: パックの作成・編集・コピー・パックファイル（F8 の画面）

**Files:**
- Create：`app/lib/lists/pack_editor_page.dart`、`app/lib/lists/pack_file_io.dart`（取り込みの読み込み：1 MiB を読む前に拒む。書き出し：`.typle-pack.json`）
- Modify：`app/lib/platform/file_open.dart`（拡張子とサイズの事前確認を受けられるようにする）
- Test：`app/test/lists/pack_editor_page_test.dart`、`app/test/lists/pack_file_io_test.dart`

- [ ] **Step 1:** テスト（Review Focus 1・2）。
  - **作る**：作成済みのリストを選んでパックにまとめる。元のパックに残りがあれば元は残り、空になれば消える。
  - **編集**：名前・説明・カテゴリ・タグを変えられる。リストを並べ替えられる。
  - **コピー**：（コピー）（コピー2）と名前が付き、記録は付かない。
  - **書き出し**：`wordFilename(name, extension: 'typle-pack.json')` で決めた名前と、`encodePackFile` の中身を共有シートに渡す。
  - **取り込み**：
    - 1 MiB を超えるときは、読む前に拒む。壊れている・リストがない・上限を超えるときは、理由を出してライブラリを変えない。
    - 取り込めたら、トーストが出てパックが強調される。
  - **フォロー中**：フォロー中のパックの編集画面は開かない（`packFollowed`）。
- [ ] **Step 2:** FAIL → Swift の `PackEditorView` と、`AppModel` の `copyPack`・`importPack`・`deletePack`・`addPack` に合わせて実装する → PASS。
- [ ] **Step 3:** コミットする（「パックの作成・編集・コピーと、パックファイルの書き出し・取り込みを足す」）。

### Task 5: 公式パック・関心の画面とツアー（F10）

**Files:**
- Create：`app/lib/lists/catalog_page.dart`、`app/lib/settings/interests_page.dart`
- Modify：`app/lib/state/workspace_notifier.dart`（`setInterests`。計画5・6から回したもの）、`app/lib/welcome/welcome_page.dart`、`app/lib/settings/general_page.dart`（「関心から公式パックを追加」を消す）
- Test：`app/test/lists/catalog_page_test.dart`、`app/test/settings/interests_page_test.dart`、`app/test/welcome/welcome_page_test.dart`

- [ ] **Step 1:** テスト（Review Focus 4）。
  - **公式パックの画面**：
    - すべての公式パックが出て、フォロー・フォロー解除・開くができる。
    - 関心に合うパックは、先に別の節に出る（`packMatchesInterests`）。
    - フォロー解除は確かめてから行う。
  - **関心の画面**：
    - 切り替えるとすぐ保存する。
    - 親を外すと子も外れる。子は、親を選んでいるときだけ選べる。
    - 合う公式パックのスイッチ、全選択、「フォロー」「フォロー解除」で `applyCatalogChoices` を行う（解除は確かめてから）。
  - **ツアー**：
    - 選んだ関心は、初回だけ保存する（計画5 で済んでいれば、確かめるだけ）。
    - 見出しのタイプ表示は 1 文字ずつ進めて止める（Swift 版の見た目の変更）。
  - **一般の画面**：「関心から公式パックを追加」が消え、関心の画面へのリンクになる（Swift 版の `GeneralSettingsView` に合わせる）。
- [ ] **Step 2:** FAIL → Swift の `CatalogView`・`InterestsView`・`WelcomeTourView`・`GeneralSettingsView` に合わせて実装する → PASS。一時の `settings.packs.*` を消す。
- [ ] **Step 3:** コミットする（「公式パックと関心の画面を足し、ツアーを合わせる」）。

### Task 6: 単語一覧と、練習のリスト選び（F11・F9）

**Files:**
- Create：`app/lib/lists/words_page.dart`
- Modify：`app/lib/practice/widgets/list_picker_sheet.dart`（複数リストのパックは 1 つの選択肢にし、開くとレベルで選ぶ。カテゴリで絞れる）、`practice_aside.dart`、`practice_page.dart`（リストがないときのボタン）
- Test：`app/test/lists/words_page_test.dart`、`app/test/practice/list_picker_v068_test.dart`

- [ ] **Step 1:** テスト（Review Focus 5）。
  - **単語一覧**：
    - 1 つのリストの単語を表で見る：番号・打つ文字。表示が違えばその下に表示、さらに補足も出す。
    - 幅 900pt 以上では左にリストの選択を置き、狭い幅では下のシートにする。
    - カテゴリは側の欄とシートで共有し、検索はそれぞれで持つ。
    - リストがない・指定が消えたときは先頭のリストを出す。
    - 「練習」「編集」ができる。フォロー中は「編集」を出さない。
  - **練習のリスト選び**：
    - パックを開いてレベルで選べる。カテゴリで絞れる。
    - 思い出して打つ・Handwriting のベストを、今までどおり出す。
  - **既存の入口**：ホーム・記録・ベスト記録からの入口が、新しいルートで動く。
- [ ] **Step 2:** FAIL → Swift の `WordsView`・`ListPickerSheet`・`PracticeAside`・`PracticeView` に合わせて実装する → PASS。
- [ ] **Step 3:** コミットする（「単語一覧を足し、練習のリスト選びをパックとレベルの形にする」）。

### Task 7: 計画5・6から回したものの片付けと仕上げ

**Files:** `plan5-carry.md`・`plan6-carry.md` で「計画7」に振り分けたもの。README と設計書。

- [ ] **Step 1:** 回したものを1つずつ確かめて直す。今のコードで当てはまらなくなったものは、理由を書いて飛ばす。
  - 名前の並びを言語の照合にするか（`sortPacks`・`listLabels`・`sortOverviews`）
  - `_quoted` の孤立サロゲート
  - 記録のないリストの「練習記録を見る」
  - `select`・`restart` の既定値
  - Semantics の `onTap`
  - テストの抜け
  - 設定の保存の失敗
  - 一時の文言の残り
- [ ] **Step 2:** README と設計書を書き足す。
  - README：単語パック、パックファイル、公式パック、関心、単語一覧。
  - 設計書：「計画7の確かめ」を足し、「範囲」の表を v0.68 の画面に直す。実機の行は「未確認」にする。
- [ ] **Step 3:** すべて通ることを確かめる。
  - `dart test`・`flutter test`・`flutter analyze`・format
  - `flutter build apk --debug`・`flutter build ios --simulator --no-codesign`
  - 結合テスト（iPad シミュレーターと Android エミュレーター）。ツアーの流れが変わっていれば、結合テストを Swift 版の今の `WelcomeTourTests` に合わせる。
- [ ] **Step 4:** コミットする。

---

## 自分での確かめ

- 棚卸しの §5 の 14〜18 は、次のように割り当てた。
  - 14：Task 2・3
  - 15：Task 4
  - 16：Task 5
  - 17：Task 6
  - 18：Task 1
  - F13 のトースト：Task 1
- 計画5・6から回したものは、Task 2（フォロー中のメニュー）、Task 4（1 MiB）、Task 5（`setInterests`）、Task 7（そのほか）に入れた。
- 計画6で残した一般の画面の「関心から公式パックを追加」は、Task 5 で関心の画面に置き換える。
