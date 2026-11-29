# Typle Flutter 版（iOS・Android） 設計

- 日付: 2026-11-29
- 前提: typle-ipad v0.67.0（SwiftUI、`TypleCore`）、typle-r v2.71.0（Web 版、`src/lib`）

## 目的と理由

Flutter で iOS と Android の両方に出すアプリの作り方を学ぶために、Typle を Flutter で作る。題材を Typle にするのは、規則（判定・記録・ベスト・ローマ字・手書きの照合）が Web 版と Swift 版にあり、fixture で「正しく作れたか」を確かめられるため。

学習が目的なので、SwiftUI 版（iPad・Mac）は置き換えない。Flutter 版は別のアプリとして並べて持つ。

## ゴール・ゴールでないもの・失敗とみなすもの

**ゴール**

- iPad 版と同じ範囲（下の「範囲」）を、1つのコードで iOS（iPhone・iPad）と Android（スマホ・タブレット）で動かす。
- Web 版・Swift 版と同じ入力が、同じミス数・正確率・ベストになる（同じ fixture のテストで確かめる）。
- 状態管理（Riverpod）、画面の移動（go_router）、端末への保存、多言語、ネイティブ機能のプラグイン（手書き認識）、ウィジェットテストと結合テスト、CI を一通り使う。

**ゴールでないもの**

- SwiftUI 版を置き換えること。Flutter の Web・macOS・Windows・Linux 向けのビルド。
- App Store・Google Play への公開、署名の配布、TestFlight。
- アカウント・ログイン・サーバーとの同期（Swift 版 v0.67.0 でなくなったものは作らない）。
- 日本語・英語以外の表示言語。

**失敗とみなすもの**（動いても失敗）

- Web 版・Swift 版と判定や記録の結果が食い違う。
- 片方の OS でしかまともに動かない（例：Android の日本語入力やキーボードで練習できない）。
- OS ごとの分岐が画面のコードに散らばり、「1つのコードで2つの OS」を学べない。OS ごとの違いは、決まった場所（下の「OS ごとの違いを置く場所」）に閉じ込める。

## 範囲

iPad 版の README の「見た目と操作」「保存先」「はじめに」「Typle Handwriting」と同じ。

| 画面 | 内容 |
|---|---|
| はじめに | 初回のツアー（関心 → 入門の公式パックをフォロー → 練習を始める）。見出しは打ち出す。「あとで」で入門の公式パック 3 つをフォローした状態 |
| ホーム | 今週のまとめ、次に練習するリスト、苦手な単語、リスト別の推移のグラフ。記録がないうちは「はじめての方へ」と見本のダッシュボード |
| 練習 | リストの切り替え（パックとレベル）、端末の選択、ライブ指標、やり直し、思い出して打つ、表示と入力の色分け、次の単語・すべての単語、結果とベストとの比較、間違えた単語と復習、ベスト5件、タイピング／Handwriting の切り替え |
| 単語パック（`/edit`） | パックの検索・カテゴリとタグの絞り込み・並び替え、パックを開いて中のリスト。自作のパックの作成・編集・複製・書き出し・削除、フォロー中のパックの複製・書き出し・フォロー解除、パックファイルの取り込み、リストの練習・編集・CSV の書き出し・複製・削除 |
| 公式パック（`/packs/catalog`） | 関心に合うパックを先に、フォロー・開く・フォロー解除 |
| パックの作成・編集（`/packs/create`・`/packs/edit/<id>`） | 名前・説明・カテゴリ・タグ、入れるリストと順 |
| リストの作成・編集（`/create?pack=<id>`・`/edit/list/<id>`） | 入れるパック、名前、レベル、手書きの印と言語、単語（追加・削除・並べ替え）、CSV・TSV の取り込み |
| 単語一覧（`/words`） | パックとレベルで選んだリストの単語の表、練習・編集へ |
| 練習記録 | 日ごとの一覧、リストと端末で絞り込み、削除 |
| ベスト記録 | リストごとの順位（正確率順・速さ順）、直近5回の平均。通常・思い出す・Handwriting で分ける |
| 一般 | 表示言語、外観 |
| 入力 | 特殊文字の簡易入力、大文字・小文字の区別、簡易入力とローマ字の対応表 |
| 関心（`/interests`） | 関心と子を選ぶ、合う公式パックのフォローとフォロー解除 |
| 端末 | 選択と使用回数、追加・変更・削除 |

ガイド・Typleについては Swift 版と同じく Web 版を開く（`url_launcher`）。

## 決めたこと

