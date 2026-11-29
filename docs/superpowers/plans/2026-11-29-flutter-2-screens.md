# Typle Flutter 版 計画2：骨組み・保存・主な画面

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Flutter 版で、練習（タイピング）・単語リスト（作成・編集・複製・削除）・練習記録・ベスト記録・端末・一般の画面を、端末への保存と日本語・英語の文言つきで、iOS と Android で使えるようにする。

**Architecture:** 保存は `WorkspaceRepository`（ファイルとメモリの2つの実装）にまとめ、Riverpod の `WorkspaceNotifier`（`AsyncNotifier<WorkspaceDocument>`）がそれを通して読み書きする（Swift 版の `AppModel` と `LocalWorkspaceStore` の役割）。画面は go_router の `StatefulShellRoute` で共通の枠（上部バー・サイドバー／ドロワー）に入れる。規則はすべて `typle_core` を呼び、画面に規則を書かない。

**Tech Stack:** Flutter stable（3.47.9）、flutter_riverpod 3、go_router 18、path_provider、shared_preferences、flutter_localizations と gen-l10n、url_launcher。

**Spec:** `docs/superpowers/specs/2026-11-29-flutter-app-design.md`

計画は全4回の2つ目。計画3（ホーム・ツアー・CSV・公式パックの追加）、計画4（Handwriting・結合テスト・CI の仕上げ）が続く。ブランチは `feat/screens`（`feat/core` から切る。PR #2 がマージされたら main に付け替える）。

## Global Constraints

- 範囲：練習（タイピングのみ）・単語リスト（CSV の取り込み・書き出しは計画3）・練習記録・ベスト記録・端末・一般（表示言語・外観・ローマ字の対応表。「関心から公式パックを追加」は計画3）。ホームは計画3なので、起動時の画面は「練習」。
- 動きの手本は Swift 版（`../typle-ipad/Shared/`）。各タスクに対応するファイルを挙げる。見た目は Swift 版と Web 版に合わせる。細かい余白・アニメーションは作る人に任せる。
- 状態管理は Riverpod（コード生成なし）、画面の移動は go_router。`Platform.isIOS` などを画面のコードに書かない（OS の違いは `app/lib/platform/`）。
- 保存：`getApplicationSupportDirectory()/workspace.json`。形は `typle_core` の `WorkspaceFile`（`accountId` は `flutter:local`）。読めないファイルは上書きしない。書き込みは一時ファイル＋置き換え。1 MiB の上限は `encodeWorkspaceFile` が `guestQuotaExceeded` で拒む。
- 設定の保存は `shared_preferences`、キーは Swift 版と同じ：`typle-r:language`（`ja`／`en`、ないとき端末の言語）、`typle-r:theme`（`system`／`light`／`dark`）、`typle-r:live-stats-hidden`（bool）、`typle-r:device:flutter:local`（選んだ端末の id）。
- 文言：Swift 版の `Shared/Resources/{ja,en}.lproj/Localizable.strings` を `.arb` に変換する（Task 1）。キーは `.` で区切って lowerCamelCase（`common.form.add` → `commonFormAdd`）。「iPad」「Mac」を含む文は端末によらない言い方に直す（「この iPad」→「この端末」）。
- 練習欄は計画1の `PracticeField` と `needsInputMethod` を使う（設計書の「計画1で決まった `PracticeField` の約束」）。
- 時刻はミリ秒の `double`（`DateTime.now().millisecondsSinceEpoch.toDouble()`）。
- テスト：`flutter test`・`flutter analyze`・`dart format --set-exit-if-changed` がすべて通ること。ウィジェットテストは `MemoryWorkspaceRepository` と `SharedPreferences.setMockInitialValues` で動かし、ファイルに触れない。
- コミットは日本語、末尾に `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`。

## Review Focus

