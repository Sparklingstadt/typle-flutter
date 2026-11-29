# Typle Flutter 版 計画1：リポジトリ・typle_core・練習欄の確かめ

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `typle-flutter` リポジトリを作り、TypleCore の規則を Dart の `typle_core` に移して Swift 版と同じテストを通し、Flutter の練習欄が iOS と Android で正しく動くかを確かめる。

**Architecture:** pub workspace に `packages/typle_core`（Flutter に依存しない Dart）と `app`（Flutter）を置く。typle_core は TypleCore のファイルと1対1に対応する Dart ファイルを持ち、Swift の XCTest を `package:test` に名前を揃えて移す。練習欄の判定の前処理（変換中かどうか、戻すかどうか）は Flutter に依存しない関数にして単体テストし、実機・シミュレーターでの確かめは手順書どおりに行う。

**Tech Stack:** Dart 3（pub workspace）、Flutter stable、`package:test`、`package:collection`、`package:timezone`（テストだけ）、GitHub Actions。

**Spec:** `docs/superpowers/specs/2026-11-29-flutter-app-design.md`（Task 1 で typle-flutter の同じ場所へ移す）

この計画は全4回の1つ目。続きは、計画2（骨組み・保存・練習・単語リスト・記録・ベスト・端末・一般）、計画3（ホーム・ツアー・CSV）、計画4（Handwriting・結合テスト・CI の仕上げ）。計画2は、この計画の Task 9 の結果を見てから書く。

## Global Constraints

- 置き場所：新しいリポジトリ `../typle-flutter`、GitHub は `Sparklingstadt/typle-flutter`（public）。typle-ipad・typle-r は変えない（この計画と設計書は typle-flutter に移し、typle-ipad の `docs/flutter-design` ブランチはマージしない）。
- 合わせる版：typle-r v2.71.0・typle-ipad v0.67.0 に固定。
- typle_core の依存は Dart の標準ライブラリと `collection` だけ（`timezone` は dev_dependencies のみ）。Flutter に依存しない。
- 文字はコードポイントで数える（`String.runes`）。`String.length` は Swift の `jsLength`（UTF-16）を使っている所だけで使う。
- 並べ替えは安定にする（Dart の `List.sort` は安定ではない）。
- JSON の読み書きは手書き（コード生成なし）。`"mode": null`・`"writing": null` は拒み、ない項目は書き出さない。キー名は Swift の `CodingKeys` と同じ（例：`input_type`）。
- 名前：Swift の公開名を lowerCamelCase のまま使う（`typeInput`・`listRanking` など）。Dart のファイル名は snake_case（`word_lists.dart`）。
- 版：`pubspec.yaml` の `version`。GitHub Release の自動作成は作らない。
- 出力・文書・コミットメッセージは日本語。コミットの末尾に `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`。

### Swift から Dart への型の読み替え（全タスク共通）

| Swift | Dart |
|---|---|
| `struct ...: Codable, Hashable` | 不変のクラス。`copyWith`・`toJson()`・`factory fromJson(Map<String, Object?>)`・`==`/`hashCode`（リストは `ListEquality`） |
| `Date` | `DateTime`（UTC で持つ） |
| `Calendar` 引数 | `DayCalendar`（Task 2）。既定は端末のローカル時刻 |
| `Locale` 引数 | なくす。名前の比較は `compareNames`（Task 2） |
| `Data` | `String`（JSON・CSV の本文）か `Uint8List`（ファイルの中身） |
| `throws TypleError` | `throw TypleError(key, values)`（`implements Exception`） |
| タプル | Dart の record（例：`({List<WordPack> packs, List<WordList> lists})`） |
| `enum Foo: String` | `enum Foo { a, b; final String value; }`（保存する文字列を `value` に持つ） |
| 既定引数 `official: officialPacks()` | 名前付き引数 `{List<OfficialPack>? official}`、null なら `officialPacks()` |

## Review Focus

1. **絵文字・サロゲートペア**（`👍`・`𠮷`）が1文字として判定・色分けされる。→ Task 4 にテストを足す。
2. **同点の記録の順番**が元の順のまま（33件以上でも）。Dart の `sort` は32件以下では挿入ソートで安定に見えるため、少ない件数のテストでは見逃す。→ Task 5 に100件のテストを足す。
3. **読めない・大きすぎる `workspace.json`** は例外になり、呼び出し側が上書きしない。→ Task 6 にテストを足す。
4. **時刻のない日付・ゾーンのない時刻・9桁の小数秒**が Web 版と同じに読める（日付だけは UTC、ゾーンなしはローカル）。→ Task 2 にテストを足す。
5. **Android の画面キーボードで英字が変換中のまま残る**と判定が始まらない。→ Task 9 の確かめの表に入れる。

