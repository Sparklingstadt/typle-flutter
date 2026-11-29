# typle-flutter

- 出力・ドキュメント・コミットメッセージは日本語。
- コミットの末尾に `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` を付ける。
- `typle_core` の依存は Dart 標準ライブラリと `collection` のみ（dev: `test`、`timezone`）。Flutter に依存しない。
- バージョンは pubspec の `version` に置く。GitHub Release の自動化はしない。
- 元の規則は `../typle-ipad` の Swift TypleCore。挙動を変えず移す。
