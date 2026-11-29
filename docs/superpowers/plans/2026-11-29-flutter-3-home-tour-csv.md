# Typle Flutter 版 計画3：ホーム・ツアー・CSV・公式パックの追加

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Flutter 版にホーム（今週のまとめ・次に練習するリスト・リスト別の推移、記録がないときの「はじめての方へ」と見本）、初回のツアー（関心 → パック → 練習を始める）、CSV・TSV の取り込みと CSV の書き出し、「関心から公式パックを追加」を足し、計画2で残した片付けを終える。

**Architecture:** 規則は typle_core（`summarize`・`nextLists`・`listTrends`・`speedScale`・`accuracyScale`・`welcomePacks`・`shouldWelcome`・`addOfficialLists`・`parseWordData`・`encodeWordCsv`・`wordFilename`）を呼ぶだけにし、画面に規則を書かない。ツアーへの誘導は go_router の `redirect` で行う（Swift 版の `reload` と同じ条件）。OS の違い（共有シートの出し方）は `app/lib/platform/` に置く。

**Tech Stack:** Flutter 3.47.9、flutter_riverpod 3、go_router 18、fl_chart、file_picker、share_plus。

**Spec:** `docs/superpowers/specs/2026-11-29-flutter-app-design.md`

全4回の3つ目。計画4は Handwriting・結合テスト・CI の仕上げ。ブランチは `feat/home`（`feat/screens` から切る。PR #3 がマージされたら付け替える）。

## Global Constraints

- 計画2の Global Constraints（`docs/superpowers/plans/2026-11-29-flutter-2-screens.md`）はすべてそのまま有効。とくに：規則は typle_core、Riverpod はコード生成なし、`Platform.isIOS` を画面に書かない、時刻はミリ秒の `double`、文言は `scripts/strings-to-arb.mjs`（Swift にない文は `scripts/l10n-overrides.json` の `additions`）、生成した `.arb` を手で直さない、「端末」は練習に使うキーボードの意味だけ。
- 動きの手本は Swift 版：ホーム `Shared/Home/`（`HomeView`・`TrendCard`・`Delta`）と `Shared/Design/TrendChart.swift`、ツアー `Shared/Welcome/WelcomeTourView.swift`、CSV `Shared/Lists/CsvExport.swift` と `ListEditorView.readFile`/`add`、公式パック `AppModel.addOfficialPacks`・`dismissWelcome` と `WorkspaceStore.addOfficialPacks`。
- ツアーの印：`shared_preferences` の `typle-r:welcome-dismissed`（文字列の配列。`flutter:local` を含めば閉じた扱い。Web 版・Swift 版と同じ）。
- 起動時の画面はホーム（`/home`）にする。保存したことがなく（`revision == 0`）ツアーを閉じていなければ、`/home` と `/practice` から `/welcome` へ移す（`shouldWelcome(revision:, dismissed:)`）。
- 取り込める大きさは `maxImportBytes`（1 MiB）、単語は `maxWords`（1000）まで。
- 新しい依存：`fl_chart`、`file_picker`、`share_plus`（作る時点の stable に合う版）。
- コミットは日本語、末尾に `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`。

## Review Focus

1. **すでに記録やリストを保存している人が、ツアーに飛ばされない**（`revision > 0` なら出さない。閉じた印があれば出さない）。→ Task 3 にテストを足す。
2. **保存後に「関心から公式パックを追加」でパックを足したとき**、今のリストの後ろに足し、同じ ID のリストを重ねない。最初のツアーでは入門パックの代わりに選んだパックだけで始める。→ Task 2 にテストを足す。
3. **壊れた・大きすぎる・形式の違うファイルを取り込んだとき**、理由が出て、編集中の行は消えない。すでに行があるときは「置き換える／後ろに足す」を選べ、合わせて 1000 語を超えるなら足さない。→ Task 7 にテストを足す。
4. **書き出したファイル名が安全**（`wordFilename`）で、iPad の共有シートが正しい位置から出る（ポップオーバーの位置がないと落ちる）。→ Task 8 にテストを足す。
5. **記録が「思い出す」や Handwriting だけのとき・記録が1件だけのとき**、ホームの正確率や推移が空・0除算で崩れず、375 pt 幅でもはみ出さない。→ Task 5 にテストを足す。

---

### Task 1: 計画2の片付け（共通の部品と細かい不具合）

**Files:**
- Create: `app/lib/design/widgets/filter_menu.dart`、`app/lib/design/widgets/segmented.dart`、`app/lib/design/widgets/confirm.dart`
- Modify: `app/lib/records/records_page.dart`、`app/lib/records/rankings_page.dart`、`app/lib/lists/lists_page.dart`、`app/lib/devices/devices_page.dart`、`app/lib/lists/editor_guard.dart`（確認ダイアログを `confirm.dart` に寄せる）、`app/lib/practice/practice_page.dart`、`app/lib/lists/word_row.dart`、`scripts/l10n-overrides.json`
- Test: 各画面の既存テスト、`app/test/design/segmented_test.dart`、`app/test/practice/practice_page_test.dart`、`app/test/lists/list_editor_page_test.dart`、`app/test/l10n_test.dart`

