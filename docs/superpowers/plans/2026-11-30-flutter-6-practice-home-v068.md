# Typle Flutter 版 計画6：文言・入力の設定・練習・ホームを typle-ipad v0.68.0 に合わせ、後回しを片付ける

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 計画5で入れた規則を、画面から使えるようにする。

- 文言を v0.68 にする。
- 入力の設定画面（特殊文字の簡易入力・大文字と小文字を区別しない・対応表）を作る。
- 練習の画面を直す：
  - 入力判定の見た目（間違えた文字の赤い印・簡易入力のキー）
  - 思い出して打つ
  - 結果に出す間違えた単語と、その単語だけの復習
- ホームに苦手な単語の節と、苦手な単語だけの練習を足す。
- 記録の画面をリストで絞り込めるようにする。
- 計画3・4で後回しにした軽微な指摘を片付ける。

**Architecture:**
- 規則は typle_core（計画5）を呼ぶだけにする。
- 画面は Swift 版の次のファイルを手本にする。
  - `Shared/Practice/`：`TypingPracticeView`・`TargetTextView`・`PracticeHeader`・`PracticeResultView`・`PracticeView`・`PracticeModel`
  - `Shared/Settings/`：`InputSettingsView`・`SettingsCard`・`GeneralSettingsView`
  - `Shared/Home/HomeView.swift`、`Shared/Records/RecordsView.swift`
- 保存の入口は `WorkspaceNotifier.updateLibrary` を通す（計画5）。

**Tech Stack:** Flutter 3.47.9、flutter_riverpod 3、go_router 18、typle_core（計画5）。

**Spec:** `docs/superpowers/specs/2026-11-29-flutter-app-design.md`（「typle-ipad v0.68.0 への追いかけ」）

参照するメモ：
- 棚卸し `docs/superpowers/notes/2026-11-30-catch-up-v0.68.md`（F1〜F5・F13、§3 文言）
- 後回しの一覧 `docs/superpowers/notes/2026-11-30-deferred-minors.md`
- 計画5から回したもの `docs/superpowers/notes/2026-11-30-plan5-carry.md`

全3回（計画5〜7）の2つ目。ブランチは `feat/catch-up` のまま続ける。

## Global Constraints

- **計画2〜5の Global Constraints はすべてそのまま有効。** とくに次のもの。
  - 規則は typle_core に置き、画面に規則を書かない。
  - Riverpod はコード生成なし。
  - `Platform.isIOS` を画面に書かない。
  - 時刻はミリ秒の `double`。
  - 文言は `scripts/strings-to-arb.mjs` で作り、Swift にない文は `scripts/l10n-overrides.json` の `additions` に ja・en の両方を入れる。生成した `.arb` は手で直さない。
  - 英語で数を含む文は ICU plural にする。
  - コミットは日本語。末尾に `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`。
- **手本は typle-ipad v0.68.0**（`git -C ../typle-ipad show origin/main:<path>`）。見た目・文言・ふるまいは Swift 版に合わせる。iPad 版にない幅（スマホ）は、今までどおり狭い幅の形にする。
- **保存のキー**（`shared_preferences`。Web 版・Swift 版と同じ名前）：
  - `typle-r:simple-special-input`：bool、既定 false
  - `typle-r:ignore-case`：bool、既定 false
  - `typle-r:practice-mode`：`"recall"`。オフのときはキーを消す。
- **入力の設定はすぐ効く。** 切り替えたら、練習中でも次の 1 キーから `TypingOptions` が変わる。Handwriting の判定にも同じ options を渡す。
- **復習の練習は記録しない。** 間違えた単語だけ・苦手な単語だけの練習は、記録しないし、ベストとも比べない。苦手な単語だけの練習が終わったら、リストに `weakReview` を保存する（`setWeakReview`）。
- **計画7に回すもの（ここでは作らない）**：
  - 単語パック・パック編集・公式パック・関心・単語一覧の画面
  - 関心の画面の `setInterests`
  - スケルトン
  - 一般の画面の「関心から公式パックを追加」は、計画7で関心の画面ができるまで残す（決めたこと：途中で機能をなくさない）。

## Review Focus

1. **思い出して打つで答えが漏れない。** 思い出して打つでは、次のものを出さない。
   - ローマ字の手引き
   - 簡易入力のキー
   - 「次の単語」の一覧
   - 答えの残りの文字（「＿」で隠す。空白はそのまま）

   「答えを見る」を押すと、残りの文字を試行とミスに 1 回だけ数え、時計を動かす。→ Task 4 にテストを足す。
