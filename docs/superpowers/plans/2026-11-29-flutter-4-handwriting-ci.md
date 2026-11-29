# Typle Flutter 版 計画4：Handwriting・結合テスト・CI

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 手書きの印のあるリストを Handwriting で練習できるようにする。書き方は2つで、画面に書いて ML Kit で読み取るか、OS の手書き入力で欄に書く。あわせて、ツアーからローマ字の練習までの結合テストと、Android エミュレーターで結合テストを流す CI を足し、iPad 版と同等の範囲を仕上げる。

**Architecture:**
- 判定・飛ばす・記録の規則は typle_core の `judgeWriting`・`skipWord`・`startWriting`・`pauseSession`・`writingCandidates`・`practiceMode`・`makeRecord(mode:)` を呼ぶだけにする。
- 認識は `app/lib/platform/handwriting_recognizer.dart` の差し替えられる口にまとめる。本物は `google_mlkit_digital_ink_recognition`、テストは偽物を使う。
- 練習の状態は既存の `PracticeController` に Handwriting の操作を足して持つ（Swift 版の `PracticeModel` と同じ分け方）。
- 画面は Swift 版の `WritingPracticeView`・`WritingCanvas`・`PracticeModeBar` を手本にする。

**Tech Stack:** Flutter 3.47.9、flutter_riverpod 3、go_router 18、google_mlkit_digital_ink_recognition、integration_test、GitHub Actions（reactivecircus/android-emulator-runner）。

**Spec:** `docs/superpowers/specs/2026-11-29-flutter-app-design.md`（「Handwriting」「確認と CI」「OS ごとの違いを置く場所」）

全4回の最後。ブランチは `feat/handwriting`（`feat/home` から切る。PR #4 がマージされたら main に付け替える）。

## Global Constraints

- 計画2・3の Global Constraints（`docs/superpowers/plans/2026-11-29-flutter-2-screens.md`・`-3-home-tour-csv.md`）はすべてそのまま有効。とくに次のもの。
  - 規則は typle_core に置き、画面に規則を書かない。Riverpod はコード生成なし。
  - `Platform.isIOS` を画面に書かない。時刻はミリ秒の `double`。
  - 文言は `scripts/strings-to-arb.mjs` で作り、Swift にない文は `scripts/l10n-overrides.json` の `additions` に ja・en とも入れる。生成した `.arb` は手で直さない。英語で数を含む文は ICU plural にする。
- 動きの手本は Swift 版：
  - `Shared/Practice/WritingPracticeView.swift`・`WritingCanvas.swift`・`WritingRecognizer.swift`・`WritingChoice.swift`
  - `PracticeModel.swift` の Handwriting の部分
  - `PracticeHeader.swift` の `PracticeModeBar`
  - `PracticeView.swift` の `requestWriting`・`choose`・`syncMode`、`ListPickerSheet.swift` の `writing`
  - 結合テストは `TypleUITests/WelcomeTourTests.swift`
- 書いてから黙って読み取るまでの待ちは **0.8 秒**（`Duration(milliseconds: 800)`）。読み取りは合ったときだけ次へ進め、合わないときは何も数えない。合わないことを数えるのは、判定（ボタン・Return）で何か読めたときだけ。
- 端末の選び：`shared_preferences` の `writingMode`（値が `"writing"` のときだけ書き、タイピングに戻したら消す）と `writingMethod`（`"canvas"` か `"system"`。既定は `canvas`）。キー名は Swift 版と同じ。
- ML Kit の言語タグ：
  - `en`→`en`、`ja`→`ja`、`zhHans`→`zh-Hani-CN`、`zhHant`→`zh-Hani-TW`、`ko`→`ko`
  - `fr`→`fr`、`de`→`de`、`es`→`es`、`ru`→`ru`、`cs`→`cs`
  - 対応表は app 側（`platform/`）に置き、typle_core には入れない。