**Interfaces:**
- Produces:
  - `class FilterMenu<T>`（records_page から移す。名前と引数はそのまま）
  - `class Segmented<T> extends StatelessWidget { Segmented({required List<T> values, required T selected, required ValueChanged<T> onChanged, required String Function(T) label, String? semanticLabel}); }`（`PracticeMode`/`RankOrder` を決め打ちしない。各選択肢に `Semantics(selected:)`）
  - `Future<bool> confirmDestructive(BuildContext context, {required String title, required String message, required String confirmLabel})`（一覧・記録・端末の削除と、編集を捨てる確認で使う）

- [ ] **Step 1:** 失敗するテストを書く：
  - `Segmented` が `label` で文字を出し、選ばれた項目の `Semantics.selected` が true。
  - 練習の依頼（`practiceRequestProvider`）を、`PracticePage` がまだ作られていないうちに出しても、あとで `/practice` を開いたときに処理される（`initState` で読む）。Task 3 で起動時の画面がホームに変わるので、ここで直しておく。
  - 単語の欄からフォーカスが外れたら、`WordRow` の「待ち」（`_pending`）を捨てる。そのあとの外からの変更が欄に出る。
  - 英語の数の文言（単語数・練習回数）が、1 のとき単数になる（例：`1 word`・`1 time`、`2 words`）。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** 実装する。英語の複数形は `l10n-overrides.json` の `en` の上書きで ICU の plural（`{p0, plural, =1{1 word} other{{p0} words}}`）を書く。`strings-to-arb.mjs` がこの形を通すように直す（plural の中の `{p0}` を波括弧の誤りとして止めない）。日本語はそのまま。上書きした英語の文を `l10n_test` で確かめる。
- [ ] **Step 4:** `flutter test`・`flutter analyze`・format の確認が通る。
- [ ] **Step 5:** コミット（「共通の部品を design に移し、計画2で残した不具合を直す」）。

### Task 2: ツアーと公式パックの状態

**Files:**
- Modify: `app/lib/storage/settings_store.dart`、`app/lib/state/settings_notifier.dart`、`app/lib/state/workspace_notifier.dart`、`app/lib/state/providers.dart`
- Test: `app/test/state/welcome_state_test.dart`

**Interfaces:**
- Consumes: typle_core の `OfficialPack`・`officialPacks`・`addOfficialLists`・`shouldWelcome`・`starterPacks`
- Produces:
  - `SettingsStore`：`bool get welcomeDismissed`（`typle-r:welcome-dismissed` の配列に `localAccountId` を含むか）、`Future<void> dismissWelcome()`（配列に足す。ほかの値は残す）
  - `Settings.welcomeDismissed`、`SettingsNotifier.dismissWelcome()`
  - `WorkspaceNotifier.addOfficialPacks(List<OfficialPack> entries, {required bool replacing})`（Swift 版と同じ：`replacing` なら今のリストを捨てて `addOfficialLists([], entries)`、そうでなければ `addOfficialLists(lists, entries)`。保存の失敗は投げて状態を変えない）
  - `final workspaceRevisionProvider = Provider<int?>`（`workspaceRepositoryProvider` の `revision`。`workspaceProvider` が変わるたびに読み直す）
  - `final shouldWelcomeProvider = Provider<bool>`（`shouldWelcome(revision:, dismissed:)`）

- [ ] **Step 1:** テスト（Review Focus 1・2）：保存したことがなく印もないと `shouldWelcomeProvider` は true、保存すると false、印があれば false。`dismissWelcome` が配列のほかの値を残す。`addOfficialPacks(replacing: true)` で入門のリストが選んだパックのリストに入れ替わる。保存後の `replacing: false` で後ろに足し、同じ ID のリストは増えない。保存の失敗で状態が変わらない。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** 実装する。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「ツアーの印と公式パックの追加を状態に足す」）。

### Task 3: ホームとツアーの道筋

**Files:**
- Modify: `app/lib/app/router.dart`、`app/lib/shell/nav_list.dart`、`app/test/shell_test.dart`
- Create: 仮の `app/lib/home/home_page.dart`・`app/lib/welcome/welcome_page.dart`（Task 5・6 で作り込む。見出しだけ）

**Interfaces:**
- Produces：道筋 `/home`（起動時。`StatefulShellRoute` の最初の枝。サイドバー・ドロワーの先頭に「ホーム」）、`/welcome`（枠の外の画面）。`redirect`：`shouldWelcomeProvider` が true で行き先が `/home` か `/practice` なら `/welcome`。ツアーを閉じる・終えると `/home` か `/practice` に移る。