1. **保存に失敗したとき**（容量超過・書き込み失敗）に、画面が前の内容のまま残り、エラーの文言が出て、もう一度試せる。記録の保存なら練習の結果は消えない。→ Task 3・Task 7 にテストを足す。
2. **読めない `workspace.json`** のとき、ファイルを上書きせず、エラーと「再試行」を出す（初回のリストで上書きしない）。→ Task 3・Task 4 にテストを足す。
3. **練習中にリストや端末を変えようとしたとき**、確認なしに記録が捨てられない（Swift 版と同じく、練習中のリストの切り替えは確認する。端末は練習中は固定）。→ Task 7 にテストを足す。
4. **編集中のリストを保存せずに離れたとき**、黙って捨てない（確認を出す）。→ Task 8 にテストを足す。
5. **狭い画面（スマホ 375 pt 幅）** で、練習画面の欄・ライブ指標・結果・ベスト5件があふれずに見える。→ Task 5・Task 7 のウィジェットテストに 375×812 の場合を足す。

---

### Task 1: 依存関係と文言（.arb）の変換

**Files:**
- Modify: `app/pubspec.yaml`（`flutter_localizations`、`intl`、`path_provider`、`shared_preferences`、`url_launcher` を足す。`flutter: generate: true`）
- Create: `app/l10n.yaml`（`arb-dir: lib/l10n`、`template-arb-file: app_ja.arb`、`output-class: AppLocalizations`、`nullable-getter: false`）
- Create: `scripts/strings-to-arb.mjs`、`scripts/l10n-overrides.json`
- Create: `app/lib/l10n/app_ja.arb`、`app_en.arb`、`app/lib/l10n/error_text.g.dart`
- Test: `app/test/l10n_test.dart`

**Interfaces:**
- Produces: `AppLocalizations`（`AppLocalizations.of(context)`）、`String errorText(AppLocalizations l, TypleError error)`（`error_text.g.dart`。`errors.*` のキーを引き、`{name}` を `error.values` で埋める。知らないキーは `errors.unknown` があればそれ、なければキーそのもの）

- [ ] **Step 1: 失敗するテストを書く。** `l10n_test.dart`：(a) `app_ja.arb` と `app_en.arb` のメッセージのキーが同じ集合、(b) 各キーのプレースホルダー名が両方で同じ、(c) どの値にも `iPad`・`Mac` を含まない、(d) `errorText(ja, TypleError('listLimit', {'max': '150'}))` が `'単語リストは150件まで保存できます。'`、(e) 知らないキーでも例外にならない。
- [ ] **Step 2:** `cd app && flutter test test/l10n_test.dart` → FAIL。
- [ ] **Step 3:** `node scripts/strings-to-arb.mjs ../typle-ipad` を書く。`"key" = "value";` を読み、キーを lowerCamelCase に、`{name}` を ICU のプレースホルダー（`"placeholders": {"name": {"type": "String"}}`）に、`%@`・`%d`・`%lld` を順に `{p0}`・`{p1}` に変える。`l10n-overrides.json`（`{"ja": {"key": "直した文"}, "en": {...}}`）で上書きし、「iPad」「Mac」を含む文はここに直した文を書く。あわせて `errors.*` から `error_text.g.dart`（switch で各メソッドを呼ぶ）を生成する。生成物は手で直さない。
- [ ] **Step 4:** スクリプトを実行し、`flutter gen-l10n` のあと Step 2 のテストが PASS。`flutter analyze` もエラーなし。
- [ ] **Step 5:** コミット（「文言を Swift 版から .arb に移し、エラーの文言を引けるようにする」）。

### Task 2: テーマと部品

**Files:**
- Create: `app/lib/design/typle_colors.dart`（`ThemeExtension<TypleColors>`）、`app/lib/design/theme.dart`、`app/lib/design/widgets/`（`typle_button.dart`、`badge.dart`、`callout.dart`、`status_message.dart`、`page_layout.dart`）
- Test: `app/test/design_test.dart`

**Interfaces:**
- Produces: `ThemeData typleTheme(Brightness brightness)`、`TypleColors.of(BuildContext)`（フィールド名は Swift の `Theme` と同じ：`background`・`page`・`card`・`foreground`・`primary`・`primaryForeground`・`muted`・`mutedForeground`・`accent`・`border`・`input`・`ring`・`destructive`・`destructiveSoft`・`success`・`successSoft`・`amberSoft`・`amber`・`amberBorder`・`trend`・`pending`）、角丸 `TypleRadius.sm = 6`・`md = 8`（Swift の値。ほかの値も `Theme.swift` から写す）、`StatusMessage`（`success`／`error` と文言。Swift の `StatusMessage.swift`）、`TyplePage`（見出し・説明・本文の枠。Swift の `PageLayout.swift`）

