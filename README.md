# typle-flutter

Typle（タイピング練習アプリ）の規則を、Swift の TypleCore から Flutter / Dart へ移す学習用のリポジトリです。

## 構成

- `packages/typle_core` — 規則の本体（純粋な Dart。Flutter に依存しない）
- `app` — Flutter アプリ（iOS / Android）
  - `app/lib` の中身: `app`（起点）・`shell`（画面の枠と移動）・`design`（色・角丸）・`storage`（保存）・`state`（状態）・`home`（ホーム）・`welcome`（はじめにのツアー）・`practice`（練習）・`lists`（単語パック・単語リスト・公式パック・単語一覧）・`records`（練習記録とベスト）・`devices`（端末）・`settings`（一般・入力・関心）・`l10n`（文言）・`platform`
- `docs/superpowers` — 設計書と計画

pub workspace でまとめており、バージョンは各 `pubspec.yaml` の `version` に置きます。

## できること

- **ホーム**：今週のまとめ（回数・連続日数・正確率・時間と先週との差）、次に練習するリスト、苦手な単語、リスト別の練習の推移（グラフ）と前回との差、はじめての方へのご案内を出します。起動時の画面です。
- **画面の移動**：サイドバー（狭い幅ではメニューのドロワー）は Swift 版の `NavList` と同じ並びです。ホーム・練習・練習記録・ベスト記録、単語の節に「単語パック」（`/edit`）・「単語一覧」（`/words`）・「パックを作成」（`/packs/create`）、設定の節に「一般」・「入力」・「関心」（`/interests`）・「端末」。公式パック（`/packs/catalog`）・パックの編集（`/packs/edit/<id>`）・リストの作成と編集（`/create?pack=<id>`・`/edit/list/<id>`）は単語パックの枝の中で開きます。読み込み中は画面ごとの形の骨組みを出します。保存したことは画面の下に 4 秒のトーストで知らせ、作ったパックやリストは一覧で 2.4 秒緑にして指します。
- **はじめにのツアー**：保存したことがないときの最初に開きます。関心を選ぶと入門の公式パックが出て、選んだものをフォローし、そのまま練習を始められます。「あとで」で閉じると、入門の公式パック 3 つをフォローした状態でホームに行き、ツアーは開きません。動きを減らす設定のときは、見出しの打ち出しと入力の見本を止めます。
- **単語パック**：単語リストは「パック」にまとまり、リストには難易度（レベル）を 1 つ付けられます。単語パックの画面で、パックの名前・リスト名・カテゴリ・タグ・単語で探し、カテゴリとタグで絞り、名前・単語数・最近練習した順・追加した順に並べます。パックを開くと中のリストが並び、練習・編集・CSV の書き出し・複製・削除ができます。
  - 自作のパック：作成・編集（名前・説明・カテゴリ・タグ、入れるリストと順）・複製・書き出し・削除。自作のリストは 150 件まで。
  - フォロー中の公式パック：単語は保存せず、毎回アプリの中の公式パックの最新を読みます。編集・削除はできず、複製（自作のパックになる）・書き出し・フォロー解除だけです。フォロー解除はそのパックの記録も消えるので、確かめてから行います。
- **パックファイル**：パックを `<パック名>.typle-pack.json`（Web 版・Swift 版と同じ形。`JSON.stringify(value, null, 2)` とバイトまで同じ）に書き出して共有シートに渡し、単語パックの画面の「ファイルから取り込む」で新しいパックとして足します。1 MiB を超えるファイルは読む前に断り、壊れたファイル・上限を超えるファイルは理由を出して何も保存しません。同じ名前のパックがあれば（2）（3）…を付けます。
- **公式パック**：単語パックの画面の「公式パック」で、アプリに入っている公式パックをフォローします（200 個まで）。関心に合うパックは先に別の節に出ます。中身は typle-r の `src/lib/packs` から作った `packages/typle_core/lib/src/resources/catalog_json.g.dart` で、直接書き換えません（下の「公式パックを Web 版に合わせる」）。
- **関心**：設定の「関心」で、言語・プログラミングなどの関心とその子を選ぶと、すぐ保存します。合う公式パックにはフォローしているかのスイッチが付き、まとめてフォロー・フォロー解除できます（解除は確かめてから）。関心を選んだことがなければ、すべてを選んでいる扱いです。
- **単語一覧**：パックとレベルで選んだリストの単語を表で見ます（番号・打つ文字・表示・補足）。広い幅では左にリストの選択、狭い幅では下のシートで選びます。そこから練習・編集に移れます。
- **単語リストの CSV**：リストの編集で CSV を取り込み（1 MiB・1000 語まで）、書き出しは共有シートから保存・送信します。
- **Handwriting**：練習で「Handwriting」を選ぶと、書いて練習できます。書き方は 2 つです。
  - 画面に書く：指やペンで練習欄に書き、手を止めて 0.8 秒たつと ML Kit（Digital Ink Recognition）が黙って読み取り、合えば次へ進みます。
  - OS の手書き入力：練習欄の `TextField` にそのまま書きます（iPad のスクリブル、Android の手書きキーボードやペン入力）。
  - モデルのダウンロード：「画面に書く」は言語ごとのモデルを最初に一度ダウンロードします（1 言語で数十 MB）。ダウンロードできない、またはその言語を読めないときは「OS の手書き入力」だけになります。
  - 対応言語：en・ja・zh-Hans（`zh-Hani-CN`）・zh-Hant（`zh-Hani-TW`）・ko・fr・de・es・ru・cs。対応表は `mlKitLanguageTag`（`app/lib/platform/handwriting_recognizer.dart`）です。
