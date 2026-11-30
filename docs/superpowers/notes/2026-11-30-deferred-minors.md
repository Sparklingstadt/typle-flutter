# 計画3・4で後回しにした軽微な指摘（2026-11-30 に拾い直したもの）

各タスクのレビューと最終レビューで「マージ後でよい」とした指摘。計画5の片付けの元にする。ファイル名・行は当時のもの。直す前に今のコードで確かめる。

## ふるまいに関わるもの（先に直す）

- **取り込みで名前が先に変わる**（2026-11-30 に直した：Web 版と同じく取り込めたときだけ名前を入れる）（lists/list_editor_page.dart の `_import`）：CSV を取り込むとき、置き換え・後ろに足すの確認と 1000 語の確認の前に、空の名前へファイル名を入れている。キャンセルや `importTooManyRows` のあとも名前だけ変わったまま残る。行を変えないときは名前も変えない。`await _askImport` のあとに `mounted` の確かめもない。
- **ツアーの「あとで」が二度押せる**（welcome/welcome_page.dart の `_later`）：押し続けると `dismissWelcome` が重なる。`dismissWelcome` が失敗したときの扱いもない。数字のキーを `event.character` から読んでいる（`LogicalKeyboardKey.digit1` などで読む）。関心に戻ったあともエラーの帯が残る。
- **書き出しの二度押し**（lists/lists_page.dart の `_export`）：共有シートが出る前にもう一度押すと二重に共有する。`on Exception` で `Error` を逃す。file_share.dart のコメント（毎回新しいフォルダ）が実装（決まった typle-share）と違う。
- **一般の「公式パック」が読み込み前に押せる**（settings/general_page.dart）：Swift 版は document が nil のあいだ無効。
- **手書き：マウスでボタンを押したあと Return で判定できない**（practice/widgets/writing_practice.dart）：Swift 版は Return がいつも判定のショートカット。ボタンの操作のあと、焦点をキャンバスの Return の受け口に戻す。
- **手書き：モデルを入れた直後に案内カードと押せるボタンが一瞬出る**（writing_practice.dart の `ref.invalidate` のあと）：provider が true になるまで「ダウンロード中」を保つ。
- **手書き：失敗の文と `practice.writing.unsupported` が別**：同じ趣旨の文が2つ並ばないか確かめ、1つにまとめる。
- **練習の画面：build の中で状態を書き換えている**（practice/practice_page.dart）：モードの同期を `ref.listen` か post-frame に移す。方法の切り替えで restart が設定の保存より先に走る順も直す。
- **手書きの欄**（practice/widgets/writing_canvas.dart）：書いている途中で欄が消えたとき `onStrokeEnd` を呼ばない。マウスの右ボタンでも線が引ける（主ボタンだけにする）。`ClipRRect` が 2px の枠の内側に収まっていない。`shouldRepaint` が常に true。
- **認識の口**（platform/handwriting_recognizer.dart）：`dispose` のあとの `recognize` が閉じない認識器を作り直す。

## テストを足すもの

- ホーム：連続日数・正確率と時間の増減・次に練習するリストの理由の文を確かめる（今の `find.text('3')` は意味がない）。`_Stat` と「はじめての方へ」のカードの読み上げ（Semantics）。375 pt で「見本」の印が切れないか。
- 一般から開いたツアーの「あとで」。
- 設定：`setDeviceId` のあとも writing・writingMethod が残る。知らない `writingMode` の値。
- 練習：`pause` がタイピングでは何もしない。始めたあとに端末を選び直しても記録の端末が変わらない。
- 手書きの欄：点を描く・罫線・色。指1を離して指2が残っているとき。
- 手書きの練習：書き方を変えると線と待ちが消える。dispose 後に届いた結果を捨てる。判定の時刻が押した時刻。判定の読み取りの途中に線を足すと捨てる。
- 練習の画面の手書き：LiveStats の項目、切り替えの経路の抜け。
- 結合テスト：q の前に「文字目」が出ていない、in のあとも手引きが inu のまま。テストの ProviderContainer を閉じる。

## 受け入れて、直さないもの

- `.txt` を選べるが取り込めない（Swift 版と同じ。拡張子の一覧は Swift に合わせて変えない）。
- CI の AVD のキャッシュ・起動の待ち時間（今は通っている。遅くなったら考える）。