| 項目 | 決定 | 誰が決めたか |
|---|---|---|
| 範囲 | iPad 版と同等（Handwriting・ツアー・CSV・ダッシュボードを含む） | 本人 |
| 状態管理と画面の移動 | Riverpod と go_router | 本人（3案から） |
| 置き場所 | 新しいリポジトリ `typle-flutter`（`../typle-flutter`）。typle-ipad・typle-r は変えない | 私の判断：Xcode のプロジェクトと混ぜると確認手順がわかりにくくなる |
| GitHub | `Sparklingstadt/typle-flutter` を公開（public）で作り、PR と GitHub Actions の CI で進める | 本人 |
| Android で英字が変換中のまま確定しないとき | 設定（`enableSuggestions: false` など）で直らなければ、かなを含まないリストだけキーボードの種類（`keyboardType`）を英数字向けに切り替える。判定の規則（変換中は判定しない）は変えない。それでもだめなら、実装を止めて本人と相談する | 本人 |
| 対象端末 | iPhone・iPad・Android のスマホとタブレット。縦横どちらも | 私の判断：iPad 版にない iPhone の練習画面を作れ、画面幅への対応も学べる |
| 規則 | Flutter に依存しない Dart パッケージ `typle_core` | 私の判断：今の TypleCore と同じ分け方で、`dart test` だけで確かめられる |
| 手書き認識 | `google_mlkit_digital_ink_recognition`（端末の中で認識。iOS・Android の両方） | 私の判断：両 OS で同じ API が使える唯一の現実的な選択肢 |
| グラフ | `fl_chart` | 私の判断 |
| 多言語 | Flutter 標準の `gen-l10n`（`.arb`）。日本語・英語 | 私の判断 |
| 合わせる版 | 最初に完成させるまでは typle-r v2.71.0・typle-ipad v0.67.0 に固定する。写しは最初に一度作り、完成後に追いかけるかは別に決める | 私の判断：学習の途中で基準が動くと、食い違いが自分の誤りか相手の変更かわからなくなる |
| この設計書の置き場所 | `typle-flutter` を作ったら最初のコミットで `docs/superpowers/specs/` に移し、以後はそちらで書き足す。typle-ipad の `docs/flutter-design` ブランチはマージしない | 私の判断：「typle-ipad は変えない」と揃える |
| 版とリリース | `pubspec.yaml` の `version` で版を持つ。ストアにも出さないので、typle-ipad のような GitHub Release の自動作成は作らない | 私の判断：配布は範囲外 |

## 検討した作り方

| 案 | 構成 | 良いところ | 気になるところ |
|---|---|---|---|
| **1. Riverpod（採用）** | Riverpod と go_router | 今の Flutter でよく使われる組み合わせ。依存がはっきりし、テストで差し替えやすい | 最初に覚える概念（provider の種類、ref）が多め |
| 2. Bloc | flutter_bloc と go_router | 操作（イベント）と状態がはっきり分かれる。大きなチームの現場で多い | 1画面ごとのコードが多く、個人の学習用には重い |
| 3. 標準の仕組みだけ | ChangeNotifier・Provider と Navigator | 部品が少なく、SwiftUI の `ObservableObject` に近い | 画面が増えると状態の受け渡しが散らかり、この範囲の規模では窮屈 |

本人が 1 を選んだ。この範囲の規模にちょうどよく、学んだことをほかの Flutter のプロジェクトでもそのまま使いやすいため。

## 構成

```
typle-flutter/
  pubspec.yaml            # pub workspace（app と packages/typle_core）
  packages/typle_core/    # 規則とモデル。Flutter に依存しない
    lib/                  # TypleCore の各ファイルに対応（下の表）
    lib/src/resources/    # catalog.json・romaji.json（typle-r の写し）
    test/                 # TypleCoreTests の移植と fixture
  app/                    # Flutter のアプリ
    lib/
      app/                # MaterialApp.router、go_router、テーマ
      shell/              # 上部バー・サイドバー・ドロワー
      design/             # 色・角丸（Theme.swift の値）、ボタン・入力欄・バッジ
      storage/            # workspace.json の読み書き、設定の保存
      practice/  lists/  records/  devices/  home/  welcome/  settings/
      platform/           # OS ごとの違い（下）
      l10n/               # app_ja.arb・app_en.arb
    test/                 # ウィジェットテスト
    integration_test/     # ツアーからローマ字の練習まで
  scripts/                # typle-r からの写しを作る・比べるスクリプト
  .github/workflows/ci.yml
```

依存は app → typle_core の一方向。typle_core は `dart:convert` などの標準ライブラリと、必要なら `collection` だけに依存する。

### typle_core（TypleCore の移植）