- ML Kit の認識の設定：候補は ML Kit が返す順（よい順）に並べ、`writingCandidates([[...]])` を通す。書く範囲（`WritingArea`）には欄の幅と高さを渡す。前の文脈（preContext）は渡さない（Swift 版が語の補正を切っているのと同じ考え方）。
- 認識の口が使えない（モデルを入れられない・その言語を読めない）ときは、「画面に書く」を出さず、「OS の手書き入力」だけにする。そのとき `practice.writing.unsupported` に相当する文を出す。
- 新しい依存は `google_mlkit_digital_ink_recognition` と `integration_test`（SDK）。作る時点の stable に合う版にする。
- コミットは日本語で書き、末尾に `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` を付ける。

## Review Focus

1. **古い読み取りの結果が、新しい語や書き足した線に当たる。** 読み取りの途中で書き足す・消す・飛ばす・やり直す・次の語に進むと、`RecognitionToken` が変わり、遅れて届いた結果は捨てる。→ Task 5 にテストを足す。
2. **判定ボタンを2回押す、または Return を押し続ける。** 同じ線を2回読んで、ミスを2回数えない（Swift 版の `checking`）。→ Task 5 にテストを足す。
3. **モデルのダウンロードに失敗する、またはオフライン。** 落ちずに「OS の手書き入力」だけになり、理由が出る。あとで成功すれば「画面に書く」に戻せる。→ Task 5 にテストを足す。
4. **Handwriting を選んだまま、印のないリストに切り替える。** タイピングで始まる。印のあるリストに戻ると Handwriting で始まる（`practiceMode`）。練習中に方法を変えると、中断の確認が出る。→ Task 6 にテストを足す。
5. **Handwriting の練習中にアプリが裏に回る、または欄からフォーカスが外れる。** 時計が止まり、戻って書き始めると続きから測る。記録の時間に裏にいた時間が入らない。→ Task 3・Task 6 にテストを足す。

---

### Task 1: ML Kit を入れて、両 OS でビルドできるか確かめる（関門）

**Files:**
- Modify: `app/pubspec.yaml`、必要なら `app/ios/Podfile`（自動で作られる）・`app/ios/Runner.xcodeproj`（最低の iOS の版）・`app/android/app/build.gradle.kts`（`minSdk`）
- Create: `app/lib/platform/handwriting_recognizer.dart`
- Test: `app/test/platform/handwriting_recognizer_test.dart`

**Interfaces:**
- Produces:
  - `class InkPoint { final double x; final double y; final int t; const InkPoint(this.x, this.y, this.t); }`（`t` はミリ秒の時刻）
  - `class InkStroke { final List<InkPoint> points; const InkStroke(this.points); }`
  - `String mlKitLanguageTag(WritingLanguage language)`（上の対応表）
  - `abstract interface class HandwritingRecognizer`。メソッドは次の3つ。
    - `Future<bool> isModelReady(WritingLanguage language)`
    - `Future<void> prepareModel(WritingLanguage language)`：失敗したら `TypleError('writingModelUnavailable')` を投げる。
    - `Future<List<String>> recognize(List<InkStroke> strokes, {required WritingLanguage language, required Size area})`：よい順の候補を、`writingCandidates` を通した形で返す。何も読めないときと失敗したときは `[]` を返す。
  - `final handwritingRecognizerProvider = Provider<HandwritingRecognizer>((ref) => MlKitHandwritingRecognizer())`
  - `class MlKitHandwritingRecognizer implements HandwritingRecognizer`
    - 言語ごとの `DigitalInkRecognizer` を持ち回して使い、`dispose` で閉じる。
    - モデルは `DigitalInkRecognizerModelManager` で確かめて入れる。`isWifiRequired: false`。

- [ ] **Step 1:** `flutter pub add google_mlkit_digital_ink_recognition`（`app/` で）。`cd app && flutter build apk --debug` と `flutter build ios --simulator --no-codesign` を流す。
  - **iOS シミュレーター向けのビルドが ML Kit のせいで通らないときは、ここで止めて、コントローラーに BLOCKED で返す。** 実際の出力を報告に入れる。たとえば arm64 のシミュレーターに対応していない、最低の iOS の版が足りないなど。
  - 最低の版を上げるだけで通るなら、上げて続けてよい（iOS の `IPHONEOS_DEPLOYMENT_TARGET`、Android の `minSdk`）。上げた値を報告に書く。