---

### Task 1: リポジトリと pub workspace の準備

**Files:**
- Create: `../typle-flutter/pubspec.yaml`（workspace のルート。`workspace: [packages/typle_core, app]`）
- Create: `../typle-flutter/packages/typle_core/pubspec.yaml`、`lib/typle_core.dart`（公開する export をまとめる）、`test/smoke_test.dart`
- Create: `../typle-flutter/app/`（`flutter create --platforms=ios,android --org io.github.sparklingstadt --project-name typle app`）
- Create: `../typle-flutter/README.md`、`CLAUDE.md`、`.gitignore`、`analysis_options.yaml`
- Create: `../typle-flutter/.github/workflows/ci.yml`
- Move: この計画と設計書を `../typle-flutter/docs/superpowers/plans/`・`specs/` へ

**Interfaces:**
- Produces: `package:typle_core/typle_core.dart`（以後のタスクがここに export を足す）

- [ ] **Step 1:** `../typle-flutter` を作り `git init -b main`。上のファイルを作る。`typle_core` の `pubspec.yaml` は `resolution: workspace`、依存は `collection`、dev は `test`・`timezone`。`app/pubspec.yaml` も `resolution: workspace` にし、`typle_core: {path: ../packages/typle_core}` と `flutter_riverpod`・`go_router` を足す（使うのは計画2から）。
- [ ] **Step 2:** `test/smoke_test.dart` に `test('typle_core を読み込める', () => expect(1, 1));` を書き、`cd packages/typle_core && dart test` が PASS、`cd app && flutter test` が PASS、`flutter analyze` がエラーなし。
- [ ] **Step 3:** README に目的（学習）、構成、確認のコマンド（`dart test`・`flutter test`・`flutter analyze`・`TYPLE_R=../typle-r dart test`）を書く。CLAUDE.md に Global Constraints の要点と「出力は日本語」を書く。
- [ ] **Step 4:** `ci.yml`：PR と main への push で、`subosito/flutter-action`（stable）→ `flutter pub get` → `flutter analyze` → `dart test`（typle_core）→ `flutter test`（app）→ `flutter build apk --debug`（ubuntu）。iOS のビルド（`flutter build ios --simulator --no-codesign`、macos）は別のジョブ。
- [ ] **Step 5:** 設計書と計画を移し、`git add -A && git commit`（「typle-flutter の土台を作る」）。
- [ ] **Step 6:** **本人に確かめてから** `gh repo create Sparklingstadt/typle-flutter --public --source . --push` を実行する（公開されるため）。push 後に CI が通ることを `gh run watch` で確かめる。

### Task 2: モデル・JSON・日付・共通の道具

**Files:**
- Create: `packages/typle_core/lib/src/models.dart`（Models.swift）
- Create: `packages/typle_core/lib/src/support.dart`（`codePoints`・`stableSorted`・`compareNames`・`jsTrim`）
- Create: `packages/typle_core/lib/src/dates.dart`（Dates.swift と `DayCalendar`）
- Test: `packages/typle_core/test/models_test.dart`、`test/dates_test.dart`、`test/support/tokyo.dart`

**Interfaces:**
- Produces:
  - `class TypleError implements Exception { final String key; final Map<String, String> values; }`
  - `Word`、`PracticeDevice`、`StoredRecord`、`WordList`（`bool get isFollowed`）、`ListOrigin`、`WorkspaceDocument`。フィールド名は Swift と同じ
  - `String randomId()`（小文字の UUID v4。`dart:math` の `Random.secure`）
  - `List<String> codePoints(String s)`（コードポイントごとの文字列）
  - `List<T> stableSorted<T>(Iterable<T> items, int Function(T a, T b) compare)`
  - `int compareNames(String a, String b, {bool numeric = false})`：小文字にして比べ、同じなら元の文字列で比べる。`numeric` なら連続する数字を数として比べる（`list 2` < `list 10`）
  - `DateTime? parseDate(String value)`、`String isoString(DateTime date)`、`double timeOf(String value)`（ミリ秒、読めなければ 0）
  - `abstract class DayCalendar { DateTime startOfDay(DateTime instant); int weekday(DateTime instant); DateTime addDays(DateTime dayStart, int days); }`（`weekday` は月曜 1〜日曜 7、Dart の流儀）と `class LocalDayCalendar implements DayCalendar`（端末のローカル時刻）