| TypleCore | typle_core | 中身 |
|---|---|---|
| Models.swift | models.dart | Word・PracticeDevice・StoredRecord・WordList・WorkspaceDocument、randomId |
| Typing.swift | typing.dart | TypingSession、判定、一時停止、アクセント・大小文字の無視 |
| Romaji.swift | romaji.dart | ローマ字入力（つづりの表は romaji.json） |
| Writing.swift | writing.dart | 手書きの照合、WritingMark、言語 |
| Records.swift・Rankings.swift・Dashboard.swift・Dates.swift | records.dart など | 記録・ベスト・順位・ホームの集計・日付 |
| WordLists.swift・WordDraft.swift・WordFiles.swift | word_lists.dart など | 検索・並び替え・保存前の検証・CSV/TSV |
| Devices.swift・Workspace.swift・Packs.swift・SampleLists.swift・Welcome.swift | 同名の .dart | 端末・保存の形・公式パック・入門パック・ツアーの規則 |
| AccountWorkspace.swift | 移さない | アプリから使わない |

移すときの注意（Swift では書かれているが Dart で落としやすい点）:

- **文字はコードポイントで数える**（JavaScript の `Array.from`）。Dart の `String.length` は UTF-16 なので使わず、`runes` を使う。JavaScript の `length`（UTF-16）が必要な所は Swift の `jsLength` と同じ所だけ。
- **並べ替えは安定にする**。Dart の `List.sort` は安定ではない。Swift の `stableSorted` と同じく、元の順番で同点を決める関数を typle_core に置く。
- **JSON の読み方**を Web 版と同じにする：`"mode": null`・`"writing": null` は拒む、ない項目は書き出さない、`input_type` のキー名など。Swift の `init(from:)` と同じ規則で、手書きの `fromJson`/`toJson` にする（コード生成は使わない。私の判断：規則が細かく、生成した型では表しにくい）。
- 日付・時刻の扱い（ミリ秒、ISO 文字列、週の始まり）は Swift の Dates.swift と同じにする。

### テスト（同じ結果になることの確かめ方）

- `TypleCoreTests` の各テストを `package:test` に移す。テストの名前と例を Swift 版と同じにし、対応がわかるようにする。
- typle-r の fixture（`tests/fixtures/writing/match.json` など）と、`catalog.json`・`romaji.json` を `packages/typle_core` に写す。`TYPLE_R=../typle-r` を指定したテストで、写しが typle-r のものと同じかを確かめる（typle-ipad の `tests/` と同じ考え方。指定しなければ飛ばす）。
- 写しを作るのは `scripts/` のスクリプト。typle-ipad の `scripts/catalog.cjs` を流用する。

## 状態と画面の移動

- **Riverpod**：保存されたデータ（WorkspaceDocument）を `AsyncNotifier` が1つ持ち、リスト・記録・端末の変更はその Notifier のメソッドを通す（Swift 版の `AppModel` と同じ役割）。画面ごとの状態（練習中のセッション、リストの編集中の下書き）は画面ごとの Notifier に分ける。コード生成（riverpod_generator）は最初は使わず手で書く（私の判断：学習のため、provider の種類を自分で選ぶ）。
- テストでは保存先の provider を差し替えて、ファイルに触れずに画面を動かす。見本データ（Swift 版の `-TypleDemo YES`）も同じ差し替えで、`--dart-define=TYPLE_DEMO=true` で起動する。
- **go_router**：`StatefulShellRoute` で上部バーとナビゲーションの枠を共通にし、その中にホーム・練習・記録・ベスト・単語リスト・端末・一般を置く。ツアーは枠の外の画面。リストの編集は単語リストの下の画面。
- **画面幅**：Web 版・iPad 版と同じく、幅 1280 以上ならサイドバー、それより狭ければメニューボタンで開くドロワー。スマホの幅でも同じ（私の判断：Web 版と同じ見た目を保つ。下のタブバーにはしない）。練習画面の「ベスト5件」は、狭い幅では結果の下に回す。

## 保存

- アプリの Application Support（`path_provider` の `getApplicationSupportDirectory`）の `workspace.json`。形は Web 版のブラウザー保存・Swift 版と同じ。
- 読めないファイルは上書きせずエラーを出す。保存できるのは 1 MiB まで。書き込みは一時ファイルに書いてから置き換える。
- 一度も保存していない端末では、入門の公式パック3つを**フォローした状態**を出し、最初の保存がそれを残す（`startingLibrary`。Swift 版と同じ）。フォロー中のパックのリストは、単語を保存せず `words: []` で保存する（単語は公式パックの最新を毎回読む）。`packs` のない旧ファイルは `migrateLists` で、パックを持つ形に移す。
- `workspace.json` は v0.68 の形：`lists`・`packs`（公式パックのフォローと自分のパック）・`interests`（選んだ関心）。記録は間違えた単語（`missed`）を、リストは苦手な単語の復習の結果（`weakReview`）を持つ。知らないキーは、パックだけ保存で消さない（リストは Swift の `WordList` と同じく落とす）。
- Swift 版で UserDefaults に置いているもの（`typle-r:welcome-dismissed`・`writingMode`・`writingMethod`・表示言語）は `shared_preferences` に同じキーで置く。v0.68 で次を足した（Web 版・Swift 版と同じ名前）。
  - `typle-r:simple-special-input`：bool、既定 false（特殊文字の簡易入力）
  - `typle-r:ignore-case`：bool、既定 false（大文字・小文字を区別しない）
  - `typle-r:practice-mode`：`"recall"`（思い出して打つ）。オフのときはキーを消す。