- [ ] **Step 1:** `design_test.dart`：ライトの `TypleColors.background` が `Color(0xFFFFFFFF)`、ダークが `Color(0xFF0A0A0A)`、ダークの `border` が白の不透明度 0.1、`destructive` がライト `0xFFE7000B`・ダーク `0xFFFF6467`。`StatusMessage` の error がエラーの色で文言を出すウィジェットテスト。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** `../typle-ipad/Shared/Design/Theme.swift` の値をすべて写し、部品は `Buttons.swift`・`Badges.swift`・`Callout.swift`・`StatusMessage.swift`・`PageLayout.swift` を手本に作る。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「色・角丸と画面の部品を作る」）。

### Task 3: 保存（WorkspaceRepository）と設定

**Files:**
- Create: `app/lib/storage/workspace_repository.dart`、`app/lib/storage/file_workspace_repository.dart`、`app/lib/storage/memory_workspace_repository.dart`、`app/lib/storage/settings_store.dart`
- Test: `app/test/storage/file_workspace_repository_test.dart`、`app/test/storage/settings_store_test.dart`

**Interfaces:**
- Consumes: `WorkspaceFile`・`decodeWorkspaceFile`・`encodeWorkspaceFile`・`initialLists`・`TypleError`（typle_core）
- Produces:
  - `abstract interface class WorkspaceRepository { Future<WorkspaceDocument> load(); Future<WorkspaceDocument> change(WorkspaceDocument Function(WorkspaceDocument current) transform); int? get revision; }`
  - `class FileWorkspaceRepository implements WorkspaceRepository { FileWorkspaceRepository(Directory directory); static Future<FileWorkspaceRepository> standard(); }`（`standard()` は `getApplicationSupportDirectory()`）
  - `class MemoryWorkspaceRepository implements WorkspaceRepository { MemoryWorkspaceRepository({WorkspaceDocument? document, int revision = 1, Object? failNextWriteWith}); }`（`failNextWriteWith` はテスト用。次の `change` でその例外を投げる）
  - `const localAccountId = 'flutter:local'`
  - `enum Appearance { system, light, dark }`、`enum AppLanguage { ja, en }`
  - `class SettingsStore { SettingsStore(SharedPreferences prefs); AppLanguage? get language; Future<void> setLanguage(AppLanguage); Appearance get appearance; Future<void> setAppearance(Appearance); bool get liveStatsVisible; Future<void> setLiveStatsVisible(bool); String? get deviceId; Future<void> setDeviceId(String?); }`（キーは Global Constraints のとおり）

- [ ] **Step 1: 失敗するテストを書く。** 一時フォルダーで：
  - ファイルがないとき `load()` は `initialLists()` を返し、`revision` は 0、ファイルは作らない。
  - `change` はファイルを書き、`revision` が 1 増え、読み直すと同じ内容。
  - 書き込みのあと、同じフォルダーに一時ファイルが残らない。
  - 壊れた JSON のファイルでは `load()` が `TypleError('localReadFailed')` を投げ、ファイルの中身は変わらない。続けて `change` も `localReadFailed` を投げる（Review Focus 2）。
  - 1 MiB を超える変更では `TypleError('guestQuotaExceeded')` を投げ、ファイルも `revision` も前のまま（Review Focus 1）。
  - 書き込みに失敗したとき（書けないフォルダー）は `TypleError('localWriteFailed')`。
  - `SettingsStore`：値がないときの既定（`language` は null、`appearance` は system、`liveStatsVisible` は true、`deviceId` は null）と、保存して読み直すと同じ値。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** Swift の `Shared/Storage/WorkspaceStore.swift`（`load`・`change`）と同じ規則で実装する。書き込みは `workspace.json.tmp` に書いて `rename`。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「端末への保存と設定の保存を作る」）。

### Task 4: アプリの状態（Riverpod）

**Files:**
- Create: `app/lib/state/providers.dart`、`app/lib/state/workspace_notifier.dart`、`app/lib/state/settings_notifier.dart`
- Test: `app/test/state/workspace_notifier_test.dart`、`app/test/state/settings_notifier_test.dart`