- [ ] **Step 2:** テスト。
  - `mlKitLanguageTag` が `WritingLanguage.values` のすべてに、Global Constraints の表のとおりの値を返す。
  - `handwritingRecognizerProvider` を偽物に差し替えられる（`ProviderContainer(overrides: [...])` で読める）。
- [ ] **Step 3:** FAIL を確かめる → 実装 → PASS。`MlKitHandwritingRecognizer` の中身は単体テストにしない（プラグインに依存するため）。`Ink`・`Stroke`・`StrokePoint` への写しは、小さな純関数 `Ink toMlKitInk(List<InkStroke>)` にしてテストする。
- [ ] **Step 4:** `flutter test`・`flutter analyze`・format の確認が通る。
- [ ] **Step 5:** コミットする（「手書き認識に ML Kit を入れ、認識の口を platform に置く」）。

### Task 2: Handwriting と書き方の選びを覚える

**Files:**
- Modify: `app/lib/storage/settings_store.dart`、`app/lib/state/providers.dart`（`Settings`・`SettingsNotifier`）
- Test: `app/test/storage/settings_store_test.dart`、`app/test/state/settings_test.dart`（既存に足す）

**Interfaces:**
- Produces:
  - `enum WritingMethod { canvas, system }`（`app/lib/state/providers.dart`。値の名前がそのまま保存の文字列）
  - `Settings.writing`（`bool`）と `Settings.writingMethod`（`WritingMethod`）
  - `SettingsNotifier.setWriting(bool)` と `SettingsNotifier.setWritingMethod(WritingMethod)`
  - `SettingsStore.writing`、`setWriting`、`writingMethod`、`setWritingMethod`

- [ ] **Step 1:** テスト。
  - 何も保存していなければ `writing == false`、`writingMethod == canvas`。
  - `setWriting(true)` で `writingMode` に `"writing"` が入る。`setWriting(false)` でキーが消える（`""` や `"typing"` を書かない）。
  - `setWritingMethod(system)` で `writingMethod` に `"system"` が入る。知らない値が入っていたら `canvas` として読む。
- [ ] **Step 2:** FAIL → 実装 → PASS。
- [ ] **Step 3:** コミットする（「Handwriting と書き方の選びを端末に覚える」）。

### Task 3: 練習の状態に Handwriting を足す

**Files:**
- Modify: `app/lib/practice/practice_controller.dart`
- Test: `app/test/practice/practice_controller_writing_test.dart`

**Interfaces:**
- Consumes: typle_core の `startWriting`、`judgeWriting`、`skipWord`、`pauseSession`、`normalizeWriting`、`makeRecord(mode:)`
- Produces:
  - `PracticeState` に足すもの：
    - `mode`（`PracticeMode`。既定は `normal`）
    - `language`（`WritingLanguage`。既定は `en`）
    - `writingFeedback`（`WritingFeedback?`）
  - `sealed class WritingFeedback`。`WritingRead(String text)` と `WritingUnreadable()` の2つ。どちらも値で比べる。
  - `PracticeController` を変える・足すもの：
    - `select` と `restart` に名前つきの引数 `{PracticeMode mode = PracticeMode.normal, WritingLanguage? language}` を足す。今の呼び出しはそのまま動く。
    - `void beginWriting({required double now})`
    - `void judgeWritten(List<String> candidates, {required WordList list, required bool explicit, required double now})`
    - `void skip({required WordList list, required double now})`
    - `void pause({required double now})`
  - `practiceRunKey`：`PracticeState` の `restartCount` を、`RecognitionToken` の `run` に使う。