## 練習欄（いちばんの難所）

Flutter の `TextField` と `TextEditingController` で作る。

- **変換中は判定しない**：`TextEditingValue.composing` が空でない間は判定せず、確定した文字だけを判定に渡す（Swift 版の `markedTextRange`、Web 版の `compositionstart`/`compositionend` と同じ）。
- **入れなかったキーを戻す**：間違ったキーや、ローマ字でまだかなにならないキーは、判定のあとで controller の値を判定済みの入力に戻す（Swift 版の `currentText` と同じ）。変換中は戻さない（変換が取り消されるため）。
- **補助を切る**：`autocorrect: false`、`enableSuggestions: false`、`smartDashesType`・`smartQuotesType` を無効、`textCapitalization: none`。貼り付け・ドロップは、メニューを出さず、`contentInsertionConfiguration` なしで、1回で2文字以上増えた入力を受け付けない形で防ぐ。
- **キー**：Esc でやり直し、Return で結果画面のもう一度・Handwriting の判定。ハードウェアキーボードのある iPad・Android タブレットで使う。変換中の Esc・Return は IME に渡す（`Focus(onKeyEvent)` で `ignored` を返す。`CallbackShortcuts` は変換中もキーを取ってしまうので使わない）。
- **Android の注意**：Gboard などは、英字でも単語の候補のために文字を「変換中」にしたまま持つことがある。そのままでは英語のリストで判定がいつまでも始まらない。`enableSuggestions: false` と `TextInputType` の組み合わせで変換中にならないかを、最初に実機かエミュレーターで確かめる。だめなら、かなを含まないリストだけ `keyboardType` を英数字向けに変える（上の「決めたこと」）。変換中の文字を判定に入れる、`TextField` を使わない自前の受け口を作る、といった手は取らない。それでもだめなら止めて本人と相談する。**この確かめは実装の最初の段階で行い、結果をこの設計書に書き足す。**

### 計画1で決まった `PracticeField` の約束（計画2はこの形で使う）

- `onCommit(String committed)` は、判定したあとの判定済みの入力をその場で返す。欄は同じ処理の中でその値に戻す（次のフレームを待たない。1フレームに2回の更新が来てもキーを落とさない）。
- 貼り付けの判断は、直前の欄の文字列から1回の更新で2文字以上増え、その前が変換中でなかったとき（`gate` の `wasComposing`）。
- 親が `judged` を変えたとき（やり直し・リストの切り替え・飛ばす）は、変換中でも欄を戻し、変換を取り消す。判定済みの入力が変わらないまま単語だけが変わる場合（最初の文字の変換中に飛ばす）のために `wordKey`（`Object?`。練習画面は `'${listId}:${session.index}:${restartCount}'` のような値を渡す）を持ち、変わったら `judged` が同じでも同じように欄を戻す。両方が同時に変わっても戻すのは1回。
- Return は `onSubmitted` の1つの経路だけで受ける（ハードウェアの Return も IME の確定の動作として来る）。`Focus(onKeyEvent)` は Esc だけを扱い、Enter は扱わない。変換中でなければ `onReturn` を呼び、欄からフォーカスは外さない。100 ms の待ちはなくした。

### 確かめた結果（2026-11-29）

iOS は iPad Pro 13-inch (M5) のシミュレーター（iOS 27.2）、Flutter 3.47.9 の debug ビルド。

| 確かめること | iOS 画面キーボード | iOS ハードウェアキーボード | Android Gboard | Android ハードウェアキーボード |
|---|---|---|---|---|
| 英語リスト：1文字ごとに判定が進む | OK | OK | OK | OK |
| 英語リスト：間違いがミスに数えられる（間違えた文字は消して打ち直す） | OK | OK | OK | OK |
| 日本語リスト（日本語入力）：変換中は判定せず、確定で進む | OK | OK | OK（文節ごとの確定でも、変換中が残るあいだは判定しない） | OK |
| かなリスト（ローマ字）：`shi`・`si` で「し」、途中のキーは欄に入らない | OK | OK | OK | OK |
| Esc でやり直し（変換中は変換の取り消し） | — | OK | — | OK |
| 変換中の Return は変換の確定になり、アプリには届かない | — | OK | OK（Gboard の確定キー。欄のフォーカスも外れない） | OK |
| 貼り付けできない | OK | OK | 長押しのメニューは出ない。Gboard のクリップボードからの貼り付けは未 | 未 |