- [ ] **Step 1: 失敗するテストを書く。** Swift の `testStoredForms`・`testRecallModeSurvivesLocalAndAccountRoundTrip`（ローカルの部分だけ）を `models_test.dart` に同じ名前で移す。加えて：

```dart
test('mode と writing の null は拒む', () {
  expect(() => StoredRecord.fromJson({'time': 1.0, 'date': '2026-01-01', 'mode': null}), throwsA(anything));
  expect(() => WordList.fromJson({...minimalList, 'writing': null}), throwsA(anything));
});
test('ない項目は書き出さない・input_type のキー名', () {
  final json = Word(display: 'ls', input: 'ls', inputType: 'command').toJson();
  expect(json['input_type'], 'command');
  expect(Word(display: 'a', input: 'a').toJson().containsKey('input_type'), isFalse);
});
test('stableSorted は100件の同点で元の順を保つ', () {
  final items = List.generate(100, (i) => (key: i % 2, order: i));
  final sorted = stableSorted(items, (a, b) => a.key.compareTo(b.key));
  expect(sorted.where((e) => e.key == 0).map((e) => e.order), List.generate(50, (i) => i * 2));
});
test('codePoints は絵文字とサロゲートペアを1文字にする', () {
  expect(codePoints('a👍𠮷'), ['a', '👍', '𠮷']);
});
```

  `dates_test.dart`（Review Focus 4）：`parseDate('2026-10-10')` は `2026-10-10T00:00:00Z`、`parseDate('2026-10-10T09:00')` はローカルの 9 時、`parseDate('2026-10-10T03:01:23.866446Z')` は `.866` まで、`parseDate('2026/1/2 3:04')` はローカル、`parseDate('2026-13-01')` は null、`isoString` は `2026-10-10T02:00:00.000Z` の形。`test/support/tokyo.dart` に `timezone` で作る `DayCalendar`（`tokyoCalendar`）を置く（Task 7 でも使う）。

- [ ] **Step 2:** `dart test test/models_test.dart test/dates_test.dart` → 型がないので FAIL。
- [ ] **Step 3:** 上の Interfaces どおりに実装する。`fromJson` の検証は Swift の `init(from:)` と同じ（必須項目がない・型が違う → 例外）。
- [ ] **Step 4:** 同じコマンドで PASS。
- [ ] **Step 5:** コミット（「モデル・日付・共通の道具を typle_core に移す」）。

### Task 3: typle-r からの写しと生成

**Files:**
- Create: `scripts/sync-from-typle-r.mjs`（Node。typle-ipad の `scripts/catalog.cjs` を取り込み、catalog を作る処理を流用）
- Create: `packages/typle_core/lib/src/resources/catalog.json`、`romaji.json`
- Create: `packages/typle_core/lib/src/resources/catalog_json.g.dart`、`romaji_json.g.dart`（`const String catalogJson = r'''...''';`）
- Create: `packages/typle_core/test/fixtures/writing/match.json`
- Test: `packages/typle_core/test/sync_test.dart`

**Interfaces:**
- Produces: `catalogJson`・`romajiJson`（`const String`、Task 4・6 が `jsonDecode` して使う）、`test/fixtures/writing/match.json`（Task 8）

- [ ] **Step 1:** `sync_test.dart`：環境変数 `TYPLE_R` がなければ `skip`。あれば、typle-r から作った catalog が `catalog.json` と同じ、`romaji.json` が typle-r の `src/lib/romajiTable.json` と同じ、`match.json` が `tests/fixtures/writing/match.json` と同じ、`.g.dart` の中身が `.json` と同じであることを確かめる（作り直しは Node のスクリプトを `Process.run` で呼ぶ）。
- [ ] **Step 2:** `TYPLE_R=../../../typle-r dart test test/sync_test.dart` → ファイルがないので FAIL。
- [ ] **Step 3:** スクリプトを書く：`node scripts/sync-from-typle-r.mjs ../typle-r` が上の4種類を書き出す。`.g.dart` は JSON に `'''` が含まれていたら止まる。
- [ ] **Step 4:** スクリプトを実行し、Step 2 のコマンドで PASS。`TYPLE_R` なしでは skip になることも確かめる。
- [ ] **Step 5:** コミット（「公式パック・ローマ字の表・手書きの fixture を typle-r v2.71.0 から写す」）。