- [ ] **Step 1:** テストを書く（`ProviderContainer` に `MemoryWorkspaceRepository` を入れて使う）。
  - **始まり：** `beginWriting` で時計が動き、そのとき選んでいた端末が記録に入る。`mode != writing` のとき、記録があるとき、終わったあとは何もしない（`judgeWritten`・`skip` も同じ）。
  - **黙った読み取り：** 合わない候補で `explicit: false` なら、session も feedback も変わらない。
  - **判定で合わない：** `explicit: true` で合わないときは `mistakes` が1増える。feedback は、最初の空でない候補の `WritingRead('...')`。候補がすべて空、または `[]` なら session は変わらず、feedback は `WritingUnreadable()`。
  - **合ったとき：** 次の語に進み、feedback が消える。最後の語なら `mode: writing` の記録を作って保存する（`workspaceProvider` の記録に `"mode": "writing"` が入る）。
  - **飛ばす：** `skip` でミスが1つ増え、次の語に進む。最後の語なら記録になる。
  - **止める（Review Focus 5）：** `pause` のあと、時間をおいて `beginWriting` すると、止めていた間は経過に入らない。`pauseSession`・`resumeSession` の規則どおり。
  - **やり直し：** `restart(mode: writing, language: ja)` で `language` が `ja` になり、feedback が消え、`restartCount` が増える。
- [ ] **Step 2:** FAIL → 実装 → PASS。今ある `enter` の流れ（タイピング）のテストがすべて通ったままであること。
- [ ] **Step 3:** コミットする（「練習の状態に Handwriting の判定・飛ばす・一時停止を足す」）。

### Task 4: 手書きの欄（キャンバス）

**Files:**
- Create: `app/lib/practice/widgets/writing_canvas.dart`
- Test: `app/test/practice/writing_canvas_test.dart`

**Interfaces:**
- Consumes: Task 1 の `InkStroke`・`InkPoint`
- Produces: `class WritingCanvas extends StatelessWidget`
  - 引数は `{required List<InkStroke> strokes, required ValueChanged<InkPoint> onStrokeStart, required ValueChanged<InkPoint> onStrokeUpdate, required VoidCallback onStrokeEnd, bool error = false, required int Function() clock}`。
  - 線の持ち主は親。欄は点を知らせるだけにする。
  - `clock` はミリ秒の時刻を返す。テストでは固定の値を返すものに差し替える。

- [ ] **Step 1:** テストを書く。
  - `Listener` の上でなぞると、`onStrokeStart` が1回、`onStrokeUpdate` が動いた回数だけ、`onStrokeEnd` が1回呼ばれる。点は欄の中の座標で、時刻は `clock` から取る。
  - 触って離しただけでも、`onStrokeStart` と `onStrokeEnd` が呼ばれる。描くと点になる（Swift 版の「タップは点を残す」と同じ）。
  - `Semantics` のラベルは `practice.writing.canvasLabel`。
- [ ] **Step 2:** FAIL → 実装 → PASS。
  - `Listener` と `CustomPaint` で作る。線の太さは 4、端と継ぎ目は丸くする。
  - 高さ 75% の位置に、ノートの罫線のような破線を引く。
  - `error` のときは枠を `destructive` の色にする。指・ペン・マウスのどれでも描ける。
  - 欄の中では、ドラッグでページがスクロールしないようにする。
- [ ] **Step 3:** コミットする（「手書きの欄を作る」）。

### Task 5: Handwriting の練習の欄（読み取り・判定・飛ばす・モデル）

**Files:**
- Create: `app/lib/practice/widgets/writing_practice.dart`、`app/lib/practice/widgets/writing_field.dart`
- Modify: `scripts/l10n-overrides.json`（Swift にない文）
- Test: `app/test/practice/writing_practice_test.dart`

**Interfaces:**
- Consumes:
  - Task 1 の `handwritingRecognizerProvider` と `HandwritingRecognizer`
  - Task 2 の `WritingMethod`
  - Task 3 の `PracticeController` の `beginWriting`・`judgeWritten`・`skip`・`pause`
  - Task 4 の `WritingCanvas`
  - typle_core の `RecognitionToken`
- Produces:
  - `class WritingPractice extends ConsumerStatefulWidget`。引数は `{required WordList list, required WritingMethod method, required VoidCallback onRestart, required ValueChanged<bool> onFocusChange, required ValueChanged<bool> onCanvasUnavailable}`。`onCanvasUnavailable(true)` はモデルを入れられず「OS の手書き入力」に替えたとき、`(false)` は再試行で入れられたときに呼ぶ。
  - `class WritingField extends StatefulWidget`：OS の手書き入力の欄。引数は `{required Object wordKey, required ValueChanged<String> onChanged, required ValueChanged<String> onSubmitted, required ValueChanged<bool> onComposingChange, required VoidCallback onEscape, FocusNode? focusNode}`。
  - `final writingModelProvider = FutureProvider.family<bool, WritingLanguage>((ref, language) => ref.read(handwritingRecognizerProvider).isModelReady(language))`。モデルを入れたら `ref.invalidate` で読み直す。