**Interfaces:**
- Consumes: Task 3 の全部、typle_core の `saveList`・`duplicateList`・`deleteList`・`addRecord`・`removeRecord`・`saveDevice`・`chosenDevice`・`defaultDevice`
- Produces:
  - `final workspaceRepositoryProvider = Provider<WorkspaceRepository>((ref) => throw UnimplementedError());`（`main.dart` とテストで override）
  - `final settingsStoreProvider = Provider<SettingsStore>((ref) => throw UnimplementedError());`
  - `final workspaceProvider = AsyncNotifierProvider<WorkspaceNotifier, WorkspaceDocument>(WorkspaceNotifier.new);`
  - `class WorkspaceNotifier`：`Future<void> reload()`、`Future<void> saveList(WordList list, {required bool editing})`、`Future<WordList> duplicateList(String id, {required String Function(int) suffix})`、`Future<void> deleteList(String id)`、`Future<void> addRecord(StoredRecord record, {required String listId})`、`Future<void> deleteRecord(StoredRecord record, {required String listId})`、`Future<void> saveDevice(PracticeDevice device, {required bool editing, required String defaultName})`、`Future<void> deleteDevice(String id)`。失敗したら `TypleError` を投げ、`state` は前の値のまま（`AsyncError` にしない）。
  - `final settingsProvider = NotifierProvider<SettingsNotifier, Settings>(SettingsNotifier.new);`、`class Settings { AppLanguage? language; Appearance appearance; bool liveStatsVisible; String? deviceId; }`、`SettingsNotifier` の setter は `SettingsStore` に書いてから `state` を変える。
  - `final chosenDeviceProvider = Provider<PracticeDevice?>`（`chosenDevice(devices, id: settings.deviceId, defaultName: ...)`。既定の端末名は文言 `format.defaultDevice`。Provider に `BuildContext` がないので、既定の名前は `defaultDeviceNameProvider`（`Provider<String>`。`main.dart` で現在の言語の文言を入れて override）から取る）

- [ ] **Step 1:** `MemoryWorkspaceRepository` と `ProviderContainer` で：`saveList` のあと `workspaceProvider` の値にリストが入る。`failNextWriteWith: TypleError('guestQuotaExceeded')` のとき `saveList` は投げ、`state.value` は前のまま（Review Focus 1）。`load` が `localReadFailed` を投げるとき `workspaceProvider` は `AsyncError`、`reload()` で回復できる（Review Focus 2）。`duplicateList` は複製を返す。`settingsProvider` の各 setter が `SettingsStore` に書く。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** Swift の `Shared/AppModel.swift` の該当メソッドと同じ流れで実装する。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「アプリの状態を Riverpod で持つ」）。

### Task 5: 画面の枠と画面の移動

**Files:**
- Create: `app/lib/app/typle_app.dart`、`app/lib/app/router.dart`、`app/lib/shell/shell_scaffold.dart`、`app/lib/shell/top_bar.dart`、`app/lib/shell/nav_list.dart`、`app/lib/platform/links.dart`（ガイド・Typleについての URL を `url_launcher` で開く）
- Modify: `app/lib/main.dart`（確かめ用の画面をやめ、`ProviderScope` に repository・settings・既定の端末名の override を入れて `TypleApp` を出す。`--dart-define=TYPLE_DEMO=true` のときは `MemoryWorkspaceRepository(document: WorkspaceDocument(lists: sampleLists(...), devices: [sampleDevice]))`）
- Test: `app/test/shell_test.dart`

**Interfaces:**
- Consumes: Task 2・4
- Produces:
  - 道筋：`/practice`（起動時）・`/lists`・`/lists/new`・`/lists/:id/edit`・`/records`・`/rankings`（クエリ `list`・`mode`）・`/devices`・`/general`。`StatefulShellRoute.indexedStack` の枝は 練習・単語リスト・練習記録・ベスト記録・端末・一般 の6つ。
  - `GoRouter createRouter()`、`class TypleApp extends ConsumerWidget`（`MaterialApp.router`。`locale` は `settings.language`、`themeMode` は `settings.appearance`、`localizationsDelegates` と `supportedLocales` は ja・en）
  - `const sidebarBreakpoint = 1280.0`（Swift 版・Web 版と同じ）。幅がこれ以上ならサイドバー、未満なら上部バーのメニューボタンで開くドロワー。
  - 各画面の中身は Task 7〜10 で作る。この Task では見出しだけの仮の画面を置く。