### Task 4: 判定とローマ字入力

**Files:**
- Create: `packages/typle_core/lib/src/typing.dart`（Typing.swift）、`lib/src/romaji.dart`（Romaji.swift）
- Test: `test/typing_test.dart`、`test/romaji_test.dart`

**Interfaces:**
- Consumes: `Word`、`codePoints`、`romajiJson`
- Produces（Swift と同じ名前・意味。時刻はミリ秒の `double`）:
  - `class TypingSession`（`index`・`input`・`startedAt`・`finishedAt`・`attempts`・`mistakes`・`pausedAt`・`missed`・`pendingKana`・`romajiTyped`、`copyWith`）
  - `pauseSession`・`resumeSession`・`elapsedTime`、`class TypingOptions {ignoreAccents, ignoreCase}`、`latinBase`、`cyrillicLatin`、`cyrillicAlternatives`、`matchesCharacter(String typed, String target, {TypingOptions options})`
  - `TypingSession typeInput(TypingSession session, List<Word> words, String value, double now)`
  - `SessionResult sessionResult(TypingSession)`、`enum CharacterState`、`InputComparison compareInput({required String target, required String typed})`、`int? typingSpeed(TypingSession, double now)`
  - `romajiExamples`・`romajiSyllabicN`・`romajiSmallTsu`、`romajiSpellings`、`KanaCandidate`、`kanaCandidates`、`KanaStep`、`feedKana(List<String> chars, int position, {required String pending, required String key})`、`isRomajiTarget`、`RomajiGuide`、`romajiGuide(String target, {required int position, required String typed, required String pending})`

- [ ] **Step 1: 失敗するテストを書く。** `TypleCoreTests.swift` の `testMistakesRequireCorrectionAndFinishOnce`・`testEmptyListsAndUnicode`・`testCompareInput`・`testTypingSpeed` を `typing_test.dart` に、`RomajiTests.swift` の全テストを `romaji_test.dart` に、名前と例の値をそのまま移す。加えて（Review Focus 1）：

```dart
test('絵文字の単語を1文字ずつ判定する', () {
  final words = [Word(display: '👍𠮷', input: '👍𠮷')];
  var s = typeInput(TypingSession(), words, '👍', 0);
  expect(s.mistakes, 0);
  final c = compareInput(target: '👍𠮷', typed: '👍x');
  expect(c.characters, ['👍', '𠮷']);
  expect(c.states, [CharacterState.correct, CharacterState.wrong]);
});
```

  （`CharacterState` のケース名は Swift の名前に合わせ、テストもそれに揃える。）
- [ ] **Step 2:** `dart test test/typing_test.dart test/romaji_test.dart` → FAIL。
- [ ] **Step 3:** Typing.swift・Romaji.swift と同じ規則で実装する。`decomposedStringWithCanonicalMapping` は Dart に標準がないので、`latinBase` はラテン文字の範囲（Swift の `latinRanges`）の合成済み文字から基底文字への対応表を `typing.dart` に持って代える（Swift の各テストで確かめる）。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「判定とローマ字入力を typle_core に移す」）。

### Task 5: 記録・ベスト・順位・端末

**Files:**
- Create: `lib/src/records.dart`（Records.swift）、`lib/src/rankings.dart`（Rankings.swift）、`lib/src/devices.dart`（Devices.swift）
- Test: `test/records_test.dart`、`test/rankings_test.dart`、`test/devices_test.dart`