- [ ] **Step 1:** テスト（Review Focus 1）：初回は `/welcome` が出る。保存済み（`revision > 0`）なら `/home`。印があれば `/home`。`/lists` など他の画面へは直接行ける。サイドバーとドロワーに「ホーム」が先頭に出る。既存の shell のテスト（起動時の画面）を `/home` に直す。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** 実装する。`redirect` は `GoRouter(refreshListenable:)` に `shouldWelcomeProvider` の変化をつなぐ。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「ホームとツアーの道筋を足し、初回はツアーへ移す」）。

### Task 4: 推移のグラフ

**Files:**
- Modify: `app/pubspec.yaml`（`fl_chart`）
- Create: `app/lib/design/widgets/trend_chart.dart`
- Test: `app/test/design/trend_chart_test.dart`

**Interfaces:**
- Consumes: typle_core の `TrendPoint`・`Scale`・`speedScale`・`accuracyScale`
- Produces: `class TrendChart extends StatelessWidget { TrendChart({required List<TrendPoint> points, required Scale scale, required String Function(double) format}); }`（Swift の `TrendChart.swift` と同じ見た目：折れ線、目盛り `scale.ticks`、範囲 `scale.domain`、色 `TypleColors.trend`）

- [ ] **Step 1:** テスト：点が0個・1個・20個で例外にならない。目盛りの文字が `format` で出る。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** 実装する。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「推移のグラフの部品を作る」）。

### Task 5: ホームの画面

**Files:**
- Create: `app/lib/home/home_page.dart`（Task 3 の仮を置き換える）、`app/lib/home/trend_card.dart`、`app/lib/home/delta.dart`
- Test: `app/test/home/home_page_test.dart`

**Interfaces:**
- Consumes: Task 4、typle_core の `summarize`・`nextLists`・`listTrends`・`NextListReason`・`DashboardSummary`・`sampleLists`・`startOfWeek`・`durationParts`、`practiceRequestProvider`（次に練習するリストから練習へ）、`platform/links.dart`（「はじめての方へ」のカードは Web 版を開く）

- [ ] **Step 1:** テスト：
  - 記録があるとき：今週のまとめ（練習回数・連続練習・平均正確率・練習時間と先週との差）、次に練習するリスト（押すと練習の依頼を出して `/practice`）、リスト別の推移が出る。
  - 記録がないとき：「はじめての方へ」のカードと、`sampleLists` で作った見本のダッシュボード（「見本」の印付き、押しても何も起きない）が出る。
  - 記録が「思い出す」や Handwriting だけ・1件だけのとき、正確率の欄が空の表示になり例外にならない。375×812 ではみ出さない（Review Focus 5）。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** Swift の `Shared/Home/` を手本に作る。日・週の区切りは `LocalDayCalendar`。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「ホームの画面を作る」）。

### Task 6: はじめてのツアー

**Files:**
- Create: `app/lib/welcome/welcome_page.dart`（Task 3 の仮を置き換える）、`app/lib/welcome/widgets/`（`step_dots.dart`、`key_toggle.dart`、`typed_heading.dart`、`typing_demo.dart`）
- Test: `app/test/welcome/welcome_page_test.dart`

**Interfaces:**
- Consumes: Task 2（`addOfficialPacks`・`dismissWelcome`・`workspaceRevisionProvider`）、typle_core の `interestOptions`・`welcomePacks`・`toggleWelcomeInterest`・`hasChildInterest`・`carryChecks`・`demoProgress`・`nativeLanguageNames`・`starterPacks`、`practiceRequestProvider`
- 入口：初回の誘導と、一般の「関心から公式パックを追加」（Task 9）。保存後に開いたときは `replacing: false`（後ろに足す）。

- [ ] **Step 1:** テスト：
  - ステップ1で関心を選ぶと、右側（狭い幅では下）に入門パックと最初の単語が出る。ステップ2で選んだパックにチェックが付き、「追加する」で `addOfficialPacks` が呼ばれ、ステップ3へ進む。ステップ3の「練習を始める」で最初のリストの練習の依頼を出して `/practice` に移る。
  - 「あとで」（Esc）で印が付き、入門パック3つで始まり `/home` に移る。
  - キー：Return で主ボタン、Esc で「あとで」、ステップ2の 1〜9 でチェックの切り替え、← で関心に戻る。
  - `MediaQuery.disableAnimations` のとき、見出しを最初から全部出し、入力の見本を打ち終わった形で止める。
  - 保存後に開いて足したとき、今のリストが残る（Review Focus 2）。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** Swift の `WelcomeTourView.swift` を手本に作る。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「はじめてのツアーを作る」）。