- [ ] **Step 1:** `shell_test.dart`：幅 1400 でサイドバーに6項目が出る。幅 800 と 375（Review Focus 5）ではサイドバーがなく、メニューボタンでドロワーが開き、「単語リスト」を押すと `/lists` に移ってドロワーが閉じる。起動時は「練習」。上部バーのライト／ダークの切り替えで `settings.appearance` が変わる。表示言語を `en` にすると項目名が英語になる。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** Swift の `Shared/Shell/`（`RootView`・`TopBar`・`NavList`・`Drawer`・`Route`）を手本に作る。上部バーの保存先の表示は文言の「この端末」。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「画面の枠と画面の移動を作る」）。

### Task 6: 練習欄の約束の残りを片付ける

**Files:**
- Modify: `app/lib/practice/practice_field.dart`
- Test: `app/test/practice_field_test.dart`

**Interfaces:**
- Produces（計画1の約束に足す・変える）：
  - Return は `onSubmitted` の1つの経路だけで受ける。`Focus(onKeyEvent)` は Esc だけを扱い、Enter は扱わない（ハードウェアの Return も IME の確定の動作として `onSubmitted` に来る）。100 ms の待ち（`_returnHandledAt`）は消す。
  - `final Object? wordKey`：変わったら、`judged` が同じでも欄を戻して変換を捨てる（計画1で残した「最初の文字の変換中に飛ばす」の対処）。練習画面は `'${listId}:${session.index}:${restartCount}'` のような値を渡す。

- [ ] **Step 1:** テストを足す・直す：ハードウェアの Enter（`sendKeyEvent(LogicalKeyboardKey.enter)`）と `receiveAction(TextInputAction.done)` を続けても `onReturn` は1回。変換中に `wordKey` が変わると、`judged` が同じでも欄が戻り、そのあとの確定で前の文字が判定に入らない。100 ms の待ちのテストは消す。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** 実装する。設計書の「計画1で決まった `PracticeField` の約束」の該当行も書き換える。
- [ ] **Step 4:** PASS。iOS シミュレーターと Android エミュレーターで、ハードウェアの Return が1回だけ効くことを確かめる（`onReturn` を一時的に数える確かめ用の表示は残さない）。
- [ ] **Step 5:** コミット（「Return を1つの経路で受け、単語が変わったら変換を捨てる」）。

### Task 7: 練習の画面

**Files:**
- Create: `app/lib/practice/practice_controller.dart`、`app/lib/practice/practice_page.dart`、`app/lib/practice/widgets/`（`practice_header.dart`、`list_picker_sheet.dart`、`device_menu.dart`、`live_stats.dart`、`target_text.dart`、`upcoming_words.dart`、`practice_result.dart`、`best_records.dart`）
- Test: `app/test/practice/practice_controller_test.dart`、`app/test/practice/practice_page_test.dart`

**Interfaces:**
- Consumes: Task 4（`workspaceProvider`・`settingsProvider`・`chosenDeviceProvider`）、Task 6（`PracticeField`）、`needsInputMethod`、typle_core の `typeInput`・`sessionResult`・`compareInput`・`typingSpeed`・`elapsedTime`・`makeRecord`・`compareRun`・`comparableRecords`・`bestRecords`・`romajiGuide`・`isRomajiTarget`
- Produces:
  - `enum SaveState { idle, saving, saved, failed }`
  - `class PracticeState { String? listId; TypingSession session; PracticeDevice? device; StoredRecord? record; SaveState saveState; TypleError? saveError; bool composing; int restartCount; }`
  - `final practiceProvider = NotifierProvider<PracticeController, PracticeState>(PracticeController.new);`
  - `class PracticeController`：`void select(String? listId)`、`void restart()`、`String enter(String value, {required WordList list, required double now})`（判定後の判定済みの入力を返す。`PracticeField.onCommit` にそのまま渡せる）、`void setComposing(bool)`、`Future<void> retrySave()`。最後の単語で終わったら `makeRecord`（`id: randomId()`、端末は練習を始めたときの端末）で記録を作り、`workspaceProvider.notifier.addRecord` で保存する。失敗したら `saveState = failed` と `saveError`、結果と記録は残す（Review Focus 1）。
  - 練習中（`session.startedAt != null && finishedAt == null`）は端末を変えられない。リストの切り替えは、練習中なら確認のダイアログを出してから（Review Focus 3）。

