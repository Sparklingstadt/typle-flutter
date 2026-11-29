# typle-flutter

Typle（タイピング練習アプリ）の規則を、Swift の TypleCore から Flutter / Dart へ移す学習用のリポジトリです。

## 構成

- `packages/typle_core` — 規則の本体（純粋な Dart。Flutter に依存しない）
- `app` — Flutter アプリ（iOS / Android）
- `docs/superpowers` — 設計書と計画

pub workspace でまとめており、バージョンは各 `pubspec.yaml` の `version` に置きます。

## 確認のコマンド

```sh
flutter pub get                                  # ルートで
cd packages/typle_core && dart test
cd app && flutter test && flutter analyze
cd packages/typle_core && TYPLE_R=../../../typle-r dart test   # typle-r と突き合わせる場合
```
