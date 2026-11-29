# typle-flutter

Typle（タイピング練習アプリ）の規則を、Swift の TypleCore から Flutter / Dart へ移す学習用のリポジトリです。

## 構成

- `packages/typle_core` — 規則の本体（純粋な Dart。Flutter に依存しない）
- `app` — Flutter アプリ（iOS / Android）
  - `app/lib` の中身: `app`（起点）・`shell`（画面の枠と移動）・`design`（色・角丸）・`storage`（保存）・`state`（状態）・`practice`（練習）・`lists`（単語リスト）・`records`（練習記録とベスト）・`devices`（端末）・`settings`（一般）・`l10n`（文言）・`platform`
- `docs/superpowers` — 設計書と計画

pub workspace でまとめており、バージョンは各 `pubspec.yaml` の `version` に置きます。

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
node scripts/strings-to-arb.mjs ../typle-ipad
cd app && flutter gen-l10n
```

上書き・追加は `scripts/l10n-overrides.json` に書きます。

## 確認のコマンド

```sh
flutter pub get                                  # ルートで
cd packages/typle_core && dart test
cd app && flutter test && flutter analyze
dart format --output=none --set-exit-if-changed packages/typle_core app/lib app/test
cd app && flutter build apk --debug
cd app && flutter build ios --simulator --no-codesign
cd packages/typle_core && TYPLE_R=../../../typle-r dart test   # typle-r と突き合わせる場合
```