- [ ] **Step 1: 失敗するテストを書く。**
  - controller：3語のリストを最後まで打つと `record` ができ、`workspaceProvider` のそのリストの `records` に1件増え、`saveState == saved`。`failNextWriteWith` のとき `saveState == failed`・`record` は残り、`retrySave()` で `saved` になり記録は1件だけ（同じ `id`）。
  - controller：かなのリストで `s`,`h`,`i` を1文字ずつ `enter` すると `input` が `し` になる（ローマ字は `typeInput` の中）。
  - page：英語のリストで `PracticeField` に1単語ずつ打つと次の単語に進み、終わると結果（所要時間・正確率・ミス・速度・ベストとの比較）が出る。Esc でやり直し。
  - page：練習中にリストを切り替えると確認が出て、「キャンセル」なら練習が続く（Review Focus 3）。
  - page：375×812 で結果とベスト5件が縦に並び、オーバーフローのエラーが出ない（Review Focus 5）。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** Swift の `Shared/Practice/`（`PracticeModel`・`PracticeView`・`TypingPracticeView`・`PracticeHeader`・`ListPickerSheet`・`DeviceMenu`・`LiveStatsView`・`TargetTextView`・`UpcomingWordsView`・`PracticeResultView`・`BestRecordsView`・`PracticeAside`）を手本に作る。Handwriting の部分（`Writing*`）は計画4なので作らない。`PracticeField` には `allowInputMethod: needsInputMethod(list.words)` と `wordKey` を渡す。ライブ指標の表示は `settings.liveStatsVisible`。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「練習の画面を作る」）。

### Task 8: 単語リストの画面

**Files:**
- Create: `app/lib/lists/lists_page.dart`、`app/lib/lists/list_editor_page.dart`、`app/lib/lists/word_row.dart`、`app/lib/lists/list_draft.dart`
- Test: `app/test/lists/lists_page_test.dart`、`app/test/lists/list_editor_page_test.dart`

**Interfaces:**
- Consumes: Task 4、typle_core の `listOverviews`・`sortOverviews`・`ListOrder`・`matchesQuery`・`draftProblems`・`copyName`・`WritingLanguage`・`WritingMark`・`isFollowed`
- Produces: `class ListDraft`（名前・カテゴリ・タグ・手書きの印と言語・単語の行（`key` を持つ `({Object key, Word word})`）。`WordList toList({required String id, required String createdAt, WordList? original})`。入力する文字が空欄なら表示と同じにする）

- [ ] **Step 1:** 一覧：検索で絞られる、並び替え（`ListOrder` の各値）、「練習する」で `/practice` に移ってそのリストが選ばれる、複製で「（コピー）」付きのリストが増える、削除は確認のあと消える。編集：行の追加・削除・並べ替え（`ReorderableListView`）、空の名前や空の行は保存できずに理由が出る（`draftProblems`）、保存すると一覧に戻り内容が変わる、公式パックのリスト（`isFollowed`）は編集できない旨が出る、変更して保存せずに戻ろうとすると確認が出る（Review Focus 4）、保存の失敗（`failNextWriteWith`）でエラーの文言が出て入力は残る。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** Swift の `Shared/Lists/`（`ListsView`・`ListEditorView`・`ListEditorParts`・`WordRowView`）を手本に作る。CSV の取り込み・書き出しのボタンは計画3で足すので置かない。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「単語リストの一覧と編集の画面を作る」）。

### Task 9: 練習記録とベスト記録の画面

**Files:**
- Create: `app/lib/records/records_page.dart`、`app/lib/records/record_row.dart`、`app/lib/records/rankings_page.dart`、`app/lib/records/ranking_detail.dart`
- Test: `app/test/records/records_page_test.dart`、`app/test/records/rankings_page_test.dart`