- Android は Pixel 8 のエミュレーター（Android 37、Gboard）。ハードウェアキーボードの列は、エミュレーターの設定を `hw.keyboard=yes` に変えて Mac のキーボードで確かめた。
- **Android の欄の種類（決定）**：Flutter は Android で `enableSuggestions: false` を「表示するパスワード」の欄として IME に伝える（`TextInputPlugin.java`）。この欄では Gboard は英字を変換中に持たない一方、日本語に切り替えられない。また、候補ありの欄ではローマ字の途中のキーを欄から消しても Gboard に伝わらず、同じキーが何度も判定に入った。そこで、リストごとに `needsInputMethod`（`app/lib/practice/practice_keyboard.dart`）で決める：英字だけ・かなだけのリストは候補なし、それ以外（漢字・中国語など）は候補あり。可否が変わったら `TextField` を作り直して IME につなぎ直す（つないだままでは欄の種類の変更が伝わらない）。判定の規則は変えない。これにより Android では、かなのリストは日本語入力では打てず、ローマ字だけになる。
- 残る心配：候補ありの欄（漢字などのリスト）で、アプリが欄を戻したとき（貼り付けを拒んだとき、親がやり直したとき）も Gboard に伝わらない可能性がある。計画2で確かめる。
### 計画2の画面の確かめ（2026-11-29）

iPad Pro 13-inch (M5) シミュレーター（iOS 27.2）と Pixel 8 エミュレーター（Android 37、Gboard）で、Flutter 3.47.9 の debug ビルドを使った。

| 確かめること | iPad | Android |
|---|---|---|
| 単語リストを作る（名前・単語を入れて保存） | OK | OK |
| 作ったリストで練習し、結果と「1位」が出る | OK | OK |
| アプリを終了して開き直しても、リストと記録が残る | OK | OK |
| 上部バーが状態バーに重ならない | OK（直した） | OK |
| スマホの幅で画面が崩れない | — | OK |
| 端末の言語に合わせて表示言語が変わる（設定なし） | 日本語 | 英語 |

- 確かめで見つけて直したもの：上部バーが iOS の状態バーに重なっていた（安全領域）、編集画面のキーの表示が横に伸びていた、編集画面の単語の欄が遅れて届いた古い内容で新しい入力を上書きしうる箇所。
- 計画3で確かめた：ハードウェアキーボードの Return が1回だけ効くか、Android で貼り付けを拒むか（Gboard のクリップボード、Ctrl+V）。英語の文言の単数・複数は計画3で ICU の plural に直した（`scripts/l10n-overrides.json`）。

### 計画3の確かめ（ホーム・ツアー・CSV）

自動で確かめたもの（2026-11-29、Flutter 3.47.9）：

- `cd app && flutter test`：262 件すべて通過（一般の「関心から公式パックを追加」→ `/welcome` が開き、保存後なので既存のリストを残して後ろに足すテストを含む）。
- `flutter analyze`（ルート）：問題なし。
- `dart format --output=none --set-exit-if-changed packages/typle_core app/lib app/test`：変更なし。
- `cd packages/typle_core && dart test`：163 件通過（3 件はスキップ）。
- `cd app && flutter build apk --debug`：成功。
- `cd app && flutter build ios --simulator --no-codesign`：成功。

実機・シミュレーターでの確かめ（iPad Pro 13-inch シミュレーターと Android エミュレーター API 37。本人と確かめた）：

| 確かめること | iPad | Android |
|---|---|---|
| 初回のツアー → パックを選ぶ → 練習 → ホームに出る | OK | OK |
| CSV の取り込み | OK | OK |
| CSV の書き出し（共有シート。iPad は表示位置） | OK | OK |
| 一般の「関心から公式パックを追加」でツアーが開き、後ろに足される | OK | OK |
| 計画2で残した Return の1回だけの効き | OK | OK |
| 計画2で残した Android の貼り付け（Gboard のクリップボード、Ctrl+V） | — | OK |

- iOS のバンドル ID は iPad 版（SwiftUI）と分け、`io.github.sparklingstadt.typle.flutter` にした。同じ ID だと同じ端末に両方を入れられず、シミュレーターでは iPad 版の画面の状態を引き継いで Flutter の画面が立ち上がらなかった。

### 計画4の確かめ（Handwriting・結合テスト・CI）

自動で確かめたもの（2026-11-29、Flutter 3.47.9）：