**Interfaces:**
- Consumes: Task 2・4 の型、`stableSorted`、`compareNames`、`timeOf`、`DayCalendar`
- Produces（Swift と同じ名前）: `PracticeMode`、`recordMode`、`recordsOfMode`、`makeRecord`、`addRecord`、`RankOrder`、`rankRecords`、`bestRecords`、`RunComparison`、`compareRun`、`comparableRecords`、`listBest`、`removeRecord`、`RecordRow`、`recordRows`、`noDevice`、`matchesDevice`、`filterRows`、`DeviceOption`、`deviceOptions`、`RecordDay`、`groupByDay(List<RecordRow>, {DayCalendar? calendar})`、`TimeUnit`、`recordTimeParts`、`secondsPerWord`、`formatAccuracy`；`rankingTop`、`improvedDays`、`ListRanking`、`listRanking`、`ListSort`、`sortRankings(List<ListRanking>, {required ListSort sort})`、`RankingStats`、`rankingStats`；`maxDevices` などの定数、`defaultDeviceId`、`defaultDevice`、`chosenDevice`、`deviceExists`、`isDevice`、`decodeDevices`、`DeviceField`、`DeviceProblem`、`deviceProblem`、`saveDevice`、`DeviceUsage`、`deviceUsage`

- [ ] **Step 1: 失敗するテストを書く。** `testRecordOrderingAndDeletion`・`testMakeAndAddRecordOnce`・`testBestComparesCurrentWordCount`・`testTimePartsAndAccuracy`・`testDeviceOptionsPutRecordsWithoutDeviceLast`・`testRecallRecordsAreLeftOutOfBestsAndRankings`・`testDeviceProblems`、`CompareRunTests.swift`・`PracticeModeTests.swift` の全テストを移す。加えて（Review Focus 2）：

```dart
test('同じ正確率・時間の記録100件は保存の順のまま並ぶ', () {
  final records = List.generate(100, (i) => StoredRecord(id: 'r$i', time: 10, date: '2026-01-01', accuracy: 100, mistakes: 0, wordCount: 3));
  expect(rankRecords(records).map((r) => r.id), records.map((r) => r.id));
});
```

- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** 実装する。並べ替えはすべて `stableSorted`、名前順は `compareNames`。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「記録・ベスト・順位・端末を typle_core に移す」）。

### Task 6: 単語リスト・ファイル・保存の形・公式パック・ツアー

**Files:**
- Create: `lib/src/word_lists.dart`、`word_draft.dart`、`word_files.dart`、`workspace.dart`、`packs.dart`、`sample_lists.dart`、`welcome.dart`
- Test: `test/word_lists_test.dart`、`word_draft_test.dart`、`word_files_test.dart`、`workspace_test.dart`、`packs_test.dart`、`welcome_test.dart`

**Interfaces:**
- Consumes: Task 2〜5、`catalogJson`
- Produces（Swift と同じ名前）: WordLists.swift の定数と `normalizeLabels`・`validateList`・`validateLists`・`saveList`・`ListOverview`・`ListOrder`・`listOverviews`・`sortOverviews(List<ListOverview>, {required ListOrder order})`・`matchesQuery`・`matchesName`・`deleteList`・`currentRecordCount`・`copyName`・`duplicateList`；`DraftProblem<K>`・`draftProblems`；`maxImportBytes`・`WordFileFormat`（`static WordFileFormat? fromFileName(String)`）・`wordFilename`・`parseWordData(Uint8List, WordFileFormat)`・`parseWordFile(String, WordFileFormat)`・`encodeWordCsv`；`initialLists`・`WorkspaceFile`・`maxWorkspaceBytes`・`decodeWorkspaceFile(String json, {required String accountId})`・`encodeWorkspaceFile(WorkspaceFile) → String`；`JSONValue` は Dart の `Object?` で代え、`WordPack`・`OfficialPack`・`officialPacks()`・`followOfficial`・`startingLibrary`・`libraryToSave`；`sampleDevice`・`sampleLists`；Welcome.swift の全公開名（`interestOptions`・`welcomePackIds`・`starterCatalogIds`・`shouldWelcome` など）

- [ ] **Step 1: 失敗するテストを書く。** `testValidationAndSave`・`testCopyNames`・`testCategoryAndTags`・`testGroupAndLevels`・`testWorkspaceFileRoundTrip`・`testOfficialAndInitialLists`・`testCsvFeatures`・`testInvalidFilesFail`・`testCsvRoundTripKeepsWhitespace`・`testFollowedPacksTakeTheirWordsFromTheCatalog`・`testCopiesBeforeV0_98AreRemoved`・`testFollowedListsAreNotChanged`・`testNewListsGetAPackOfTheirOwn`・`testListsWithoutPacks`・`testFit`、`ListSearchTests`・`WordDraftTests`・`WordFilenameTests`・`WelcomeTests` を移す。`testAccountWorkspace` は移さない（AccountWorkspace は範囲外）。加えて（Review Focus 3）：