2. **復習の練習は記録・ベストに影響しない。** 苦手な単語だけの練習の終わりで `weakReview` が保存される。→ Task 5・Task 6 にテストを足す。
3. **入力の設定を練習中に切り替えると、次のキーから効く。** やり直しにはならない（Swift 版と同じ）。→ Task 2 にテストを足す。
4. **v0.68 で足した文言キーが ja・en の両方にあり、プレースホルダーが同じ。** 削ったキーをアプリが参照していない。→ Task 1 にテストを足す（`l10n_test`）。
5. **思い出して打つの切り替えは、練習中は押せず、Handwriting のときは出ない。** 押すと、そのリストを最初からやり直す。結果に「思い出して打つ」の印が出る。→ Task 4 にテストを足す。

---

### Task 1: 文言を v0.68 にする

**Files:**
- Modify：`scripts/strings-to-arb.mjs`（`Localizable.stringsdict` の複数形を読めるようにする。読めなければ `l10n-overrides.json` の en に ICU plural で足す）、`scripts/l10n-overrides.json`
- 生成し直すもの：`app/lib/l10n/*.arb` と `flutter gen-l10n` の出力、`app/lib/l10n/error_text.g.dart`
- 直すもの：消えたキーを参照しているアプリのコード。たとえば `settings.romaji.*`・`settings.packs.*` は Task 2 で入力の画面に移す。計画7までは、一般の画面の packs の文を overrides に残す。
- Test：`app/test/l10n_test.dart`

- [ ] **Step 1:** typle-ipad v0.68 の `Shared/Resources/{ja,en}.lproj/Localizable.strings` と `.stringsdict` から、ARB を作り直す。アカウント由来の `errors.*` を消し、`error_text.g.dart` も作り直す。
- [ ] **Step 2:** `l10n_test` を通す（Review Focus 4）：
  - 両方の言語に同じキーがある。
  - プレースホルダーが同じ。
  - 英語で数を含む文は plural。
- [ ] **Step 3:** `flutter test`・`flutter analyze` が通る。消えたキーを参照していた画面は、v0.68 の新しいキーか overrides の文に置き換える。
- [ ] **Step 4:** コミットする（「文言を typle-ipad v0.68.0 に合わせる」）。

### Task 2: 入力の設定と、その画面（F2）

**Files:**
- Modify：`app/lib/storage/settings_store.dart`、`app/lib/state/providers.dart`（`Settings.simpleSpecialInput`・`ignoreCase`・`recall`、`typingOptionsProvider`）、`app/lib/practice/practice_controller.dart`（`enter` と `judgeWritten` に options を渡す）、`app/lib/settings/general_page.dart`（ローマ字の表を消す）、`app/lib/app/router.dart`、`app/lib/shell/nav_list.dart`
- Create：`app/lib/settings/input_page.dart`、`app/lib/design/widgets/settings_card.dart`、`app/lib/design/widgets/key_cap.dart`
- Test：`app/test/settings/input_page_test.dart`、`app/test/storage/settings_store_test.dart`、`app/test/practice/practice_options_test.dart`

**Interfaces:**
- Produces：
  - `Settings.simpleSpecialInput`、`Settings.ignoreCase`、`Settings.recall`
  - `SettingsNotifier.setSimpleSpecialInput(bool)`・`setIgnoreCase(bool)`・`setRecall(bool)`
  - `final typingOptionsProvider = Provider<TypingOptions>`
  - ルート `/input`（サイドバーの設定の節に「入力」を足す。読み込み前でも開ける）

- [ ] **Step 1:** テストを書く。
  - 保存のキーと値が Global Constraints どおりになる。
  - 入力の画面に2つのスイッチと、2つの対応表が出る。
    - 簡易入力の対応表：ラテン文字の合成文字 → キー、ß → ss、¿ → ?、キリル文字 33 字
    - かなのローマ字の対応表
  - 練習中にスイッチを変えると、次のキーから効く（Review Focus 3）。例：大文字の単語に小文字で打って、`ignoreCase` をオンにすると通る。
  - 一般の画面からローマ字の表が消えている。
- [ ] **Step 2:** FAIL → Swift 版の `InputSettingsView` に合わせて実装する → PASS。
- [ ] **Step 3:** コミットする（「入力の設定画面を足し、特殊文字の簡易入力と大文字・小文字の区別を練習に効かせる」）。

### Task 3: 練習の画面：入力判定の見た目（F1）