### Task 7: CSV・TSV の取り込み

**Files:**
- Modify: `app/pubspec.yaml`（`file_picker`）、`app/lib/lists/list_editor_page.dart`、`app/lib/lists/list_draft.dart`
- Create: `app/lib/platform/file_open.dart`
- Test: `app/test/lists/list_import_test.dart`

**Interfaces:**
- Produces:
  - `abstract interface class FileOpener { Future<({String name, Uint8List bytes})?> pickWordFile(); }` と `final fileOpenerProvider = Provider<FileOpener>`（本物は `file_picker`。拡張子 csv・tsv・txt。テストでは差し替える）
  - `ListDraft importWords(List<Word> words, {required bool replacing})`（`replacing` でなければ中身のある行の後ろに足す。合わせて `maxWords` を超えるなら `TypleError('importTooManyRows')` を投げる）

- [ ] **Step 1:** テスト（Review Focus 3）：
  - 空の編集画面で CSV を取り込むと行が入れ替わり、名前が空ならファイル名（拡張子なし）が入る。
  - 行があるときは「置き換える／後ろに足す」を選ぶ確認が出る。
  - 壊れたファイル（引用符の誤りなど）、1 MiB を超えるファイル、知らない拡張子では、`errorText` の理由が出て行は変わらない。
  - 合わせて 1000 語を超えるときは足さずに理由が出る。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** Swift の `ListEditorView.readFile`/`add` と同じ流れで実装する。読み取りは typle_core の `WordFileFormat.fromFileName` と `parseWordData`。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「単語リストに CSV・TSV を取り込めるようにする」）。

### Task 8: CSV の書き出し

**Files:**
- Modify: `app/pubspec.yaml`（`share_plus`）、`app/lib/lists/lists_page.dart`（行のメニューに「CSV を書き出す」）
- Create: `app/lib/platform/file_share.dart`
- Test: `app/test/lists/list_export_test.dart`

**Interfaces:**
- Produces: `abstract interface class FileSharer { Future<void> shareText({required String fileName, required String text, required Rect origin}); }` と `final fileSharerProvider = Provider<FileSharer>`（本物は `share_plus` で一時ファイルを共有。`origin` は iPad の共有シートの位置で、押したボタンの位置を渡す。テストでは差し替える）

- [ ] **Step 1:** テスト（Review Focus 4）：メニューの「CSV を書き出す」で `shareText` が `wordFilename(list.name, format: csv)` の名前と `encodeWordCsv(list.words)` の中身で呼ばれ、`origin` が押した項目の位置（空でない `Rect`）。名前に `/` や `:` を含むリストでも安全な名前になる。共有の失敗はエラーの文言で出る。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** 実装する。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「単語リストを CSV で書き出せるようにする」）。

### Task 9: 一般から公式パックを追加・仕上げ

**Files:**
- Modify: `app/lib/settings/general_page.dart`（「関心から公式パックを追加」→ `/welcome`）、`README.md`、設計書の「確かめた結果」
- Test: `app/test/settings/general_page_test.dart`

- [ ] **Step 1:** テスト：一般の「関心から公式パックを追加」で `/welcome` が開き、保存後なので追加は後ろに足す（Task 6 の動きにつながる）。
- [ ] **Step 2:** FAIL → 実装 → PASS。
- [ ] **Step 3:** `flutter test`・`flutter analyze`・format・`dart test`（typle_core）・`flutter build apk --debug`・`flutter build ios --simulator --no-codesign` がすべて通る。README にホーム・ツアー・CSV を書き足す。
- [ ] **Step 4:** コミット。実機での確かめ（初回のツアー → パックを選ぶ → 練習 → ホームに出る、CSV の取り込みと書き出し、iPad の共有シートの位置、計画2で残した Return と Android の貼り付け）と push・PR は、進める人（コントローラー）が本人と行う。

---

## 自分での確かめ（書いたあとに行ったもの）

- 設計書の範囲のうち、この計画で扱うのは「範囲」のホーム・はじめに・単語リストの CSV・一般の「関心から公式パックを追加」と、「そのほか」の CSV・グラフ・視差効果を減らす設定。Handwriting と結合テストは計画4。
- 計画2の ledger で計画3に回したもの（共通の部品、練習の依頼の読み始め、`_pending` の手放し、英語の複数形）は Task 1 に入れた。
- 名前の揃え：`shouldWelcomeProvider`・`workspaceRevisionProvider`・`SettingsNotifier.dismissWelcome`・`WorkspaceNotifier.addOfficialPacks`・`TrendChart`・`FileOpener`/`fileOpenerProvider`・`FileSharer`/`fileSharerProvider`・`importWords`・`Segmented`・`FilterMenu`・`confirmDestructive` を、定義したタスクと使うタスクで同じ名前にした。