- [ ] **Step 1:** テストを書く。偽の認識器を使い、結果を返すタイミングをテストから `Completer` で決める。時間は `tester.pump(Duration)` で進める。
  - **見本の語：** 注釈と表示がそのまま出る。Semantics は `practice.writing.copyThis`。
  - **黙った読み取り：** 線を引いて離し、0.8 秒たつと `recognize` が1回呼ばれる。合う候補なら次の語に進み、線が消える。0.8 秒より前に書き足すと、待ちはやり直しになる。
  - **古い結果（Review Focus 1）：** 読み取りの途中で、書き足す・1画戻す・消す・飛ばす・やり直すのどれかをすると、そのあと届いた合う候補では進まない。
  - **判定（Review Focus 2）：**
    - 「判定」ボタンと、キャンバスのときの Return で、すぐ読み取る。合わなければ「「x」と読めました」が出て、ミスが1つ増える。何も読めなければ「読み取れませんでした」が出る。
    - 同じ線のまま判定を2回押しても、`recognize` もミスも1回だけ。
    - 線がないときの判定は、`judgeWritten([], explicit: true)` を呼ぶ（feedback は「読み取れませんでした」）。
  - **ボタン：** 「1画戻す」「消す」は線がないと押せない。「飛ばす」で次の語に進み、ミスが1つ増える。
  - **モデル（Review Focus 3）：**
    - `isModelReady == false` なら、キャンバスの代わりに「モデルをダウンロード」の案内とボタンが出る。押すと進み具合（ML Kit が進み具合を返さないので、終わりのない進み表示）が出る。成功したらキャンバスに替わる。
    - `prepareModel` が `TypleError` を投げたら、理由が出て、欄は「OS の手書き入力」に替わる。再試行のボタンを押して成功すれば、キャンバスに戻る。
  - **OS の手書き入力（`method == system`）：**
    - 欄の文字が変わるたび、変換中でなければ黙って判定する（`explicit: false`）。Return で判定する（`explicit: true`）。
    - 変換中の Return と Esc は入力方式に渡す。変換中でない Esc は `onRestart` を呼ぶ。
    - 次の語に進むと欄が空になる。
    - 欄は `stylusHandwritingEnabled: true` にする。iPad のスクリブルと Android のペン入力のため。
- [ ] **Step 2:** FAIL を確かめる。
- [ ] **Step 3:** 実装する。
  - Swift 版の `WritingPracticeView` と同じ形にする：`strokes`・`generation`・`reading`（`Timer`）・`strokeEnded`・`checking`（`RecognitionToken?`）。
  - 黙った読み取りは、最後の線を書き終えた時刻で判定する（`now: strokeEnded`）。判定は押した時刻で判定する。
  - `dispose` でタイマーを止める。
  - Swift にない文は `l10n-overrides.json` に ja・en で足す：モデルのダウンロードの案内・ボタン・進み中・失敗・再試行。
- [ ] **Step 4:** PASS。`flutter analyze`・format が通る。
- [ ] **Step 5:** コミットする（「Handwriting の練習の欄を作る（読み取り・判定・飛ばす・モデルのダウンロード）」）。

### Task 6: 練習の画面に Handwriting をつなぐ

**Files:**
- Modify:
  - `app/lib/practice/practice_page.dart`
  - `app/lib/practice/widgets/practice_header.dart`（方法の切り替え。Swift 版の `PracticeModeBar`）
  - `app/lib/practice/widgets/list_picker_sheet.dart`（`writing` を渡し、印のあるリストは Handwriting のベストを見せる）
  - `app/lib/practice/widgets/practice_result.dart` と `best_records.dart`（その回の方法の記録と比べる）
  - `app/lib/practice/widgets/live_stats.dart`（Handwriting では打鍵の速さではなく、語の数と時間を出す。Swift 版の `LiveStatsView` を見て合わせる）