- `cd app && flutter test`：337 件すべて通過。
- `flutter analyze`（ルート）：問題なし。
- `dart format --output=none --set-exit-if-changed packages/typle_core app/lib app/test app/integration_test`：変更なし。
- `cd packages/typle_core && dart test`：163 件通過（3 件はスキップ）。
- `cd app && flutter build apk --debug`：成功。
- `cd app && flutter build ios --simulator --no-codesign`：成功（ML Kit は Swift Package Manager で入り、Podfile はない）。
- CI の `integration-android`（Android エミュレーター API 34 で結合テスト）：YAML の読み込みのみ手元で確認。実際に通るかは PR で見る。

実機・シミュレーターでの確かめ（iPad Pro 13-inch シミュレーターと Android エミュレーター API 37。本人と確かめた。OS の手書き入力はシミュレーターでの欄への入力で確かめた）：

| 確かめること | iPad | Android |
|---|---|---|
| 画面に書いて読み取れる（en） | OK | OK |
| 画面に書いて読み取れる（ja） | OK | OK |
| モデルのダウンロード | OK | OK |
| OS の手書き入力（iPad はスクリブル） | OK | OK |
| 一時停止 | OK | OK |

### 計画6の確かめ（入力の設定・思い出して打つ・復習・苦手な単語）

自動で確かめたもの（2026-11-30、Flutter 3.47.9）：

- `cd packages/typle_core && dart test`：296 件通過（4 件はスキップ）。
- `cd app && flutter test`：433 件すべて通過。
- `flutter analyze`（ルート）：問題なし。
- `dart format --output=none --set-exit-if-changed packages/typle_core app/lib app/test app/integration_test`：変更なし。
- `cd app && flutter build apk --debug`：成功。
- `cd app && flutter build ios --simulator --no-codesign`：成功。
- 結合テスト `integration_test/welcome_tour_test.dart`（2 件）：iPad Pro 13-inch (M5) シミュレーターと Android エミュレーター（API 37）で、1 台ずつ通った。
- 後回しにしたテストを足した。足したテストは、振る舞いを外すと落ちることを確かめた（入力の設定のスイッチの読み上げ・「すべての対応表」の読み上げと 44pt・ラテン文字の対応表・キリル文字・かなでは簡易入力を出さない・Backspace の案内がない（ja・en）・間違えた単語の表の狭い幅・復習は自己ベストにしない・リストの切り替えとほかの画面からの依頼で復習が終わる・Handwriting の苦手な単語の復習は `weakReview` を残さない・保存のあいだにやり直したら結果を出さない）。

実機・シミュレーターでの目での確かめ：

| 確かめること | iPad | Android |
|---|---|---|
| 入力の設定（簡易入力・大文字小文字）が練習中の次の 1 キーから効く | 未確認 | 未確認 |
| 簡易入力の対応表と「すべての対応表」のリンク | 未確認 | 未確認 |
| 思い出して打つ（隠れた文字・答えを見る・ベストが別） | 未確認 | 未確認 |
| 間違えた単語の表と「間違えた n 語だけ練習する」 | 未確認 | 未確認 |
| ホームの苦手な単語と「苦手な単語だけ練習」 | 未確認 | 未確認 |
| 375 pt 幅（スマホ）での結果の表とホームの苦手な単語 | 未確認 | 未確認 |

### 計画7の確かめ（単語パック・公式パック・関心・単語一覧・スケルトン）

自動で確かめたもの（2026-11-30、Flutter 3.47.9）：

- `cd packages/typle_core && dart test`：299 件通過（4 件はスキップ）。
- `cd app && flutter test`：673 件すべて通過。
- `flutter analyze`（ルート）：問題なし。
- `dart format --output=none --set-exit-if-changed packages/typle_core app/lib app/test app/integration_test`：変更なし。
- `cd app && flutter build apk --debug`：成功。
- `cd app && flutter build ios --simulator --no-codesign`：成功。
- 結合テスト `integration_test/welcome_tour_test.dart`（2 件）：iPad Pro 13-inch (M5) シミュレーターと Android エミュレーター（API 37）で、1 台ずつ通った。ツアーの流れ（関心 → この1つから始めよう → 追加する → 練習を始める → ローマ字で打つ、と「あとで」）は Swift 版の今の `WelcomeTourTests` と同じで、直す所はなかった。
- 計画5・6と計画7の各タスクから回した指摘を片付けた。直したものには、直しを外すと落ちるテストを足した（作成の保存中にサイドバーで破棄しても Swift と同じくパックができて知らせる・TypleError でない保存の失敗で止まらない・削除の確かめの中の CSV の失敗・英語の 375 幅のリストの行と手書きの言語の行・編集中に消されたリスト・キーボード中のシートの下の余白・読み上げのダブルタップ（思い出して打つ・やり直す・リストを選ぶ・苦手な単語・フォロー・並び順）・設定の保存の失敗・`select`/`restart` が方法を変えない・ツアーの打つ見本の 120ms・トーストの位置・孤立サロゲートの書き出し）。一覧は `.superpowers/sdd/2026-11-30-flutter-7-packs-ui-v068/task-7-report.md`。