**Interfaces:**
- Consumes: Task 4、typle_core の `recordRows`・`filterRows`・`groupByDay`・`deviceOptions`・`recordTimeParts`・`formatAccuracy`・`listRanking`・`sortRankings`・`ListSort`・`RankOrder`・`PracticeMode`・`rankingStats`

- [ ] **Step 1:** 練習記録：日ごとの見出しの下に新しい順で並ぶ、リストと端末で絞り込める、削除は確認のあと消える、記録がないときの案内。ベスト記録：リストごとの順位、正確率順と速さ順の切り替え、通常・思い出す・Handwriting の切り替え、リストを開くと直近5回の平均、`/rankings?list=<id>` で開くとそのリストが開いている。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** Swift の `Shared/Records/`（`RecordsView`・`RecordRowView`・`RankingsView`・`RankingListRow`・`RankingDetailView`）を手本に作る。日の区切りは `LocalDayCalendar`。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「練習記録とベスト記録の画面を作る」）。

### Task 10: 端末と一般の画面

**Files:**
- Create: `app/lib/devices/devices_page.dart`、`app/lib/devices/device_editor.dart`、`app/lib/settings/general_page.dart`
- Test: `app/test/devices/devices_page_test.dart`、`app/test/settings/general_page_test.dart`

**Interfaces:**
- Consumes: Task 4、typle_core の `deviceProblem`・`deviceUsage`・`maxDevices`・`romajiExamples`・`romajiSyllabicN`・`romajiSmallTsu`

- [ ] **Step 1:** 端末：一覧と使用回数、選ぶと `settings.deviceId` が変わり練習画面の端末も変わる、追加・変更（`deviceProblem` の理由が出る）・削除（確認）。一般：表示言語の切り替えでその場で文言が変わる、外観（システム・ライト・ダーク）の切り替え、ローマ字の対応表が出る。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** Swift の `Shared/Devices/`（`DevicesView`・`DeviceEditor`）と `Shared/Settings/GeneralSettingsView.swift` を手本に作る。「関心から公式パックを追加」は計画3で足すので置かない。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「端末と一般の画面を作る」）。

### Task 11: 仕上げと実機での確かめ

**Files:**
- Modify: `README.md`（構成・起動・見本データ `--dart-define=TYPLE_DEMO=true`）、設計書の「確かめた結果」
- Delete: 計画1の確かめ用の画面の残り（`main.dart` の `CheckScreen` などが残っていれば）

- [ ] **Step 1:** `flutter test`・`flutter analyze`・`dart format --output=none --set-exit-if-changed packages/typle_core app/lib app/test`・`flutter build apk --debug`・`flutter build ios --simulator --no-codesign` がすべて通る。
- [ ] **Step 2:** iOS シミュレーター（iPad と iPhone）と Android エミュレーターで、リストを作る → 練習する → 記録とベストに出る → アプリを終了して開き直しても残る、を確かめる。
- [ ] **Step 3:** 計画1で残した Android の貼り付け（Gboard のクリップボード、ハードウェアキーボードの Ctrl+V）を確かめ、設計書の表を埋める。貼り付けが通ってしまうなら、`gate` の規則で拒めているかを調べ、直すかを本人に相談する。
- [ ] **Step 4:** コミットして push し、PR を作る。

---

## 自分での確かめ（書いたあとに行ったもの）

- 設計書の範囲のうち、この計画で扱うのは「状態と画面の移動」「保存」「練習欄」の残り、「範囲」の練習（タイピング）・単語リスト（CSV を除く）・練習記録・ベスト記録・端末・一般（公式パックの追加を除く）、「色と角丸」「文言」。ホーム・ツアー・CSV・公式パックの追加は計画3、Handwriting・結合テストは計画4。
- 名前の揃え：`WorkspaceRepository`・`MemoryWorkspaceRepository(failNextWriteWith:)`・`workspaceProvider`・`settingsProvider`・`chosenDeviceProvider`・`defaultDeviceNameProvider`・`practiceProvider`・`PracticeController.enter`・`SaveState`・`wordKey`・`errorText` を、定義したタスクと使うタスクで同じ名前にした。