- Test: `app/test/practice/practice_page_writing_test.dart`

**Interfaces:**
- Consumes: Task 2・3・5 のすべて、`practiceMode(list, writing:)`
- Produces: なし（画面の結線）

- [ ] **Step 1:** テストを書く。
  - **切り替えの表示：** 手書きの印のあるリストでは「タイピング／Handwriting」の切り替えが出る。印のないリストでは出ない。Handwriting を選ぶと、書き方「画面に書く／OS の手書き入力」が出る。Task 5 でモデルを入れられず「OS の手書き入力」に替わったときは、書き方の切り替えも「OS の手書き入力」だけになり、理由の文が出る。
  - **練習中の切り替え：** 練習中に方法や書き方を変えると、`practice.modeSwitch.description` の確認が出る。「中断して切り替える」で新しい方法で始まり、「練習を続ける」で何も変わらない。練習中でなければ、確認なしで切り替わる。
  - **リストを替えたとき（Review Focus 4）：** Handwriting を選んだまま印のないリストに替えると、タイピングで始まる。印のあるリストに戻ると、Handwriting で、そのリストの言語で始まる。リストを編集して印や言語が変わったときも同じ。
  - **最後まで書く：** Handwriting で最後の語まで書くと、結果に Handwriting の記録として出る。ベスト5件も Handwriting の記録だけになる。
  - **一時停止（Review Focus 5）：** Handwriting の練習中に `AppLifecycleState.inactive` を送ると `pause` が呼ばれる。OS の手書き入力の欄からフォーカスが外れたときも止まる。
  - **既存の動き：** タイピングの練習の既存のテストがすべて通ったままであること。
- [ ] **Step 2:** FAIL → 実装 → PASS。
  - 「画面に書く」はモデルがまだなくても選べる（`mlKitLanguageTag` は全言語にある）。その場合、選ぶと Task 5 のダウンロードの案内が出る。「OS の手書き入力」だけにするのは、Task 5 でモデルを入れられなかったときだけ。その状態は Task 5 の `onCanvasUnavailable` で受け取る。
  - アプリの状態は `AppLifecycleListener` で受ける。
- [ ] **Step 3:** コミットする（「練習の画面で Handwriting を選べるようにする」）。

### Task 7: 結合テスト（ツアーからローマ字の練習まで）

**Files:**
- Create: `app/lib/app/bootstrap.dart`、`app/integration_test/welcome_tour_test.dart`
- Modify: `app/lib/main.dart`（`bootstrap` を使う）、`app/pubspec.yaml`（`integration_test: sdk: flutter` を dev_dependencies に）
- Test: `app/integration_test/welcome_tour_test.dart`、`app/test/first_launch_test.dart`（`bootstrap` に変えても通る）

**Interfaces:**
- Produces:
  - `Future<Widget> bootstrap({required WorkspaceRepository repository, required SharedPreferences prefs})`。返すのは `ProviderScope` と `_Root` を組んだもの。`preloadWorkspace` も中で行う。
  - `main` は保存先と設定を決めて、`runApp(await bootstrap(...))` するだけにする。

- [ ] **Step 1:** `welcome_tour_test.dart` を書く。Swift 版の `WelcomeTourTests` と同じ流れにする。
  - **共通の準備：** 空の `MemoryWorkspaceRepository` と、`typle-r:language` を `ja` にした `SharedPreferences.setMockInitialValues` で `bootstrap` する。
  - **ツアーから練習まで：**
    1. 「何を打てるようになりたい？」が出る。「次へ」は押せない。
    2. 「日本語」を押すと「日本語：ローマ字入力の基礎」が出る。「次へ」を押す。
    3. 「この1つから始めよう」が出たら「追加する」を押す。
    4. 「準備ができました」が出たら「練習を始める」を押す。
    5. 練習の欄が出て、ローマ字の手引きが `ローマ字 inu` になっている。
    6. `q` を打つと、ミスの表示（「文字目」を含む文）が出る。
    7. `in` と `u` を打つと、手引きが `ローマ字 neko` になる。
  - **あとで：** 「あとで」を押すと「はじめての方へ」と「練習を続けると、ここに練習の状況が表示されます」が出る。
  - 文字は `tester.enterText` ではなく、1文字ずつ入れる。練習の欄は2文字以上の増加を拒むので、`TextEditingValue` を1文字ずつ増やして `tester.testTextInput.updateEditingValue` で送る。