実機・シミュレーターでの目での確かめ：

| 確かめること | iPad | Android |
|---|---|---|
| サイドバー（単語パック・単語一覧・パックを作成・関心）と枝の強調 | 未確認 | 未確認 |
| 読み込み中の骨組みと、保存のトースト・行の緑の強調 | 未確認 | 未確認 |
| 単語パックの検索・絞り込み・並び替えと、パック・リストのメニュー | 未確認 | 未確認 |
| パックの作成・編集・複製・削除、フォロー中のパックの複製とフォロー解除 | 未確認 | 未確認 |
| パックファイルの書き出し（共有シート）と取り込み（1 MiB の断り・理由の表示） | 未確認 | 未確認 |
| リストの編集（パック・レベル・手書きの印）と `/create?pack=` | 未確認 | 未確認 |
| 公式パックのフォロー・フォロー解除と、関心に合う節 | 未確認 | 未確認 |
| 関心の画面（親と子の選び・まとめてフォロー・解除の確かめ） | 未確認 | 未確認 |
| 単語一覧（広い幅の左の欄・狭い幅の下のシートとキーボード） | 未確認 | 未確認 |
| 練習のリスト選び（パックとレベル） | 未確認 | 未確認 |
| 375 pt 幅（スマホ）での単語パック・公式パック・関心・単語一覧（日本語・英語） | 未確認 | 未確認 |
| 読み上げ（VoiceOver・TalkBack）のダブルタップで、ボタンとメニューが動く | 未確認 | 未確認 |

## Handwriting

- **画面に書く**：`Listener` と `CustomPaint` で、指・ペンの線を時刻つきの点として集める。手を止めて 0.8 秒たったら黙って読み取り、合えば次の単語へ（Swift 版と同じ）。読み取りは ML Kit の Digital Ink Recognition、照合は typle_core の `writing.dart`。
- **言語**：WritingMark の言語（en・ja・zh-Hans・zh-Hant・ko・fr・de・es・ru・cs）を ML Kit の言語タグに対応させる（例：zh-Hans → zh-Hani-CN）。対応表は `platform/` か app 側に置き、typle_core には入れない。
- **モデルのダウンロード**：Vision と違い、ML Kit は言語ごとのモデルを最初に一度ダウンロードする（数 MB）。Handwriting に切り替えたときにモデルがなければ、ダウンロードの確認と進み具合を出す。オフラインでモデルがないときは「OS の手書き入力」だけにする（Swift 版の「Vision が読めない言語」と同じ扱い）。
- **OS の手書き入力**：練習欄（`TextField`）にそのまま書く。iPad はスクリブル、Android は手書きのキーボードやペン入力。Flutter 側で特別なことはしない。
- 判定・飛ばす・正確率・記録の `mode: "writing"` は Swift 版と同じ（typle_core の規則）。筆圧・書き順は範囲外。

## そのほか

- **CSV**：取り込みは `file_picker`、書き出しは `share_plus` の共有シート（iOS・Android の両方）。中身の作り方は typle_core。
- **グラフ**：ホームのリスト別の推移を `fl_chart` で描く。見た目は Swift 版の `TrendChart.swift` に合わせる。
- **色と角丸**：Swift 版の `Theme.swift`（もとは typle-r の `globals.css`）の値を `ThemeData` と自前の定数に写す。ライト・ダーク。
- **文言**：Swift 版の `Localizable.strings`（ja・en）のキーと文を `.arb` に写す。キーは Dart の識別子にできる形に変える。「iPad」と書いている文は、端末の種類によらない言い方にする。
- **視差効果を減らす設定**：`MediaQuery.disableAnimations` のとき、ツアーの見出しと入力の見本を止める（Swift 版と同じ）。

## OS ごとの違いを置く場所

OS で分ける処理は `app/lib/platform/` にまとめ、画面からは同じ関数・provider として呼ぶ。今わかっている候補：

- Android の英字の変換中への対処（上の「Android の注意」の結果しだい）
- ML Kit の言語タグの対応、モデルの有無
- 共有シートの出し方（iPad は表示位置の指定がいる）

`Platform.isIOS` などを画面のコードに直接書かない。

## 確認と CI