```dart
test('壊れた JSON と 1 MiB を超える workspace は例外', () {
  expect(() => decodeWorkspaceFile('{', accountId: 'flutter:local'), throwsA(anything));
  final big = encodeWorkspaceFile(WorkspaceFile(accountId: 'flutter:local', revision: 1,
      document: WorkspaceDocument(lists: [hugeList], devices: const [])));
  expect(utf8.encode(big).length, greaterThan(maxWorkspaceBytes));
  expect(() => decodeWorkspaceFile(big, accountId: 'flutter:local'), throwsA(isA<TypleError>()));
});
```

  （`hugeList` は `display` に1000文字の単語を1000個持つリスト。Swift で大きさの上限を見ている場所と同じ所で拒むこと。encode 側で拒むなら、テストもそちらに合わせる。）
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** 実装する。端末の `accountId` は `flutter:local`（Swift の `ipad:local` に当たる）。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「単語リスト・CSV・保存の形・公式パック・ツアーの規則を移す」）。

### Task 7: ホームの集計

**Files:**
- Create: `lib/src/dashboard.dart`（Dashboard.swift）
- Test: `test/dashboard_test.dart`

**Interfaces:**
- Consumes: Task 2・5、`test/support/tokyo.dart`
- Produces: `staleDays`、`lowAccuracy`、`startOfWeek(DateTime, {DayCalendar? calendar})`（月曜はじまり）、`Change`、`DashboardSummary`（`accuracy` は `({double recent, int recentCount, Change? change})?`）、`summarize(List<WordList>, {DateTime? now, DayCalendar? calendar})`、`NextListReason`、`NextList`、`nextLists(..., {int limit = 3})`、`TrendPoint`、`Trend`、`ListTrend`、`listTrends`、`Scale`、`speedScale`、`accuracyScale`、`durationParts`、`DayKind`、`dayKind`

- [ ] **Step 1:** `DashboardTests.swift` の全テストを移す。`calendar(timeZone: "Asia/Tokyo")` は `tokyoCalendar` に置き換える。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** 実装する。日・週の境目はすべて `DayCalendar` を通す。
- [ ] **Step 4:** PASS。
- [ ] **Step 5:** コミット（「ホームの集計を移す」）。

### Task 8: 手書きの照合

**Files:**
- Create: `lib/src/writing.dart`（Writing.swift）
- Test: `test/writing_test.dart`、`test/writing_data_test.dart`

**Interfaces:**
- Consumes: Task 4・5、`test/fixtures/writing/match.json`
- Produces: `WritingLanguage`（`en, ja, zhHans('zh-Hans'), zhHant('zh-Hant'), ko, fr, de, es, ru, cs`、`value` が保存の文字列）、`WritingMark`、`normalizeWriting`、`matchesWriting`、`startWriting`、`judgeWriting`、`skipWord`、`practiceMode(WordList?, {required bool writing})`、`writingCandidates(List<List<String>> lines)`、`RecognitionToken`

- [ ] **Step 1:** `WritingTests.swift`・`WritingDataTests.swift` の全テストを移す。fixture は `File('test/fixtures/writing/match.json')` で読む。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** 実装する。
- [ ] **Step 4:** `dart test`（全部）が PASS。
- [ ] **Step 5:** コミット（「手書きの照合を移す」）。ここで typle_core の移植が終わる。

### Task 9: 練習欄の確かめ（iOS・Android）

**Files:**
- Create: `app/lib/practice/input_gate.dart`（Flutter に依存しない判断。`TextEditingValue` の代わりに `({String text, int composingStart, int composingEnd})` を受ける）
- Create: `app/lib/practice/practice_field.dart`（`TextField` を包むウィジェット）
- Create: `app/lib/main.dart`（この確かめのための最小の画面：英語・日本語・かなの3つの見本リストを切り替えて練習し、`typeInput` の結果を出す。計画2で作り直す）
- Test: `app/test/input_gate_test.dart`、`app/test/practice_field_test.dart`