- [ ] **Step 2:** 手元で流す。
  - `cd app && flutter test integration_test/welcome_tour_test.dart -d <iOS シミュレーター>`
  - `cd app && flutter test integration_test/welcome_tour_test.dart -d emulator-5554`
  - 両方が通ることを確かめ、出力を報告に入れる。
- [ ] **Step 3:** `flutter test`（ウィジェットテスト）がすべて通る。`main.dart` の変更で `first_launch_test` が壊れていないこと。
- [ ] **Step 4:** コミットする（「ツアーからローマ字の練習までの結合テストを足す」）。

### Task 8: CI で結合テストを流し、仕上げる

**Files:**
- Modify: `.github/workflows/ci.yml`、`README.md`、`docs/superpowers/specs/2026-11-29-flutter-app-design.md`（「確かめた結果」に計画4）

- [ ] **Step 1:** `ci.yml` を変える。
  - `test` ジョブの format の確認に `app/integration_test` を足す。
  - `integration-android` ジョブを足す。
    - `ubuntu-latest` の KVM を有効にし、`reactivecircus/android-emulator-runner@v2` を使う。
    - API の版は CI で安定して動くものを選び、理由を報告に書く（手元の 37 にそろえなくてよい）。
    - `cd app && flutter test integration_test/welcome_tour_test.dart` を流す。
  - iOS の結合テストは CI で流さない（設計書の判断）。`ios` ジョブのビルドは残す。ML Kit で CocoaPods が要るようになったら、`pod install` が通ることも確かめる。
- [ ] **Step 2:** ブランチを push する前に、`act` などは使わない。YAML は `yq` か `python -c 'import yaml'` で読めることだけを手元で確かめる。CI が実際に通るかは、PR で見る（コントローラーが行う）。
- [ ] **Step 3:** README と設計書を書き足す。
  - README に入れること：Handwriting（2つの書き方、モデルのダウンロード、対応言語）、結合テストの流し方、CI の中身。
  - 設計書に入れること：計画4の自動の確かめの結果。実機の行は「未確認」のままにする。
- [ ] **Step 4:** すべて通ることを確かめる：`flutter test`、`flutter analyze`、format の確認、`dart test`（typle_core）、`flutter build apk --debug`、`flutter build ios --simulator --no-codesign`。
- [ ] **Step 5:** コミットする。実機での確かめと push・PR は、進める人（コントローラー）が本人と行う。確かめるのは次のもの。
  - iPad と Android で、画面に書いて読み取れる（en と ja）。
  - モデルのダウンロード。
  - OS の手書き入力（iPad のスクリブル）。
  - 一時停止。

---

## 自分での確かめ（書いたあとに行ったもの）

- **設計書の範囲との対応：**
  - 「Handwriting」の画面に書く・言語・モデルのダウンロード・OS の手書き入力・mode の記録は、Task 1〜6。
  - 「確認と CI」の結合テストと Android だけの CI は、Task 7・8。
  - 練習画面の「タイピング／Handwriting の切り替え」とベスト記録の Handwriting は、Task 6。ベスト記録のページは計画2で対応済み。
  - 単語リストの「手書きの印と言語」は計画2で済んでいる（`list_editor_page.dart`）。
- **計画全体の前提：** ML Kit が iOS シミュレーター（Apple Silicon）でビルドできるかわからない。そこで Task 1 を関門にし、だめなら止めて本人に聞く。
- **名前の揃え：** 次の名前を、定義したタスクと使うタスクで同じにした。
  - Task 1：`HandwritingRecognizer`・`handwritingRecognizerProvider`・`InkStroke`・`InkPoint`・`mlKitLanguageTag`
  - Task 2：`WritingMethod`・`Settings.writing`・`Settings.writingMethod`
  - Task 3：`WritingFeedback`・`beginWriting`・`judgeWritten`・`skip`・`pause`
  - Task 5：`writingModelProvider`
  - Task 7：`bootstrap`