- `dart test`（typle_core）、`flutter test`（ウィジェットテスト）、`flutter analyze`。
- `integration_test`：ツアーからローマ字での練習までを、iOS シミュレーターと Android エミュレーターで流す（Swift 版の `WelcomeTourTests.swift` と同じ流れ）。
- GitHub Actions：PR と main で、analyze・test と、`flutter build apk --debug`・`flutter build ios --no-codesign --simulator`。結合テストは Android エミュレーターだけ CI で流し、iOS は手元で流す（私の判断：macOS のランナーで iOS シミュレーターを回すと遅く高い）。
- typle-r との写しの比較（`TYPLE_R`）は CI では流さず、写しを作り直したら手元で確かめる（typle-ipad と同じ）。

## 進める順番

途中で止めても動くものが残る順にする。

1. **typle_core**：モデルと規則を移し、Swift 版のテストと fixture がすべて通る。
2. **練習欄の確かめ**：最小の画面で、iOS と Android の両方で、英語・日本語（変換）・ローマ字・Esc を確かめる。Android の注意の結果をこの設計書に書く。
3. **骨組み**：テーマ、上部バー・サイドバー・ドロワー、go_router、保存、多言語。
4. **練習・単語リスト・練習記録・ベスト記録・端末・一般**。
5. **ホームのダッシュボード・ツアー・CSV**。
6. **Handwriting**（ML Kit、モデルのダウンロード）。
7. 結合テストと CI。

## typle-ipad v0.68.0 への追いかけ（2026-11-30）

1〜7 が終わったので、「合わせる版」を typle-r v2.71.1・typle-ipad v0.68.0 に進める。これは本人が決めた（「全部やって」）。何が変わったかは `docs/superpowers/notes/2026-11-30-catch-up-v0.68.md`（棚卸し）にある。v0.68.0 で入ったものは次のとおり。

- 入力判定の書き換え：間違ったキーは入らない。特殊文字の簡易入力と、大文字・小文字の無視が入った。
- 入力の設定画面
- 思い出して打つ
- 間違えた単語の記録と復習
- 苦手な単語
- パックの保存モデル（Library）と公式パックのフォロー
- パックの編集とパックファイル
- 単語パック・公式パック・関心・単語一覧の画面
- 読み込み中のスケルトン

計画3・4で後回しにした軽微な指摘（`docs/superpowers/notes/2026-11-30-deferred-minors.md`）も、同じ流れで片付ける。

決めたこと：

| 項目 | 決定 | 誰が決めたか |
|---|---|---|
| 合わせる版 | typle-r v2.71.1・typle-ipad v0.68.0 | 本人 |
| 計画の分け方 | 計画5：typle_core の規則と保存の形<br>計画6：文言・設定・練習・ホームと、後回しの片付け<br>計画7：単語パック・公式パック・関心・単語一覧の画面とスケルトン | 私の判断：規則を先に固め、画面は2回に分けて、途中でも動くものを残す |
| 保存の形 | workspace.json を v0.68.0 の形（`packs`・`interests`、記録の `missed`、リストの `weakReview`、フォロー中のリストは `words: []`）にする。`packs` のない旧ファイルは `migrateLists` で移す | 私の判断：Web 版・Swift 版と同じ形を保つ（「保存」の節の方針） |
| 保存のキー | `typle-r:simple-special-input`・`typle-r:ignore-case`・`typle-r:practice-mode`（`"recall"`）を `shared_preferences` に足す。キー名は Web 版・Swift 版と同じ | 私の判断 |
| 手本 | 規則は Swift の TypleCore（`TypingRulesTests`・`WeakWordsTests`・`WorkspaceMigrationTests`・`FollowedPackTests`・`PackEditingTests`・`PackFileTests`・`WordPackTests`・`WelcomeTests`）を Dart のテストに写して合わせる。fixture は typle-r の `tests/fixtures/{records,packs,follow,pack-file}` と `default-interests.json`、typle-ipad の `migration/before-packs.json` を写す | 私の判断：これまでと同じ確かめ方 |
| 対象外 | Mac のメニュー・`Mac.strings`・スクリーンショット用の起動引数（Flutter は iOS・Android だけ）。アカウント由来のエラー文 | 私の判断 |

## 範囲外

- Flutter の Web・デスクトップ向け、ストアへの公開、署名の配布。
- アカウント・同期、保存先の間のコピー。
- 筆圧・書き順や字形の採点。
- 日本語・英語以外の表示言語。

## 作る人に任せること

- パッケージの版（作る時点の stable の Flutter と、それに合う版）。
- `lib/` の中の細かいファイルの分け方、ウィジェットの切り出し方。
- 画面ごとの細かい余白・アニメーション（Swift 版・Web 版を見て合わせる）。
- 結合テストで確かめる操作の細部。