- **入力の設定**：サイドバーの「入力」で、次の 2 つを切り替えます。切り替えたら練習中でも次の 1 キーから効きます（Handwriting の判定にも同じ設定を使います）。
  - 特殊文字の簡易入力：é を e、ß を ss、キリル文字を sh などのラテン文字で打てます。単語の下に、その単語で使える対応が出ます。
  - 大文字・小文字を区別しない
  - 同じ画面に、簡易入力の対応表（ラテン文字・ß・¿・キリル文字）とかなのローマ字の対応表があります。
- **思い出して打つ**：練習の上の切り替えで、答えを隠して打ちます。単語の文字は「＿」で隠れ、意味や読みなどの手がかりだけが出ます。「答えを見る」で見ると、残りの文字をミスに数えます。記録とベストは普通の練習と分けて残ります。練習中は切り替えられません（Handwriting のときは出ません）。
- **間違えた単語と復習**：結果に、間違えた単語を表で出します（単語・意味・どう間違えたか・回数。最初の誤打に赤い下線）。「間違えた n 語だけ練習する」で、その語だけをもう一度練習できます。この復習は記録せず、ベストとも比べません。もう一度や Esc で、リスト全体に戻ります。
- **苦手な単語**：ホームに、最近の記録で間違えた単語をリストごとに出します（最大 3 リスト、各 6 語）。「苦手な単語だけ練習」で、その語だけを記録なしで練習します。終わると結果がリストに残り、正しく打てた語は苦手から外れます（Handwriting の回は数えません）。
- 練習（タイピング。リストはパックとレベルで選ぶ）・リストの編集（パック・レベル・手書きの印）・練習記録・ベスト記録・端末・一般（表示言語・外観）。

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

## 公式パックを Web 版に合わせる

公式パック（`catalog_json.g.dart`）とローマ字の表（`romaji_json.g.dart`）は typle-r から作ります。typle-r の `tests/fixtures` の写しも同時に作り直します。

```sh
node scripts/sync-from-typle-r.mjs ../typle-r   # packages/typle_core に書く
```

移行の fixture（`before-packs.json`）は typle-r の隣の typle-ipad から写します（別の場所なら第 3 引数で渡します）。typle-ipad がなければ、写さずに警告だけ出します。

## Node から作る Unicode の表

`packages/typle_core` の次の表は Node（ICU）から作ります。手で直しません。Node を上げたときなどに作り直します。

```sh
node scripts/gen-nfc-pairs.mjs > packages/typle_core/lib/src/nfc_pairs.dart        # NFC の合成
node scripts/gen-latin-bases.mjs > packages/typle_core/lib/src/latin_bases.dart    # 記号付きのラテン文字の基底
node scripts/gen-collation.mjs   # 名前の並び（Web の Intl.Collator）の表と、その期待値の fixture
```

`gen-collation.mjs` は `lib/src/resources/collation_tables.g.dart`（ja と en の照合の表）と、
`test/fixtures/collation_names.json` を `Intl.Collator(locale, {numeric: true})` で並べた
`test/fixtures/collation_order.json` を書きます。表の先頭に Node・ICU の版を書きます。並べたい名前を足すときは
`collation_names.json` に足してから作り直します。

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
