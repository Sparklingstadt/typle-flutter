# typle-flutter

Typle（タイピング練習アプリ）の規則を、Swift の TypleCore から Flutter / Dart へ移す学習用のリポジトリです。

## 構成

- `packages/typle_core` — 規則の本体（純粋な Dart。Flutter に依存しない）
- `app` — Flutter アプリ（iOS / Android）
  - `app/lib` の中身: `app`（起点）・`shell`（画面の枠と移動）・`design`（色・角丸）・`storage`（保存）・`state`（状態）・`home`（ホーム）・`welcome`（はじめにのツアー）・`practice`（練習）・`lists`（単語リスト）・`records`（練習記録とベスト）・`devices`（端末）・`settings`（一般）・`l10n`（文言）・`platform`
- `docs/superpowers` — 設計書と計画

pub workspace でまとめており、バージョンは各 `pubspec.yaml` の `version` に置きます。

## できること

- **ホーム**：今週のまとめ（回数・連続日数・正確率・時間と先週との差）、次に練習するリスト、リスト別の練習の推移（グラフ）と前回との差、はじめての方へのご案内を出します。起動時の画面です。
- **はじめにのツアー**：保存したことがないときの最初に開きます。関心を選ぶと入門の公式パックが出て、チェックしたものを単語リストに追加し、そのまま練習を始められます。「あとで」で閉じると印を残して開きません。あとから「一般」の「関心から公式パックを追加」で、既存のリストを残したまま後ろに足せます。動きを減らす設定のときは、見出しと入力の見本を止めます。
- **単語リストの CSV**：リストの編集で CSV を取り込み（1 MiB・1000 語まで）、書き出しは共有シートから保存・送信します。
- **Handwriting**：練習で「Handwriting」を選ぶと、書いて練習できます。書き方は 2 つです。
  - 画面に書く：指やペンで練習欄に書き、手を止めて 0.8 秒たつと ML Kit（Digital Ink Recognition）が黙って読み取り、合えば次へ進みます。
  - OS の手書き入力：練習欄の `TextField` にそのまま書きます（iPad のスクリブル、Android の手書きキーボードやペン入力）。
  - モデルのダウンロード：「画面に書く」は言語ごとのモデルを最初に一度ダウンロードします（1 言語で数十 MB）。ダウンロードできない、またはその言語を読めないときは「OS の手書き入力」だけになります。
  - 対応言語：en・ja・zh-Hans（`zh-Hani-CN`）・zh-Hant（`zh-Hani-TW`）・ko・fr・de・es・ru・cs。対応表は `mlKitLanguageTag`（`app/lib/platform/handwriting_recognizer.dart`）です。
- 練習（タイピング）・単語リスト・練習記録・ベスト記録・端末・一般（表示言語・外観・ローマ字の対応表）。

## 起動

```sh
cd app && flutter run
```

### 見本データ

見本のリスト・記録を入れて起動します。

```sh
cd app && flutter run --dart-define=TYPLE_DEMO=true
```

## 文言

文言は typle-ipad の文字列から作ります。

```sh
git -C ../typle-ipad fetch
node scripts/strings-to-arb.mjs ../typle-ipad --ref origin/main
cd app && flutter gen-l10n
```

`--ref` を付けると、typle-ipad の作業ツリーではなくその git の版（`origin/main`）から読みます。
en の複数形は `Localizable.stringsdict`（one/other）を ICU の plural にして取り込みます。ja は stringsdict を持たないので `other` だけです。

上書き・追加は `scripts/l10n-overrides.json` に書きます。

## 確認のコマンド

```sh
flutter pub get                                  # ルートで
cd packages/typle_core && dart test
cd app && flutter test && flutter analyze
dart format --output=none --set-exit-if-changed packages/typle_core app/lib app/test app/integration_test
cd app && flutter build apk --debug
cd app && flutter build ios --simulator --no-codesign
cd packages/typle_core && TYPLE_R=../../../typle-r dart test   # typle-r と突き合わせる場合
```

## 結合テスト

はじめにのツアーを通しで確かめる結合テスト（`app/integration_test/welcome_tour_test.dart`）です。エミュレーターかシミュレーターを起動してから流します。

```sh
cd app && flutter test integration_test/welcome_tour_test.dart -d <デバイスID>   # iPad シミュレーターでも Android エミュレーターでも同じ
flutter devices                                                                  # デバイス ID の一覧
```

## CI

GitHub Actions（`.github/workflows/ci.yml`）が、PR と main への push で次を流します。

- `test`（ubuntu）：format の確認（`app/integration_test` を含む）・`flutter analyze`・`dart test`（typle_core）・`flutter test`・`flutter build apk --debug`
- `ios`（macos）：`flutter build ios --simulator --no-codesign`
- `integration-android`（ubuntu）：KVM を有効にし、Android エミュレーター（API 34、google_apis、x86_64）で結合テストを流す

iOS の結合テストは CI では流さず、手元のシミュレーターで確かめます。