**Files:**
- Modify：`app/lib/practice/widgets/target_text.dart`（`compareInput(…, missed:)` で、次に打つ文字を赤くする）、`typing_practice.dart`（Backspace の案内を消し、`practice.feedback.mismatch` の新しい文にする。簡易入力がオンで思い出して打つでないときは、単語の下に `simpleInputKeys`（é → e など）と「すべての対応表」へのリンク（`/input`）を出す）、`practice_keyboard.dart`
- Test：`app/test/practice/typing_practice_test.dart`、`target_text_test.dart`

- [ ] **Step 1:** テストを書く。
  - 間違えると次の文字に赤い印が付き、正しく打つと消える。
  - Backspace の案内が出ない。
  - 簡易入力がオンのとき、é を含む単語の下に `é → e` が出て、リンクで `/input` に移る。
  - 簡易入力がオフのときは出ない。
- [ ] **Step 2:** FAIL → 実装 → PASS。今ある練習のテストと、`integration_test` のファイルがコンパイルされたままであること。
- [ ] **Step 3:** コミットする（「練習の画面を v0.68 の入力判定に合わせる」）。

### Task 4: 思い出して打つの画面（F3）

**Files:**
- Modify：
  - `app/lib/practice/practice_controller.dart`（`reveal`、`currentMode` で記録の mode を決める）
  - `widgets/practice_header.dart`（脳のボタン）
  - `typing_practice.dart`（`recallPrompt`・`recallDisplayHint`・`practice.recall.noHint`・「答えを見る」）
  - `target_text.dart`（`concealCharacters`）
  - `upcoming_words.dart`（思い出して打つでは出さない）
  - `practice_result.dart`（「思い出して打つ」の印）
  - `practice_page.dart`（切り替えでやり直す）
- Test：`app/test/practice/recall_test.dart`

- [ ] **Step 1:** テストを書く（Review Focus 1・5）。
  - Handwriting のときはボタンが出ない。練習中は押せない。
  - 押すと最初からやり直し、選びが `typle-r:practice-mode` に残る。
  - 答えは打った分だけ見え、残りは「＿」で隠れる。空白はそのまま。
  - 次のものは出ない：ローマ字の手引き、簡易入力のキー、次の単語の一覧。
  - ヒントは `recallPrompt` の文で、表示と打つ文字が違うときだけ `recallDisplayHint` も出る。何もなければ `practice.recall.noHint`。
  - 「答えを見る」は、残りの文字を試行とミスに 1 回だけ数え、時計を動かす。
  - 最後まで打つと、記録の mode が `recall` になり、結果に印が出る。ベスト5件も思い出して打つの記録だけになる。
- [ ] **Step 2:** FAIL → Swift 版に合わせて実装 → PASS。
- [ ] **Step 3:** コミットする（「思い出して打つを練習の画面に足す」）。

### Task 5: 結果に出す間違えた単語と、その単語だけの復習（F4）

**Files:**
- Modify：`packages/typle_core/lib/src/dashboard.dart`（`wordMeaning` を移す。計画5から回したもの）、`app/lib/practice/practice_controller.dart`（`ReviewKind`・`review`・`reviewWords`・復習の回は記録しない）、`widgets/practice_result.dart`（`MissedWordsView`）、`practice_page.dart`（復習中の帯）
- Test：`packages/typle_core/test/dashboard_test.dart`（Swift の `wordMeaning` のテストを写す）、`app/test/practice/practice_result_missed_test.dart`

- [ ] **Step 1:** テストを書く（Review Focus 2）。
  - 結果の「単語数」のタイルが「間違えた単語」（`n / 全体`）になる。
  - 間違えた単語の表に、次の列が出る：単語・意味（`wordMeaning`）・どう間違えたか（誤打の位置とキー／答えを見た／飛ばした／書いた字）・回数。最初の誤打の文字に赤い下線を引く。
  - 間違えた単語がなければ、1 行の案内を出す。
  - 「間違えた n 語だけもう一度」で、その語だけを練習する。復習中は帯が出る。終わりに「記録しない」の案内が出て、記録は増えず、ベストとも比べない。
- [ ] **Step 2:** FAIL → 実装 → PASS。
- [ ] **Step 3:** コミットする（「結果に間違えた単語を出し、その単語だけで練習し直せるようにする」）。

### Task 6: ホームの苦手な単語と、記録の絞り込みの入口（F5・F13）

**Files:**
- Modify：
  - `app/lib/home/home_page.dart`（「苦手な単語」の節。「次に練習するリスト」の下に置く）
  - `app/lib/state/workspace_notifier.dart`（`saveWeakReview`）
  - `app/lib/practice/practice_controller.dart`（`ReviewKind.weak`）
  - `practiceRequestProvider`（リストと復習の種類を頼めるようにする）
  - `app/lib/records/records_page.dart`（リストで絞った状態で開ける入口）
  - 単語リストの行のメニュー（「練習記録を見る」）
