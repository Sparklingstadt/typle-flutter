# Web 版（typle-r）との照合メモ（2026-11-30）

調べたもの：typle-r `main`（`8aad27e6`、package.json は 2.71.1）と、Flutter `feat/catch-up`（`app/lib`、`packages/typle_core`）。
Swift 版は文脈としてだけ見た。コードは変えていない。typle-r のパスは `src/` からの相対。

typle-r の画面の対応：「単語パック」画面は `/edit`（`app/(workspace)/edit/page.tsx`＋`components/WordLists/ListManager.tsx`）。
「単語一覧」は `/words`。関心は `/interests`（サイドバーの「設定」グループ、`components/Sidebar/navigation.ts:23`）。

## 一覧

| # | 点 | Web | Flutter 今 | 違う？ | 必要な変更 | 大きさ |
|---|----|-----|-----------|--------|------------|--------|
| 1 | パック画面の空の状態のボタン | 左から「公式パックをフォローする」（主）、「単語リストを作成」（枠）、「ファイルから取り込む」（枠、`PackFileInput`）の 3 つ。「パックを作成」は出ない（`EmptyLists.tsx:20-24`、`ListManager.tsx:79`、文言 `wordLists.empty.catalogLink`・`manager.createList`・`manager.importFile`）。「パックを作成」は練習画面の一覧脇（`practice.aside.create`、`ListChooserAside.tsx:46`）にある | 同じ 3 つを同じ順（`packs_page.dart:778-803`）。取り込みの印だけ `file_download_outlined`（Web は `Upload`＝上向き） | ほぼ同じ（印だけ違う） | 任意：印を `Icons.file_upload_outlined` にする（`packs_page.dart:797`）。計画書の「パックを作成」は誤り | XS |
| 2 | フォロー中パックのメニュー | 練習、コピー（複製、上限内のみ）、書き出す、区切り、フォロー解除。編集・リストを追加・削除は出ない（`PackRow.tsx:90-107`）。フォロー中パックのリストの行メニューは次の 12 | 同じ（`pack_rows.dart:458-505`、`packs_page.dart:667-669`） | 同じ | なし | - |
| 3 | 自作リストの行メニュー | 行の外に「練習」「編集」のボタン。メニューは（狭い幅だけ「このリストを練習」）、練習記録があるときだけ「ベスト記録を見る」「練習記録を見る」、区切り、CSVエクスポート、複製、区切り、削除（`ListRow.tsx:77-110`）。記録が 0 件なら「練習記録を見る」は出ない | 同じ順。記録ありのときだけ rankings・records（`pack_rows.dart:666-700`） | 同じ | なし | - |
| 4 | 設定の関心 | 設定（`/settings`）は言語とセッション（サインアウト）だけ。関心のカードも、関心から公式パックを追加する入口も、ツアーを開き直す入口もない（`app/settings/page.tsx`）。関心は別ページ `/interests`（`InterestSettings`＋`InterestPacks`）で、ツアーは初回だけ（`useWelcomeRedirect`、`lib/welcome.ts`）で `/welcome` に戻る入口はない | 一般に関心のカードはない（`general_page.dart:12-14`）。ナビに「関心」がある（`nav_list.dart:19`） | 同じ | なし。参考：一般に「外観」カードがある（`general_page.dart:60`）。Web の外観は設定ではなくナビ側の ThemeSwitcher。Flutter だけの追加で、どちらでもよい | - |
| 5 | CSV 取り込みで名前が空のとき | 名前を入れるのは取り込みが成功した後。ダイアログの中で置き換え／追加を選んで確定→`load()` が 1000 語の上限を調べ、超えると `importTooManyRows` を投げて名前はそのまま（ダイアログも開いたまま）→成功したときだけ `setName(value => value.trim() ? value : filename)`（`WordListEditor.tsx:189-193`、`useWordDraft.ts:47-53`）。取り消しても名前は変わらない。名前は拡張子 `.csv` を外し、200 字で切る（`WordListImport.tsx:70`） | 確認と上限の前に名前を入れる（`list_editor_page.dart:162-167` → 確認 168 → 上限は `importWords` 179）。取り消しても、上限で失敗しても名前が変わったまま | 違う | 名前を入れる処理を `_update(_draft.importWords(...))` が成功した後へ移す（取り消しの `return` と `TypleError` では入れない）。そのとき `_draft.name.trim().isEmpty` を見直し、200 字で切る。拡張子は Web は `.csv` だけを外す。Flutter は TSV も読むので、今の「最後の拡張子を外す」でよい | S |
| 6 | ツアーで 2 番目から関心へ戻るときの追加エラー | 戻っても出たまま。エラーはワークスペースの `error`（`useWordLists.tsx:100`）で、ステップの上に出す（`WelcomeTour.tsx:149`）。`setStep('interests')` は消さない。消えるのは次の保存の成功か再読み込みの成功のとき（`useWordLists.tsx:75,92`） | 出たまま。`_goTo` は `_error` に触らない（`welcome_page.dart:65-73`）。消すのは追加の開始と「あとで」だけ | 同じ | なし | - |
| 7 | 「練習記録を見る」で端末の絞り込み | リセット。リンクは `/records?list=<id>`（`ListRow.tsx:73`）で端末は URL にない（`useRecordFilter.ts`）。ページを開くと端末は全部 | リセット（`records_page.dart:54-55,117-118`） | 同じ | なし。参考：Web の記録は「パック」の絞り込みもある（`RecordHistory.tsx:49`）。Flutter は未実装でこの範囲外 | - |
| 8 | 練習のリスト選び | パックごとにまとめる。1 リストだけのパックは行そのもの、複数なら開いてレベルを選ぶ（`WordListOptions.tsx`）。カテゴリの絞り込みがある（`CategorySelect`、カテゴリが 1 つもないときは出ない）。検索の入力欄の案内は「リスト名・カテゴリ・タグで絞り込む」（`practice.picker.filter`、英語 `Filter by list name, category or tag`）。実際の一致はパック名・リスト名・グループ・カテゴリ・タグ・単語（`packOverview.ts:matchesPackQuery`、`listOverview.ts:matchesQuery`）。サイドの一覧の aria は「単語リストをリスト名・カテゴリ・タグで絞り込む」 | パックとレベル、カテゴリあり（`list_picker_sheet.dart`）。入力欄の案内は `wordListsManagerSearch`＝「パック名・リスト名・カテゴリ・タグ・単語で検索」（同 928 行） | 案内の文言だけ違う | 928 行の `filterHint` を `l.wordListsWordsFilter`（「リスト名・カテゴリ・タグで絞り込む」、既にある）にする。コメント（926-927）も直す。`practicePickerFilter`（「リスト名で絞り込む」）は使っていないので、消すかそのまま | XS |
| 9 | 単語一覧のフォロー中リストの「編集」 | 出る。`WordsView.tsx:100` は条件なしで `editListPath` へのリンクを出す。開くと `/edit?list=` が公式パックの注意（`errors.packFollowed`）と戻る道を出す（`edit/page.tsx:62-65`） | 出さない（`words_page.dart:399-409`）。ただしエディタ側は既にフォロー中を注意の画面にする（`list_editor_page.dart:398-404`） | 違う | `words_page.dart:400` の `if (!followed)` を外し、406 行のコメントも消す。`followed` 引数が他で使われていなければ整理する | XS |
| 10 | パックエディタの保存・取り消しの帯 | 画面の下に貼り付く（`sticky bottom-0`、広い幅は `bottom-4` で角丸の浮いた帯）（`PackEditor.tsx:103`）。単語リストエディタも同じ（`WordListSaveBar.tsx:21`） | フォームの最後の `Container`（`pack_editor_page.dart:533,1093`、リストエディタは `list_editor_page.dart:500,939`）。スクロールすると見えなくなる | 違う | 帯を `TyplePage` のスクロールの外（`Column` の下か `Scaffold.bottomNavigationBar` 相当）に出して下に固定する。広い幅は余白と角丸と影を付ける。2 つのエディタで共通のウィジェットにする。キーボードを出したときに隠れないか確認する | M |
| 11 | 名前での並べ替え | `Intl.Collator(locale, { numeric: true })`（`packOverview.ts:50`、`listOverview.ts:43,90`）。同点は新しい順。ランキングと記録のパックの順は `localeCompare(locale)`（数字の扱いなし、`rankings.ts:55`、`packRecords.ts:37`）。`locale` は表示言語 | 小文字にして UTF-16 の順＋数字を数として比べる（`support.dart:50-80`、使う所は `pack_overview.dart:101,239`、`word_lists.dart:263`、`rankings.dart:135`）。コード単位の比較で、ロケールの順序ではない | 違う | 文字の並びを近づける。Dart に ICU の Collator はないので、次のどちらか。(a) `compareNames` の比較キーを「全角半角を畳む（NFKC）→ カタカナをひらがなへ → 濁点などの記号を外す → 小文字」にして、数字は今のとおり数として比べる。(b) ネイティブの照合を呼ぶパッケージを足す。（2026-11-30 追記：この見立ては誤り。ICU の ja は漢字を JIS X 0208 の順に並べる。Fix round 1 で Node の ICU から表を作って合わせた。plan7-rulings を見る）差が出るのは、ひらがなとカタカナ、全角と半角、アクセント付きの文字、記号の順 | M |
| 12 | フォロー中のリストメニューの「コピー」 | 出ない。リストの行は `readOnly` のとき複製を出さない（`ListRow.tsx:104-107`）。ただしフォロー中の「パック」のメニューには「複製」が出る（`PackRow.tsx:97`）。上限は `own + lists > MAX_LISTS` で隠す | リストの行は readOnly で複製を出さず、パックのメニューは出す（`pack_rows.dart:667-700`、`packs_page.dart:667`） | 同じ | なし | - |

## 違う点のまとめ

1. 5（CSV 取り込みの名前）：名前を入れるのを、確認と上限の後（成功したとき）にする。S。
2. 8（練習のリスト選びの入力欄の案内）：`wordListsWordsFilter` を使う。XS。
3. 9（単語一覧のフォロー中リストの「編集」）：出す。XS。
4. 10（保存・取り消しの帯）：下に固定する（パックエディタ、できればリストエディタも）。M。
5. 11（名前の並べ替え）：ロケール照合に近づける。M。
6. 1：印だけ（任意）。

## 補足

- 1 の計画書の「パックを作成」：Web では練習画面の一覧脇のボタン（`practice.aside.create`）の文言で、空の状態のものではない。空の状態の「単語リストを作成」は Web と一致している。
- 5 の Web は CSV だけ（`IMPORT_ACCEPT = '.csv'`、`wordFormat.ts:13`）で、TSV は読まない。Flutter の TSV は Flutter だけの追加。
- 8 の一致の範囲は Flutter も同じ（`matchesPackQuery`・`matchingListIds` を `typle_core` に持つ）ので、案内の文言を直すだけで足りる。