**Interfaces:**
- Consumes: `typeInput`・`feedKana`・`isRomajiTarget`・`TypingSession`
- Produces（計画2がそのまま使う）:
  - `sealed class GateAction`：`Judge(String committed)`（判定に渡す）・`Wait()`（変換中なので何もしない）・`Reject()`（貼り付けなど、2文字以上の一度の増加。判定済みの入力に戻す）
  - `GateAction gate({required String judged, required String text, required bool composing, required bool wasComposing})`（`wasComposing` は直前の値が変換中だったか。PracticeField が覚えて渡す）
  - `class PracticeField extends StatefulWidget`（`judged`・`onCommit(String)`・`onEscape()`・`onReturn()?`・`onComposingChange(bool)`・`keyboardType`）。判定のあと `judged` が変わらなくても controller を `judged` に戻す（変換中は戻さない）

- [ ] **Step 1: 失敗するテストを書く。**

```dart
test('変換中は待つ', () => expect(gate(judged: 'ab', text: 'abか', composing: true, wasComposing: true), isA<Wait>()));
test('確定した1文字は判定に渡す', () {
  final a = gate(judged: 'ab', text: 'abc', composing: false, wasComposing: false);
  expect((a as Judge).committed, 'abc');
});
test('変換の確定で複数文字が一度に増えても判定に渡す', () {
  expect(gate(judged: '', text: '漢字', composing: false, wasComposing: true), isA<Judge>());
});
test('変換を経ずに2文字以上増えたら拒む', () {
  expect(gate(judged: 'a', text: 'abcdef', composing: false, wasComposing: false), isA<Reject>());
});
test('削除は判定に渡す', () => expect(gate(judged: 'abc', text: 'ab', composing: false, wasComposing: false), isA<Judge>()));
```

 `practice_field_test.dart`：`WidgetTester` で `enterText` を使い、Esc で `onEscape`、`judged` を変えないコミットで欄が `judged` に戻ること、`autocorrect`・`enableSuggestions` が false であることを確かめる。
- [ ] **Step 2:** `cd app && flutter test` → FAIL。
- [ ] **Step 3:** 実装する。設計書の「練習欄」どおり：`autocorrect: false`・`enableSuggestions: false`・`smartDashesType: SmartDashesType.disabled`・`smartQuotesType: SmartQuotesType.disabled`・`textCapitalization: TextCapitalization.none`・`contextMenuBuilder` で空・`enableInteractiveSelection: false`。Esc・Return は `CallbackShortcuts`。
- [ ] **Step 4:** `flutter test` が PASS。
- [ ] **Step 5: 実機・シミュレーターで確かめる。** iOS シミュレーター（iPad と iPhone）と Android エミュレーター（Gboard、スマホとタブレット）で `flutter run` し、次の表を埋める。

| 確かめること | iOS 画面キーボード | iOS ハードウェアキーボード | Android Gboard | Android ハードウェアキーボード |
|---|---|---|---|---|
| 英語リスト：1文字ごとに判定が進む | | | | |
| 英語リスト：間違いがミスに数えられ欄が戻る | | | | |
| 日本語リスト（日本語入力）：変換中は判定せず、確定で進む | | | | |
| かなリスト（ローマ字）：`shi`・`si` でし、途中のキーは欄に入らない | | | | |
| Esc でやり直し | — | | — | |
| 貼り付けできない | | | | |

  **Android Gboard で英語リストの判定が始まらないとき**（Review Focus 5）：`keyboardType` を `TextInputType.visiblePassword` にして試す。直れば、`isRomajiTarget` と単語の中身からかなを含まないリストを判定し、そのときだけ `visiblePassword` にする関数 `TextInputType practiceKeyboard(List<Word> words)` を `app/lib/platform/keyboard.dart` に作り、テストを足す。それでも直らなければ、ここで止めて本人に相談する（設計書の決定）。
- [ ] **Step 6:** 表と、取った手を設計書の「練習欄」に書き足す。
- [ ] **Step 7:** コミット（「練習欄を iOS と Android で確かめる」）し、push して CI が通ることを確かめる。

---

## 自分での確かめ（書いたあとに行ったもの）

- 設計書の範囲のうち、この計画で扱うのは「構成」「typle_core」「テスト」「練習欄」「進める順番の1・2」と「確認と CI」の一部。残り（画面・保存・Handwriting・結合テスト）は計画2〜4。
- 名前の揃え：`gate`・`GateAction`・`PracticeField`・`DayCalendar`・`tokyoCalendar`・`compareNames`・`stableSorted`・`codePoints` を、定義したタスクと使うタスクで同じ名前にした。