- Test：`app/test/home/weak_words_test.dart`、`app/test/records/records_filter_test.dart`

- [ ] **Step 1:** テストを書く（Review Focus 2）。
  - 苦手な単語の節には、最大 3 リスト・各 6 語を出し、残りは「ほか n 語」とする。語ごとに「n 回」を出す。
  - 記録がない人の見本にも、苦手な単語が出る。
  - 「苦手な単語だけ練習」で、その語だけを記録なしで練習する。終わるとリストに `weakReview` が保存される。そのあと、正しく打てた語はホームから消える。
  - 単語リストの「練習記録を見る」で、記録の画面がそのリストで絞られて開く。
- [ ] **Step 2:** FAIL → Swift 版の `HomeView` と `AppModel` に合わせて実装 → PASS。
- [ ] **Step 3:** コミットする（「ホームに苦手な単語を出し、苦手な単語だけで練習できるようにする」）。

### Task 7: 後回しにした指摘の片付け（ふるまい）

**Files:** `docs/superpowers/notes/2026-11-30-deferred-minors.md` の「ふるまいに関わるもの」と、`docs/superpowers/notes/2026-11-30-plan5-carry.md` で「計画6」に振り分けたもの。直す前に、今のコードで指摘がまだ当てはまるかを確かめる。

- [ ] **Step 1:** 指摘ごとにテストを書き、FAIL を確かめてから直す。すでに直っているもの、計画5で形が変わって当てはまらないものは、報告に理由を書いて飛ばす。
  - CSV の取り込みで、確認・上限の前に名前が変わる。`mounted` の確かめもない。
  - ツアーの「あとで」を二度押せる。`dismissWelcome` の失敗。数字のキーを `LogicalKeyboardKey` で読む。戻ったあともエラーの帯が残る。
  - 書き出しの二度押し。`on Object` で捕まえる。コメントと実装の食い違い。
  - 一般の「公式パック」を読み込み前でも押せる。
  - 手書き：マウスでボタンを押したあと Return で判定できない。モデルを入れた直後に案内が一瞬出る。失敗の文が2つ並ぶ。
  - 練習の画面の build の中で状態を書き換えている。restart と設定の保存の順。
  - 手書きの欄：消えたときに `onStrokeEnd` を呼ばない。主ボタン以外でも線が引ける。`ClipRRect` の内側。`shouldRepaint`。
  - 認識の口：`dispose` のあとで作り直してしまう。
  - 計画5の M3：`decodeWorkspaceFile` が `WordList.fromJson` の `TypleError` を `savedDataUnreadable` にしない。Swift 版と同じ扱いにする。
- [ ] **Step 2:** `flutter test`・`dart test`・`flutter analyze`・format の確認が通る。
- [ ] **Step 3:** コミットする。1 つか、指摘のまとまりごとに分ける（「後回しにした指摘を片付ける（…）」）。

### Task 8: 後回しにしたテストを足し、仕上げる

**Files:** `deferred-minors.md` の「テストを足すもの」と、`plan5-carry.md` で「計画6」に振り分けたテストの抜け。README、設計書の「確かめた結果」と「保存」の節（計画5の M4：古くなった3つ目の項目）。

- [ ] **Step 1:** テストを足す。足したテストが、意図したふるまいを外すと落ちることを 1 つずつ確かめる。
- [ ] **Step 2:** README に、入力の設定・思い出して打つ・間違えた単語・苦手な単語を書き足す。設計書の「保存」の節を v0.68 の形に直し、「計画6の確かめ」を足す（実機の行は「未確認」）。
- [ ] **Step 3:** すべて通ることを確かめる：`dart test`・`flutter test`・`flutter analyze`・format・`flutter build apk --debug`・`flutter build ios --simulator --no-codesign`。結合テストも、iPad シミュレーターと Android エミュレーターで1回ずつ通す。
- [ ] **Step 4:** コミットする。

---

## 自分での確かめ

- 棚卸しの §5 の 10〜13 は Task 1・2・3〜5・6 に当たる。14〜18 は計画7に回した。
- 後回しの一覧は Task 7（ふるまい）と Task 8（テスト）に入れた。計画5から回したもののうち、計画6の分（`wordMeaning`・M3・M4・テストの抜け）も Task 5・7・8 に入れた。
- 一般の画面の「関心から公式パックを追加」は、計画7で関心の画面ができるまで残す（Global Constraints）。
