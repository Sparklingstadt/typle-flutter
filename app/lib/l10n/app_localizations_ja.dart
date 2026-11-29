// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get commonClearSearch => '検索をクリア';

  @override
  String get commonClose => '閉じる';

  @override
  String get commonDeleteConfirm => '削除する';

  @override
  String get commonFormAdd => '追加する';

  @override
  String get commonFormCancel => 'キャンセル';

  @override
  String get commonFormSave => '変更を保存';

  @override
  String get commonLoading => '読み込み中…';

  @override
  String get commonOn => 'オン';

  @override
  String get commonOff => 'オフ';

  @override
  String get commonRetry => '再試行';

  @override
  String get dashboardTitle => '練習の状況';

  @override
  String get dashboardSourceLocal => 'このアプリに保存された記録から集計しています。';

  @override
  String get dashboardPractice => '練習する';

  @override
  String get dashboardCreate => 'リストを作成';

  @override
  String get dashboardWeekTitle => '今週のまとめ';

  @override
  String dashboardWeekDescription(String p0, String p1) {
    return '$p0〜$p1の記録です。増減は、先週の同じ曜日・時刻までの記録と比べています。';
  }

  @override
  String get dashboardWeekCount => '今週の練習';

  @override
  String dashboardWeekCountUnit(int p0) {
    String _temp0 = intl.Intl.pluralLogic(p0, locale: localeName, other: '回');
    return '$_temp0';
  }

  @override
  String get dashboardWeekStreak => '連続練習';

  @override
  String dashboardWeekStreakUnit(int p0) {
    String _temp0 = intl.Intl.pluralLogic(p0, locale: localeName, other: '日');
    return '$_temp0';
  }

  @override
  String dashboardWeekAccuracy(int p0) {
    return '平均正確率（直近$p0回）';
  }

  @override
  String get dashboardWeekTime => '今週の練習時間';

  @override
  String get dashboardWeekPractisedToday => '今日も練習済み';

  @override
  String dashboardWeekStreakNext(int p0) {
    return '今日練習すると$p0日目';
  }

  @override
  String get dashboardWeekNoComparison => '比べる記録がまだありません';

  @override
  String get dashboardWeekNoAccuracy => '正確率のある記録がありません';

  @override
  String dashboardWeekTimes(int p0) {
    return '$p0回';
  }

  @override
  String get dashboardWeekSameAsLastWeek => '先週と同じ';

  @override
  String dashboardWeekMoreThanLastWeek(String p0) {
    return '先週より $p0多い';
  }

  @override
  String dashboardWeekLessThanLastWeek(String p0) {
    return '先週より $p0少ない';
  }

  @override
  String dashboardChangeSame(String p0, String p1) {
    return '$p0$p1と同じ';
  }

  @override
  String dashboardChangeDifferent(String p0, String p1, String p2) {
    return '$p0$p1より $p2';
  }

  @override
  String get dashboardChangeLatest => '最新の記録は、';

  @override
  String dashboardChangeRecentAverage(int p0) {
    return '直近$p0回の平均は、';
  }

  @override
  String get dashboardChangePreviousLatest => 'その前の記録';

  @override
  String dashboardChangePreviousAverage(int p0) {
    return 'その前の$p0回';
  }

  @override
  String dashboardChangeSlower(String p0) {
    return '$p0 秒遅い';
  }

  @override
  String dashboardChangeFaster(String p0) {
    return '$p0 秒速い';
  }

  @override
  String dashboardChangePointsUp(String p0) {
    return '+${p0}pt';
  }

  @override
  String dashboardChangePointsDown(String p0) {
    return '−${p0}pt';
  }

  @override
  String get dashboardNextTitle => '次に練習するリスト';

  @override
  String dashboardNextDescription(int p0, int p1) {
    return 'まだ練習していないリスト、$p0日以上練習していないリスト、直近の正確率が$p1%未満のリストを最大3件表示します。';
  }

  @override
  String get dashboardNextAllPractised => 'どのリストも最近練習できています。';

  @override
  String dashboardNextWords(int p0) {
    return '$p0 単語';
  }

  @override
  String dashboardNextLastPracticed(String p0) {
    return '最終練習 $p0';
  }

  @override
  String get dashboardNextNoRecords => '記録なし';

  @override
  String get dashboardNextNew => 'まだ練習していません';

  @override
  String dashboardNextStale(int p0) {
    return '$p0日間練習していません';
  }

  @override
  String dashboardNextLowAccuracy(int p0, String p1) {
    return '直近$p0回の正確率 $p1%';
  }

  @override
  String get dashboardNextPractice => '練習する';

  @override
  String get dashboardTrendsTitle => 'リスト別の推移';

  @override
  String get dashboardTrendsDescription =>
      '1単語あたりの秒数（低いほど速い）と正確率を、直近20回まで表示します。所要時間を単語数で割っているので、リストを編集した前後でも比べられます。';

  @override
  String dashboardTrendsSummary(int p0, String p1) {
    return '$p0回 · 最終練習 $p1';
  }

  @override
  String get dashboardTrendsNeedTwo => '記録が2回以上になると推移を表示します。';

  @override
  String get dashboardTrendsPractice => '練習する';

  @override
  String get dashboardTrendsSpeed => '1単語あたりの秒数';

  @override
  String get dashboardTrendsAccuracy => '正確率';

  @override
  String dashboardTrendsSeconds(String p0) {
    return '$p0 秒';
  }

  @override
  String get dashboardTrendsLatest => '最新';

  @override
  String get dashboardTrendsNoChart => 'この項目のある記録が2回以上になると表示します。';

  @override
  String dashboardTrendsBest(String p0, String p1, String p2) {
    return 'ベスト記録：正確率 $p0・$p1 秒（$p2）';
  }

  @override
  String get dashboardTrendsNotRecorded => '未記録';

  @override
  String get homeWelcomeTitle => '自分の単語で、タイピング練習。';

  @override
  String get homeWelcomeDescription => '公式パックで練習を始めるか、覚えたい単語のリストを作成しましょう。';

  @override
  String get devicesTitle => '端末';

  @override
  String get devicesDescription =>
      '練習に使うキーボードを端末として登録します。「練習する」で選ぶと、どの端末で練習したかが記録に残ります。';

  @override
  String devicesUsage(int p0, String p1) {
    return '練習 $p0回 · 最終 $p1';
  }

  @override
  String get devicesNeverUsed => 'まだ練習していません';

  @override
  String get devicesListHeading => '登録済みの端末';

  @override
  String devicesCount(int p0) {
    return '$p0台';
  }

  @override
  String get devicesAdd => '端末を追加';

  @override
  String get devicesInUse => '使用中';

  @override
  String get devicesDefaultDetail => '登録しなくても使える端末です。名前の変更と削除はできません。';

  @override
  String devicesEditLabel(String p0) {
    return '$p0 を編集';
  }

  @override
  String devicesDeleteLabel(String p0) {
    return '$p0 を削除';
  }

  @override
  String devicesAdded(String p0) {
    return '端末「$p0」を追加しました。';
  }

  @override
  String devicesSaved(String p0) {
    return '端末「$p0」を保存しました。';
  }

  @override
  String devicesDeleted(String p0) {
    return '端末「$p0」を削除しました。';
  }

  @override
  String devicesDeleteTitle(String p0) {
    return '端末「$p0」を削除しますか？';
  }

  @override
  String devicesDeleteRemoval(String p0) {
    return '一覧から「$p0」を削除します。';
  }

  @override
  String devicesDeleteRecords(int p0) {
    return 'この端末で練習した$p0回分の記録は削除されず、練習した時点の端末名のまま残ります。';
  }

  @override
  String get devicesDeleteNoRecords => 'この端末で練習した記録はありません。';

  @override
  String get devicesEmptyTitle => '端末はまだ登録されていません';

  @override
  String get devicesEmptyDescription =>
      '登録した端末を「練習する」で選ぶと、どの端末で練習したかが記録に残り、端末ごとの記録を見比べられます。';

  @override
  String get devicesEmptyExample => '例：Magic Keyboard（JIS）、HHKB（US）';

  @override
  String get devicesCurrentHeading => '練習に使う端末';

  @override
  String get devicesCurrentChange => '変更';

  @override
  String devicesCurrentChangeLabel(String p0) {
    return '練習に使う端末を変更（現在：$p0）';
  }

  @override
  String get devicesCurrentPractice => '練習する';

  @override
  String get devicesCurrentNoteSelected =>
      '「練習する」で練習すると、この端末が記録に残ります。保存先ごとに覚えます。';

  @override
  String get devicesCurrentNoteUnselected =>
      '未選択のときは、練習記録に端末を残しません。保存先ごとに覚えます。';

  @override
  String get devicesChoiceNotSelected => '未選択';

  @override
  String get devicesNone => '未選択（端末を記録しない）';

  @override
  String get devicesDialogAddTitle => '端末を追加';

  @override
  String get devicesDialogEditTitle => '端末を編集';

  @override
  String get devicesDialogAddDescription => '練習に使う端末を登録します。';

  @override
  String get devicesDialogEditDescription => '表示する名前と配列・メモを変更します。';

  @override
  String get devicesDialogName => '端末名';

  @override
  String get devicesDialogNamePlaceholder => '例：Magic Keyboard';

  @override
  String get devicesDialogNameHelp => '練習画面の端末メニューと練習記録に表示されます。';

  @override
  String get devicesDialogLayout => '配列・メモ';

  @override
  String get devicesDialogOptional => '（任意）';

  @override
  String get devicesDialogLayoutPlaceholder => '例：JIS、US';

  @override
  String get devicesDialogLayoutHelp => '配列や設定の違いを書いておくと、記録を見比べるときの目印になります。';

  @override
  String get devicesDialogUse => '練習に使う端末にする';

  @override
  String get devicesDialogUseHelp => '「練習する」で練習したとき、この端末が記録に残ります。';

  @override
  String get formatDefaultDevice => 'デフォルト';

  @override
  String get formatNoDevice => '未記録';

  @override
  String get formatNoDeviceRecorded => '端末の記録なし';

  @override
  String formatDeviceWithLayout(String p0, String p1) {
    return '$p0（$p1）';
  }

  @override
  String formatDateWithWeekday(String p0, String p1) {
    return '$p0（$p1）';
  }

  @override
  String get formatHoursUnit => '時間';

  @override
  String get formatMinutesUnit => '分';

  @override
  String get formatSecondsUnit => '秒';

  @override
  String get formatUnitSpace => '';

  @override
  String get formatTimeSeparator => '';

  @override
  String get formatToday => '今日';

  @override
  String get formatYesterday => '昨日';

  @override
  String get listsCopySuffix => '（コピー）';

  @override
  String listsCopySuffixNumbered(int p0) {
    return '（コピー$p0）';
  }

  @override
  String get navOpenMenu => 'メニューを開く';

  @override
  String get navCloseMenu => 'メニューを閉じる';

  @override
  String get navHelp => 'ヘルプ';

  @override
  String get navGroupsPractice => '練習';

  @override
  String get navGroupsWordLists => '単語リスト';

  @override
  String get navGroupsSettings => '設定';

  @override
  String get navLinksHome => 'ホーム';

  @override
  String get navLinksPlay => '練習する';

  @override
  String get navLinksRecords => '練習記録';

  @override
  String get navLinksRankings => 'ベスト記録';

  @override
  String get navLinksEdit => '単語パック';

  @override
  String get navLinksCreate => 'パックを作成';

  @override
  String get navLinksGeneral => '一般';

  @override
  String get navLinksDevices => '端末';

  @override
  String get navLinksGuide => '使い方';

  @override
  String get navLinksAbout => 'Typleについて';

  @override
  String get navThemeLabel => 'ダークモード';

  @override
  String get navThemeToLight => 'ライトモードに切り替え';

  @override
  String get navThemeToDark => 'ダークモードに切り替え';

  @override
  String get storageLocal => 'このアプリに保存';

  @override
  String get practiceEmpty => 'まだパックがありません。公式パックをフォローするか、新しいパックを作りましょう';

  @override
  String get practiceStatsLabel => '練習中の記録';

  @override
  String get practiceStatsElapsed => '経過';

  @override
  String get practiceStatsSpeed => '速度';

  @override
  String get practiceStatsSpeedUnit => '打/分';

  @override
  String get practiceStatsAccuracy => '正確率';

  @override
  String get practiceStatsMistakes => 'ミス';

  @override
  String get practiceProgressLabel => '単語の進捗';

  @override
  String practiceProgressValue(int p0, int p1) {
    return '$p0 / $p1 語';
  }

  @override
  String practiceFeedbackMismatch(int p0) {
    return '$p0文字目が違います。正しい文字を入力してください。';
  }

  @override
  String get practiceFeedbackComposing => '変換中の文字は、確定してから判定します';

  @override
  String get practiceFeedbackRestart => '最初からやり直す';

  @override
  String practiceHeaderSwitchList(String p0) {
    return '単語リストを切り替える（現在: $p0）';
  }

  @override
  String practiceHeaderWordCount(int p0) {
    return '$p0語';
  }

  @override
  String get practiceHeaderRestart => '最初からやり直す';

  @override
  String get practiceHeaderRestartShort => 'やり直す';

  @override
  String get practiceHeaderLiveStats => '練習中の記録を表示';

  @override
  String get practiceWordTypeThis => '入力する文字';

  @override
  String get practiceWordResume => 'タップまたは任意のキーで再開';

  @override
  String get practiceWordPlaceholder => 'ここに入力';

  @override
  String get practiceUpcomingNext => '次の単語';

  @override
  String get practiceUpcomingLast => 'これが最後の単語です';

  @override
  String practiceUpcomingMore(int p0) {
    return 'ほか $p0 語';
  }

  @override
  String get practiceUpcomingShowAll => 'すべての単語を表示';

  @override
  String get practiceUpcomingDone => '（完了）';

  @override
  String get practiceUpcomingCurrent => '（入力中）';

  @override
  String get practiceAsideLists => '単語リスト';

  @override
  String get practiceAsideCreate => 'パックを作成';

  @override
  String get practiceAsideAllLists => 'すべてのリストから選ぶ';

  @override
  String get practiceAsideBest => 'ベスト記録';

  @override
  String get practiceAsideBestOrder => '正確率が高い順・同じなら速い順';

  @override
  String practiceAsideBestOrderAtCount(int p0) {
    return '正確率が高い順・同じなら速い順・今の$p0語の記録';
  }

  @override
  String get practiceAsideAllBest => 'すべてのベスト記録';

  @override
  String get practicePickerTitle => '単語リストを選ぶ';

  @override
  String get practicePickerDescription => '練習の途中で別のリストを選ぶと、中断してよいか確認します。';

  @override
  String get practicePickerFilter => 'リスト名で絞り込む';

  @override
  String get practicePickerNoMatch => '一致するリストがありません。';

  @override
  String get practiceSwitchTitle => '練習を中断しますか？';

  @override
  String practiceSwitchDescription(String p0, int p1, int p2, String p3) {
    return '「$p0」の進捗（$p1 / $p2 語）は記録されません。「$p3」に切り替えます。';
  }

  @override
  String get practiceSwitchContinue => '練習を続ける';

  @override
  String get practiceSwitchConfirm => '中断して切り替える';

  @override
  String get practiceDeviceHeading => '使用端末（練習の開始前だけ変更できます）';

  @override
  String practiceDeviceLabel(String p0) {
    return '使用端末：$p0';
  }

  @override
  String get practiceDeviceManage => '端末を管理';

  @override
  String get practiceResultTitle => 'おつかれさまでした！';

  @override
  String get practiceResultNewBest => '自己ベスト更新';

  @override
  String practiceResultCompleted(String p0) {
    return '練習完了：$p0';
  }

  @override
  String get practiceResultTime => '所要時間';

  @override
  String get practiceResultSeconds => '秒';

  @override
  String get practiceResultAccuracy => '正確率';

  @override
  String practiceResultMistakes(int p0) {
    return 'ミス $p0 文字';
  }

  @override
  String get practiceResultSpeed => '速度';

  @override
  String get practiceResultSpeedUnit => '打/分';

  @override
  String practiceResultCorrect(int p0) {
    return '$p0 文字';
  }

  @override
  String practiceResultFirstAtCount(int p0) {
    return '今の$p0語では最初の記録';
  }

  @override
  String get practiceResultFirstForList => 'このリストの最初の記録';

  @override
  String practiceResultFaster(String p0) {
    return 'ベスト比 −$p0 秒';
  }

  @override
  String get practiceResultBestByAccuracy => '正確率でベストを更新';

  @override
  String practiceResultBehind(String p0, String p1) {
    return 'ベストは $p0 秒・$p1%';
  }

  @override
  String practiceResultBehindNoAccuracy(String p0) {
    return 'ベストは $p0 秒・正確率未記録';
  }

  @override
  String get practiceResultSaveFailed =>
      '記録を保存できませんでした。結果はこの画面に残っています。通信状態を確認して再試行してください。';

  @override
  String get practiceResultRetry => '記録の保存を再試行';

  @override
  String practiceResultSaved(int p0) {
    return '練習記録を保存しました。このリストの $p0 位です。';
  }

  @override
  String get practiceResultSaving => '記録を保存しています…';

  @override
  String get practiceResultAgain => 'もう一度';

  @override
  String get practiceResultChooseList => '別のリストを選ぶ';

  @override
  String get practiceResultViewRecords => '記録を見る';

  @override
  String get practiceBestEmpty => 'まだ記録がありません。最後まで打つと、ここに上位5件が表示されます。';

  @override
  String practiceBestSeconds(String p0) {
    return '$p0 秒';
  }

  @override
  String get practiceBestNoAccuracy => '未記録';

  @override
  String practiceOptionsWithBest(int p0, String p1) {
    return '$p0語 · ベスト $p1 秒';
  }

  @override
  String practiceOptionsNoRecord(int p0) {
    return '$p0語 · 記録なし';
  }

  @override
  String get rankingsTitle => 'ベスト記録';

  @override
  String get rankingsIntro => '単語リストごとの自己ベストです。リストを選ぶと、上位の記録と所要時間の推移を表示します。';

  @override
  String get rankingsFilterDevice => '端末';

  @override
  String get rankingsFilterAllDevices => 'すべての端末';

  @override
  String get rankingsOrderAccuracy => '正確率を優先';

  @override
  String get rankingsOrderSpeed => '速さを優先';

  @override
  String get rankingsOrderNotesAccuracy => '正確率が高い順。同じ正確率なら速い順';

  @override
  String get rankingsOrderNotesSpeed => '速い順。同じ時間なら正確率が高い順';

  @override
  String rankingsFallback(int p0) {
    return '今の$p0語の記録がないため、すべての記録を比べています。';
  }

  @override
  String get rankingsListSearch => 'リストを検索';

  @override
  String rankingsListNoDeviceRecords(int p0) {
    return 'この端末の記録がないリスト（$p0）';
  }

  @override
  String rankingsListNoRecords(int p0) {
    return 'まだ記録のないリスト（$p0）';
  }

  @override
  String rankingsListWords(int p0) {
    return '$p0語';
  }

  @override
  String rankingsListNoMatch(String p0) {
    return '「$p0」に一致するリストはありません。';
  }

  @override
  String get rankingsListImproved => '更新';

  @override
  String rankingsListRuns(int p0) {
    return '$p0回';
  }

  @override
  String rankingsListSortLabel(String p0) {
    return '並び順：$p0';
  }

  @override
  String get rankingsListSortsRecent => '最近練習した順';

  @override
  String get rankingsListSortsName => '名前順';

  @override
  String get rankingsListSortsCount => '記録が多い順';

  @override
  String get rankingsDetailBack => 'リスト一覧';

  @override
  String rankingsDetailWords(int p0) {
    return '$p0語';
  }

  @override
  String rankingsDetailRecords(int p0) {
    return '記録 $p0回';
  }

  @override
  String rankingsDetailLastPracticed(String p0) {
    return '最終練習 $p0';
  }

  @override
  String get rankingsDetailViewRecords => '記録を見る';

  @override
  String get rankingsDetailPractice => 'このリストを練習';

  @override
  String get rankingsDetailNotPractisedTitle => 'まだ練習していません';

  @override
  String get rankingsDetailNotPractisedDescription =>
      '最後まで打つと、このリストの自己ベストと上位の記録がここに並びます。';

  @override
  String get rankingsDetailStatsBest => '自己ベスト';

  @override
  String rankingsDetailStatsBestNote(String p0, String p1) {
    return '$p0 · $p1';
  }

  @override
  String rankingsDetailStatsRecentAverage(int p0) {
    return '直近$p0回の平均';
  }

  @override
  String get rankingsDetailStatsSameAsBest => 'ベストと同じ';

  @override
  String rankingsDetailStatsBehindBest(String p0) {
    return 'ベストより $p0 秒遅い';
  }

  @override
  String get rankingsDetailStatsAccuracy => '平均正確率';

  @override
  String rankingsDetailStatsRecent(int p0) {
    return '直近$p0回';
  }

  @override
  String get rankingsDetailStatsRuns => '練習回数';

  @override
  String rankingsDetailStatsRunsUnit(int p0) {
    String _temp0 = intl.Intl.pluralLogic(p0, locale: localeName, other: '回');
    return '$_temp0';
  }

  @override
  String rankingsDetailStatsAtCount(int p0) {
    return '今の$p0語で練習';
  }

  @override
  String get rankingsDetailTrendTitle => '所要時間の推移';

  @override
  String rankingsDetailTrendRecent(int p0) {
    return '直近$p0回';
  }

  @override
  String get rankingsDetailTrendNeedTwo => '2回以上練習すると推移を表示します。';

  @override
  String get rankingsDetailTopTitle => '上位の記録';

  @override
  String get rankingsDetailTopAccuracy => '正確率を優先';

  @override
  String get rankingsDetailTopSpeed => '速さを優先';

  @override
  String rankingsDetailTopShown(int p0, int p1) {
    return '$p0 / $p1件';
  }

  @override
  String rankingsDetailTopShowTop(int p0) {
    return '上位$p0件だけ表示';
  }

  @override
  String rankingsDetailTopShowAll(int p0) {
    return 'すべて表示（$p0件）';
  }

  @override
  String get rankingsDetailColumnsRank => '順位';

  @override
  String get rankingsDetailColumnsDevice => '端末';

  @override
  String get rankingsDetailColumnsDate => '日時';

  @override
  String get recordsTitle => '練習記録';

  @override
  String get recordsIntro => 'これまでの練習を新しい順に表示します。リストごとの上位はベスト記録、推移はホームで見られます。';

  @override
  String get recordsFilterList => 'リスト';

  @override
  String get recordsFilterAllLists => 'すべてのリスト';

  @override
  String get recordsFilterDevice => '端末';

  @override
  String get recordsFilterAllDevices => 'すべての端末';

  @override
  String get recordsFilterClear => '絞り込みを解除';

  @override
  String recordsFilterCount(int p0) {
    return '$p0件';
  }

  @override
  String recordsFilterFilteredCount(int p0, int p1) {
    return '$p0件 / 全$p1件';
  }

  @override
  String get recordsFilterMenuAll => 'すべて';

  @override
  String recordsFilterMenuOption(String p0, int p1) {
    return '$p0（$p1）';
  }

  @override
  String get recordsColumnsTime => '時刻';

  @override
  String get recordsColumnsListDevice => 'リスト・端末';

  @override
  String get recordsColumnsDuration => '所要時間';

  @override
  String get recordsColumnsAccuracy => '正確率';

  @override
  String get recordsColumnsPerWord => '1語あたり';

  @override
  String get recordsColumnsMistakes => 'ミス';

  @override
  String recordsDayHeading(String p0, String p1) {
    return '$p0・$p1';
  }

  @override
  String recordsDaySummary(int p0, String p1) {
    return '$p0回・$p1';
  }

  @override
  String get recordsNote => '単語数・端末名は練習した時点のものです。';

  @override
  String get recordsRecallBadge => '思い出す';

  @override
  String get recordsRowBest => 'ベスト';

  @override
  String recordsRowWords(int p0) {
    return '$p0語';
  }

  @override
  String get recordsRowPerWordUnit => '秒/語';

  @override
  String recordsRowDeleteLabel(String p0, String p1) {
    return '$p0（$p1）の記録を削除';
  }

  @override
  String get recordsDeleteTitle => 'この練習記録を削除しますか？';

  @override
  String recordsDeleteDescription(String p0) {
    return '「$p0」の記録を1件削除します。';
  }

  @override
  String recordsDeleteDone(String p0, String p1) {
    return '「$p0」の練習記録（$p1）を削除しました。';
  }

  @override
  String get recordsEmptyTitle => 'まだ練習記録がありません';

  @override
  String get recordsEmptyDescription =>
      '「練習する」でリストを最後まで入力すると、所要時間・正確率・ミス・使った端末がここに残ります。';

  @override
  String get recordsEmptyPractice => '練習する';

  @override
  String get recordsFilteredEmptyTitle => '条件に合う記録はありません';

  @override
  String get recordsFilteredEmptyDescription => 'リストや端末の条件を変えてください。';

  @override
  String get settingsTitle => '一般';

  @override
  String get settingsDescription => 'Typleの表示と保存先に関する設定です。';

  @override
  String get settingsLanguageHeading => '表示言語';

  @override
  String get settingsLanguageDescription =>
      '画面に表示する言語を選びます。単語リストの内容や練習記録は変わりません。';

  @override
  String get settingsLanguageNote => '選んだ言語はこのアプリに保存されます。';

  @override
  String get settingsLanguageCurrent => '使用中';

  @override
  String get settingsLanguageNamesJa => '日本語';

  @override
  String get settingsLanguageNamesEn => 'English';

  @override
  String get settingsLanguagesJa => '日本語';

  @override
  String get settingsLanguagesEn => '英語';

  @override
  String get wordListsPageTitle => '単語パック';

  @override
  String get wordListsPageDescription =>
      '練習に使う単語パックを作成・編集します。リストをCSVで書き出すと、別の端末やアカウントで読み込めます。';

  @override
  String get wordListsPageNotFound => '開こうとした単語リストは見つかりません。削除された可能性があります。';

  @override
  String get wordListsPageEditTitle => '単語リストを編集';

  @override
  String get wordListsPageCreateTitle => '単語リストを作成';

  @override
  String wordListsPageEditDescription(int p0, String p1) {
    return '$p0語 · $p1';
  }

  @override
  String wordListsPageCreated(String p0) {
    return '「$p0」を作成しました。';
  }

  @override
  String wordListsPageDeleted(String p0) {
    return '「$p0」を削除しました。';
  }

  @override
  String get wordListsManagerHeading => '保存済みのパック';

  @override
  String get wordListsManagerCreate => '新しいパックを作成';

  @override
  String get wordListsManagerSearch => 'パック名・リスト名・カテゴリ・タグ・単語で検索';

  @override
  String wordListsManagerCountFiltered(int p0, int p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0件 / 全$p1件',
    );
    return '$_temp0';
  }

  @override
  String wordListsManagerCount(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0件',
    );
    return '$_temp0';
  }

  @override
  String wordListsManagerNoMatch(String p0) {
    return '「$p0」に一致するパックはありません。パック名・リスト名・カテゴリ・タグ・単語から探します。';
  }

  @override
  String get wordListsManagerCsvNote =>
      'CSVエクスポートは表示する単語・入力する文字・補足を保存します（練習記録は含みません）。作成・編集画面の「CSV・TSVを読み込む」で使えます。';

  @override
  String wordListsDeleteTitle(String p0) {
    return '「$p0」を削除しますか？';
  }

  @override
  String get wordListsDeleteWithRecords => '単語リストと、このリストの練習記録をすべて削除します。';

  @override
  String get wordListsDeleteListOnly => '単語リストを削除します。';

  @override
  String get wordListsOrderLabel => '並び順';

  @override
  String get wordListsOrderAdded => '追加した順';

  @override
  String get wordListsOrderPracticed => '最近練習した順';

  @override
  String get wordListsOrderName => '名前順';

  @override
  String get wordListsOrderWords => '単語が多い順';

  @override
  String get wordListsEmptyTitle => '単語リストはまだありません';

  @override
  String get wordListsEmptyDescription =>
      '練習したい単語と、正解として入力する文字を登録します。CSVファイルから読み込むこともできます。';

  @override
  String get wordListsRowSeparator => '・';

  @override
  String wordListsRowMore(String p0, int p1) {
    return '$p0 ほか$p1語';
  }

  @override
  String wordListsRowWordCount(int p0) {
    return '$p0語';
  }

  @override
  String get wordListsRowNotPracticed => 'まだ練習していません';

  @override
  String wordListsRowPracticed(int p0, String p1) {
    return '練習 $p0回 · 最終 $p1';
  }

  @override
  String wordListsRowPracticeList(String p0) {
    return '$p0 を練習';
  }

  @override
  String get wordListsRowEdit => '編集';

  @override
  String wordListsRowEditList(String p0) {
    return '$p0 を編集';
  }

  @override
  String wordListsRowMoreFor(String p0) {
    return '$p0 のその他の操作';
  }

  @override
  String get wordListsRowRankings => 'ベスト記録を見る';

  @override
  String get wordListsRowRecords => '練習記録を見る';

  @override
  String get wordListsRowExport => 'CSVエクスポート';

  @override
  String get wordListsRowCopy => '複製';

  @override
  String get wordListsRowDelete => '削除';

  @override
  String wordListsWordRowDrag(int p0) {
    return '単語 $p0 をドラッグして並べ替え';
  }

  @override
  String get wordListsEditorBack => '単語パック';

  @override
  String get wordListsEditorDescription => 'タイピングで表示する単語と、正解として入力する文字を登録します。';

  @override
  String get wordListsEditorDisplayRequired =>
      '表示する単語を入力するか、この行を削除してください（空の行は保存できません）。';

  @override
  String get wordListsEditorInputBlank => '入力する文字が空白だけです。空欄にすると表示する単語と同じになります。';

  @override
  String get wordListsEditorName => '単語リスト名';

  @override
  String get wordListsEditorNameHelp => '練習画面と単語リスト一覧に表示されます。';

  @override
  String get wordListsEditorWords => '単語';

  @override
  String get wordListsEditorDisplay => '表示する単語';

  @override
  String get wordListsEditorInput => '入力する文字';

  @override
  String get wordListsEditorInputHint => '空欄なら表示と同じ';

  @override
  String get wordListsEditorAnnotationOptional => '補足（任意）';

  @override
  String wordListsEditorDisplayLabel(int p0) {
    return '表示する単語 $p0';
  }

  @override
  String get wordListsEditorDisplayPlaceholder => '単語を入力';

  @override
  String wordListsEditorInputLabel(int p0) {
    return '入力する文字 $p0';
  }

  @override
  String wordListsEditorAnnotationLabel(int p0) {
    return '補足 $p0';
  }

  @override
  String get wordListsEditorAnnotationPlaceholder => '読み・意味など';

  @override
  String wordListsEditorWordActions(int p0) {
    return '単語 $p0 の操作';
  }

  @override
  String get wordListsEditorMoveUp => '上へ移動';

  @override
  String get wordListsEditorMoveDown => '下へ移動';

  @override
  String get wordListsEditorMoveFirst => '先頭へ移動';

  @override
  String get wordListsEditorMoveLast => '末尾へ移動';

  @override
  String get wordListsEditorDeleteWord => 'この単語を削除';

  @override
  String wordListsEditorDeleteWordN(int p0) {
    return '単語 $p0 を削除';
  }

  @override
  String get wordListsEditorAddWord => '単語を追加';

  @override
  String get wordListsEditorShortcutNext => '次の欄へ（最後の単語では行を追加）';

  @override
  String get wordListsEditorShortcutSave => '保存';

  @override
  String get wordListsEditorShortcutDrag => 'ドラッグで並べ替え';

  @override
  String wordListsEditorRecount(int p0, int p1, int p2) {
    return '単語数が$p0語から$p1語に変わります。$p0語で練習した記録（$p2件）は残りますが、ベスト記録の順位には含まれなくなります。';
  }

  @override
  String wordListsEditorErrorCount(int p0) {
    return '$p0件のエラーがあります';
  }

  @override
  String get wordListsEditorUnsaved => '未保存の変更があります';

  @override
  String get wordListsEditorNoChanges => '変更はありません';

  @override
  String wordListsEditorWordTotal(int p0) {
    return '・ $p0語';
  }

  @override
  String get wordListsEditorSave => '保存';

  @override
  String get wordListsEditorDiscardTitle => '保存していない変更があります';

  @override
  String get wordListsEditorDiscardDescription => 'このまま移動すると、入力した内容は失われます。';

  @override
  String get wordListsEditorKeepEditing => '編集を続ける';

  @override
  String get wordListsEditorDiscard => '破棄して移動';

  @override
  String get wordListsImportOpen => 'CSV・TSVを読み込む';

  @override
  String get wordListsImportExisting => '入力済みの単語の扱い';

  @override
  String wordListsImportAppendHint(int p0, int p1) {
    return '入力済みの$p0語のあとに$p1語を追加できます。';
  }

  @override
  String wordListsImportAdd(int p0) {
    return '$p0語を追加';
  }

  @override
  String wordListsImportReplaceWith(int p0) {
    return '$p0語で置き換える';
  }

  @override
  String get errorsWorkspaceRequestFailed => 'データを取得・保存できませんでした。';

  @override
  String get errorsInvalidWorkspace => '保存データの形式やサイズを確認してください。';

  @override
  String get errorsGuestQuotaExceeded => '保存できるデータ量を超えています。単語リストや記録を整理してください。';

  @override
  String get errorsLoadFailed => '読み込みに失敗しました。';

  @override
  String get errorsListNameRequired => '単語リスト名を入力してください。';

  @override
  String get errorsListNameDuplicate => '同じ名前の単語リストがあります。別の名前を指定してください。';

  @override
  String get errorsWordsRequired => '単語を1つ以上追加してください。';

  @override
  String get errorsWordFieldsRequired => '表示する単語と入力する文字をすべて入力してください。';

  @override
  String get errorsSavedDataUnreadable => '保存データの形式を読み取れません。';

  @override
  String get errorsSavedDataCorrupted => '保存データが壊れています。元のデータは変更していません。';

  @override
  String get errorsListDeleted => 'この単語リストは削除されています。画面を開き直してください。';

  @override
  String get errorsPackFollowed => '公式パックは編集できません。複製すると自分のパックとして編集できます';

  @override
  String errorsFollowLimit(String max) {
    return '公式パックは$max個までフォローできます。';
  }

  @override
  String get errorsPackNameRequired => 'パック名を入力してください';

  @override
  String get errorsPackNameDuplicate => '同じ名前のパックがあります';

  @override
  String get errorsPackListsRequired => 'パックにまとめる単語リストを1つ以上選んでください。';

  @override
  String get errorsPackDeleted => 'このパックは削除されています';

  @override
  String get errorsLevelsConflict => '同じパックに、難易度（難易度がないリストは名前）が同じリストがあります';

  @override
  String get errorsTooManyLevels => '難易度は1つまでです。';

  @override
  String get errorsPackFileUnreadable => '単語パックのファイルとして読み込めませんでした';

  @override
  String get errorsInvalidPackFile => 'このファイルの中に、保存できる上限を超える項目があります';

  @override
  String errorsListLimit(String max) {
    return '単語リストは$max件まで保存できます。';
  }

  @override
  String get errorsImportFileType => 'CSVまたはTSVファイルを選択してください。';

  @override
  String get errorsImportFileEncoding => 'UTF-8形式で保存したファイルを選択してください。';

  @override
  String get errorsImportTooLarge => 'ファイルは1 MiB以内にしてください。';

  @override
  String errorsImportQuote(String line) {
    return '$line行目の引用符の形式が正しくありません。';
  }

  @override
  String get errorsImportHeaderRequired =>
      '見出しに input と display が必要です。annotation は省略できます。';

  @override
  String get errorsImportHeaderDuplicate => '見出しのカラム名が重複しています。';

  @override
  String get errorsImportHeaderUnknown =>
      'カラム名は input、display、annotation を使用してください。';

  @override
  String get errorsImportNoRows => '単語を1行以上追加してください。';

  @override
  String get errorsImportTooManyRows => '単語は1リストにつき1,000件までです。';

  @override
  String errorsImportColumnCount(String line) {
    return '$line行目のカラム数が見出しと一致しません。';
  }

  @override
  String errorsImportFieldRequired(String line) {
    return '$line行目の input と display は必須です。';
  }

  @override
  String errorsImportFieldTooLong(String line) {
    return '$line行目が文字数の上限を超えています（input・display: 1,000文字、annotation: 2,000文字）。';
  }

  @override
  String get errorsDeviceDataInvalid => '端末データの形式を確認してください。';

  @override
  String get errorsDeviceNameRequired => '端末名を入力してください。';

  @override
  String errorsDeviceNameTooLong(String max) {
    return '端末名は$max文字以内で入力してください。';
  }

  @override
  String errorsDeviceLayoutTooLong(String max) {
    return '配列・メモは$max文字以内で入力してください。';
  }

  @override
  String get errorsDeviceDeleted => 'この端末は別の画面で削除されています。';

  @override
  String errorsDeviceNameDuplicate(String name) {
    return '「$name」はすでに登録されています。別の名前にしてください。';
  }

  @override
  String errorsDeviceLimit(String max) {
    return '端末は$max台まで登録できます。使わなくなった端末を削除してから追加してください。';
  }

  @override
  String get errorsPracticeIncomplete => '練習が完了していません。';

  @override
  String get errorsRecordListDeleted => '単語リストが削除されているため、記録を保存できません。';

  @override
  String get errorsLocalReadFailed => 'このアプリの保存データを読み込めません。元のデータは変更していません。';

  @override
  String get errorsLocalWriteFailed => 'このアプリに保存できません。空き容量を確認して再試行してください。';

  @override
  String get practiceModeLabel => '練習の方法';

  @override
  String get practiceModeTyping => 'タイピング';

  @override
  String get practiceModeWriting => 'Handwriting';

  @override
  String get practiceWritingMethodLabel => '書き方';

  @override
  String get practiceWritingCanvas => '画面に書く';

  @override
  String get practiceWritingSystem => 'OS の手書き入力';

  @override
  String get practiceWritingUnsupported =>
      'この端末はこの言語の手書きを読み取れないため、OS の手書き入力を使います。';

  @override
  String practiceWritingCopyThis(String p0) {
    return '書き写す単語：$p0';
  }

  @override
  String get practiceWritingCanvasLabel => '手書きの欄';

  @override
  String get practiceWritingInput => 'ここに手書きで入力';

  @override
  String get practiceWritingUndo => '1画戻す';

  @override
  String get practiceWritingClear => '消す';

  @override
  String get practiceWritingCheck => '判定';

  @override
  String get practiceWritingSkip => '飛ばす';

  @override
  String practiceWritingRead(String p0) {
    return '「$p0」と読めました';
  }

  @override
  String get practiceWritingUnreadable => '読み取れませんでした';

  @override
  String get practiceWritingCanvasHint =>
      '見本を書き写してください。手を止めると読み取り、合っていれば次の単語に進みます。';

  @override
  String get practiceWritingSystemHint =>
      'スクリブルなどの手書きで入力してください。合っていれば次の単語に進みます。';

  @override
  String get practiceModeSwitchConfirm => '中断して切り替える';

  @override
  String practiceModeSwitchDescription(String p0, int p1, int p2) {
    return '「$p0」の進捗（$p1 / $p2 語）は記録されません。練習の方法を切り替えます。';
  }

  @override
  String practiceResultWritingMistakes(int p0) {
    return 'ミス $p0 回';
  }

  @override
  String get rankingsModeLabel => '練習のモード';

  @override
  String get rankingsModeNormal => '通常';

  @override
  String get rankingsModeRecall => '思い出す';

  @override
  String get rankingsModeWriting => 'Handwriting';

  @override
  String get recordsWritingBadge => 'Handwriting';

  @override
  String get wordListsEditorWritingToggle => '手書き練習（Typle Handwriting）に使う';

  @override
  String get wordListsEditorWritingToggleHelp =>
      'このリストを手書きで練習できるようにします。認識する言語は手書きの文字を読み取るときに使います。';

  @override
  String get wordListsEditorWritingLanguage => '認識する言語';

  @override
  String get homeHelpTitle => 'はじめての方へ';

  @override
  String get homeHelpGuideTitle => '使い方';

  @override
  String get homeHelpGuideText => '練習の始め方、単語リストの作り方、記録の見方（Web 版のページ）';

  @override
  String get homeHelpAboutTitle => 'Typleについて';

  @override
  String get homeHelpAboutText => 'できること、データの保存先、バージョン（Web 版のページ）';

  @override
  String get homePreviewTitle => '練習を続けると、ここに練習の状況が表示されます';

  @override
  String get homePreviewBadge => '見本';

  @override
  String get homePreviewText =>
      '下は見本のデータです。練習すると、今週のまとめ・次に練習するリスト・リスト別の推移が、あなたの記録から表示されます。';

  @override
  String tourStep(int p0, int p1) {
    return 'ステップ $p0 / $p1';
  }

  @override
  String get tourLater => 'あとで';

  @override
  String get tourNext => '次へ';

  @override
  String get tourInterestsHeading => '何を打てるようになりたい？';

  @override
  String get tourInterestsText => '選ぶたびに、右に最初の練習が並びます。';

  @override
  String tourPacksHeading(int p0) {
    return 'この$p0つから始めよう';
  }

  @override
  String get tourPacksHeadingOne => 'この1つから始めよう';

  @override
  String get tourPacksText =>
      '選んだパックのリストで、練習を始めます。ほかの公式パックは「一般」の設定からいつでも追加できます。';

  @override
  String get tourPacksTextAdd => '選んだパックのリストを、単語リストに追加します。';

  @override
  String tourPacksKeys(int p0) {
    return '1〜$p0 キーで切り替え、← キーで関心に戻る';
  }

  @override
  String get tourPacksAdd => '追加する';

  @override
  String get tourPacksAdding => '追加しています…';

  @override
  String get tourPacksBack => '戻る';

  @override
  String tourPacksSelect(String p0) {
    return '$p0 を選ぶ';
  }

  @override
  String tourPacksStats(int p0, int p1) {
    return '$p0リスト・$p1語';
  }

  @override
  String tourPacksFirst(String p0) {
    return '最初のリスト：$p0';
  }

  @override
  String get tourPanelTitle => 'あなたの最初の練習';

  @override
  String get tourPanelEmpty => '関心を選ぶと、ここに練習が並びます。';

  @override
  String get tourStartHeading => '準備ができました';

  @override
  String tourStartText(String p0) {
    return '「$p0」の最初の単語から打ってみましょう。ほかのリストは「練習する」の画面から選べます。';
  }

  @override
  String get tourStartButton => '練習を始める';

  @override
  String get interestsParentLanguage => '語学';

  @override
  String get interestsParentProgramming => 'プログラミング';

  @override
  String get interestsNameZh => '中国語';

  @override
  String get interestsNameRu => 'ロシア語';

  @override
  String get interestsNameKo => '韓国語';

  @override
  String get interestsNameEn => '英語';

  @override
  String get interestsNameEs => 'スペイン語';

  @override
  String get interestsNameFr => 'フランス語';

  @override
  String get interestsNameDe => 'ドイツ語';

  @override
  String get interestsNameCs => 'チェコ語';

  @override
  String get interestsNameJa => '日本語';

  @override
  String get interestsNameGo => 'Go';

  @override
  String get interestsNameKotlin => 'Kotlin';

  @override
  String get interestsNameJava => 'Java';

  @override
  String get interestsNameTypescript => 'TypeScript';

  @override
  String get interestsNamePhp => 'PHP';

  @override
  String get interestsNameRuby => 'Ruby';

  @override
  String get interestsNameSql => 'SQL';

  @override
  String get interestsNameLinux => 'Linux';

  @override
  String get interestsNameVim => 'Vim';

  @override
  String get interestsNameTest => 'テスト';

  @override
  String get interestsNameNode => 'Node.js';

  @override
  String get interestsNameShell => 'シェル';

  @override
  String get interestsNameCloud => 'クラウド';

  @override
  String get practiceWordRomaji => 'ローマ字';

  @override
  String get navLinksInput => '入力';

  @override
  String get inputTitle => '入力';

  @override
  String get inputDescription => '練習で文字を入力するときの設定です。';

  @override
  String get inputNote => 'この設定はこのアプリに保存されます。';

  @override
  String get inputSimpleSpecialHeading => '特殊文字の簡易入力';

  @override
  String get inputSimpleSpecialDescription =>
      'チェコ語やスペイン語などの í・ó・ñ・č のように、アクセントやティルダなどの記号が付いた文字を、記号のない文字（i・o・n・c）で入力できるようにします。記号付きの文字をそのまま入力しても正解になります。 ロシア語のキリル文字も、привет → privet、школа → shkola、я → ya のようにラテン文字で入力できます。キリル文字の直接入力も正解になります。';

  @override
  String get inputSimpleSpecialLabel => '特殊文字の簡易入力を使う';

  @override
  String get inputSimpleSpecialHint =>
      'ONにすると、á → a、č → c、ш → sh、я → ya のように入力できます。';

  @override
  String get inputIgnoreCaseHeading => '大文字・小文字を区別しない';

  @override
  String get inputIgnoreCaseDescription =>
      'A と a のように、大文字と小文字を同じ文字として扱います。Shift キーを押さずに入力しても、押して入力しても正解になります。';

  @override
  String get inputIgnoreCaseLabel => '大文字・小文字を区別しない';

  @override
  String get inputIgnoreCaseHint =>
      'ONにすると、A や É などの大文字を a や é と入力しても正解になります（逆も同じです）。';

  @override
  String get inputSimpleTableHeading => '簡易入力の対応表';

  @override
  String get inputSimpleTableDescription =>
      '特殊文字の簡易入力をONにしたときに、それぞれの文字の代わりに入力できるキーです。';

  @override
  String get inputSimpleTableLatin => '記号付きのラテン文字';

  @override
  String get inputSimpleTableOther => 'そのほかの記号';

  @override
  String get inputSimpleTableCyrillic => 'キリル文字（ロシア語）';

  @override
  String get inputSimpleTableLetter => '文字';

  @override
  String get inputSimpleTableKey => '入力するキー';

  @override
  String get inputSimpleTableCapitals =>
      '大文字も同じように入力できます（Á → A、Ш → Sh または SH）。';

  @override
  String get inputRomajiHeading => '日本語のローマ字入力';

  @override
  String get inputRomajiDescription =>
      'かなを入力する単語は、日本語入力をオフにしてローマ字で入力できます。し → shi・si、しゃ → sha・sya のように、よく使うつづりはどれも正解になります。日本語入力で確定したかなも正解になります。練習中は入力欄の下にローマ字の例が出ます。';

  @override
  String get inputRomajiKana => 'かな';

  @override
  String get inputRomajiKeys => '入力するキー';

  @override
  String get inputRomajiSyllabicN =>
      '次が子音（な行・や行を除く）のときは n 1つでも入力できます（かんじ → kanji）。';

  @override
  String get inputRomajiSmallTsu =>
      '次のかなの子音を重ねても入力できます（きって → kitte、まっちゃ → maccha）。';

  @override
  String get practiceWordSimpleKeys => '簡易入力';

  @override
  String get practiceWordSimpleKeysAll => 'すべての対応表';

  @override
  String get practiceRecallToggle => '思い出して打つ';

  @override
  String get practiceRecallReveal => '答えを見る';

  @override
  String get practiceRecallNoHint => 'ヒントがありません';

  @override
  String get practiceRecallResultHeading => '思い出して打つ';

  @override
  String get practiceResultReviewNote => '間違えた単語のおさらいは記録しません。';

  @override
  String get practiceResultReviewNoteWeak =>
      'このおさらいは記録しません。ミスなく打てた単語は、苦手な単語から外れます。';

  @override
  String practiceResultReviewing(int p0) {
    return '間違えた $p0 語のおさらい（記録しません）';
  }

  @override
  String practiceResultReviewingWeak(int p0) {
    return '苦手な $p0 語のおさらい（記録しません）';
  }

  @override
  String get practiceResultMissedTile => '間違えた単語';

  @override
  String practiceResultMissedOf(int p0) {
    return '/ $p0 語';
  }

  @override
  String get practiceResultMissedTitle => '間違えた単語';

  @override
  String get practiceResultMissedNone => '間違えた単語はありません。';

  @override
  String practiceResultMissedTyped(int p0, String p1) {
    return '$p0文字目で $p1 と打った';
  }

  @override
  String practiceResultMissedWrote(String p0) {
    return '「$p0」と書いた';
  }

  @override
  String get practiceResultMissedRevealed => '答えを見た';

  @override
  String get practiceResultMissedSkipped => '飛ばした';

  @override
  String get practiceResultMissedSpace => 'スペース';

  @override
  String practiceResultMissedCount(int p0) {
    return '$p0回';
  }

  @override
  String practiceResultMissedReview(int p0) {
    return '間違えた $p0 語だけ練習する';
  }

  @override
  String get dashboardWeakTitle => '苦手な単語';

  @override
  String dashboardWeakDescription(int p0) {
    return 'リストごとに、直近$p0回の練習（Handwriting を除く）で間違えた単語を、間違えた回の多い順に表示します。苦手な単語だけの練習でミスなく打てた単語は、ここから外れます。';
  }

  @override
  String get dashboardWeakNone => 'まだ苦手な単語はありません。練習で間違えた単語がここに出ます。';

  @override
  String dashboardWeakWordsOf(String p0) {
    return '$p0 の苦手な単語';
  }

  @override
  String dashboardWeakRuns(int p0) {
    return '$p0回';
  }

  @override
  String dashboardWeakMore(int p0) {
    return 'ほか $p0 語';
  }

  @override
  String dashboardWeakPractice(int p0) {
    return '苦手な $p0 語だけ練習する';
  }

  @override
  String dashboardWeakPracticeList(String p0, int p1) {
    return '$p0 の苦手な $p1 語だけ練習する';
  }

  @override
  String get commonDeleteDeleting => '削除中…';

  @override
  String commonDeleteDescription(String description) {
    return '$description この操作は取り消せません。';
  }

  @override
  String get commonFormSaving => '保存中…';

  @override
  String get interestsDescription =>
      '選んだ関心に合う公式パックをフォローできます。公式パックの一覧でも、合うパックを先に表示します。';

  @override
  String get interestsTitle => '関心';

  @override
  String get wordListsCatalogBack => 'パックの一覧へ';

  @override
  String get wordListsCatalogChangeInterests => '関心を変える';

  @override
  String get wordListsCatalogDescription =>
      'あらかじめ用意されたパックです。フォローすると公式の内容がそのまま使え、更新にも自動で追随します。編集はできませんが、複製すると自分のパックにできます。';

  @override
  String get wordListsCatalogFollow => 'フォローする';

  @override
  String wordListsCatalogFollowPack(String p0) {
    return '$p0 をフォローする';
  }

  @override
  String wordListsCatalogFollowed(String p0) {
    return '「$p0」をフォローしました';
  }

  @override
  String get wordListsCatalogFollowing => 'フォロー中';

  @override
  String wordListsCatalogFull(int p0) {
    return '公式パックは$p0個までフォローできます。使わないパックのフォローを解除してください。';
  }

  @override
  String get wordListsCatalogMatching => '関心に合うパック';

  @override
  String get wordListsCatalogNoMatching => '関心に合うパックはまだありません';

  @override
  String get wordListsCatalogOpen => '開く';

  @override
  String get wordListsCatalogOthers => 'そのほかのパック';

  @override
  String get wordListsCatalogTitle => '公式パック';

  @override
  String wordListsCatalogUnfollowPack(String p0) {
    return '$p0 のフォローを解除';
  }

  @override
  String get wordListsDeleteExport => 'CSVエクスポート';

  @override
  String get wordListsDeleteExportHint => '単語はCSVに書き出して残せます（練習記録は含みません）。';

  @override
  String wordListsDeleteLastInPack(String p0) {
    return 'パック「$p0」も削除されます。';
  }

  @override
  String get wordListsDeleteNoRecords => '練習記録なし';

  @override
  String wordListsDeletePackDescription(int p0, int p1) {
    return '$p0リストと$p1件の記録も削除されます。';
  }

  @override
  String wordListsDeletePackTitle(String p0) {
    return '$p0 を削除しますか？';
  }

  @override
  String wordListsDeleteRecords(int p0, String p1) {
    return '練習記録 $p0件（最終 $p1）';
  }

  @override
  String wordListsDeleteWordCount(int p0) {
    return '$p0語';
  }

  @override
  String get wordListsEditorAddTag => 'タグを選ぶ・作成する';

  @override
  String wordListsEditorAddingTo(String p0) {
    return 'パック「$p0」に追加します。';
  }

  @override
  String get wordListsEditorCategory => 'カテゴリ（任意）';

  @override
  String get wordListsEditorCategoryHelp =>
      '使っているカテゴリから1つ選ぶか、入力して新しく作成します。一覧や練習画面で絞り込めます。';

  @override
  String get wordListsEditorCategoryPlaceholder => 'プログラミング、語学など';

  @override
  String get wordListsEditorChooseCategory => 'カテゴリを選ぶ';

  @override
  String get wordListsEditorClearCategory => 'カテゴリを外す';

  @override
  String get wordListsEditorLevelPlaceholder => '初級など';

  @override
  String get wordListsEditorLevels => '難易度（任意）';

  @override
  String get wordListsEditorLevelsHelp => '練習画面で、パックの中のリストを選ぶのに使います。例：初級';

  @override
  String get wordListsEditorNewPack => '新しいパック（リスト名で作成）';

  @override
  String get wordListsEditorPack => 'パック';

  @override
  String get wordListsEditorPackHelp =>
      'リストを入れるパックです。ほかのパックを選ぶと、リストはそのパックに移ります。';

  @override
  String wordListsEditorPackWillBeDeleted(String p0) {
    return 'パック「$p0」は削除されます。';
  }

  @override
  String wordListsEditorRemoveTag(String p0) {
    return 'タグ「$p0」を外す';
  }

  @override
  String get wordListsEditorTagList => '付けたタグ';

  @override
  String get wordListsEditorTagPlaceholder => 'Kotlin、PostgreSQLなど';

  @override
  String get wordListsEditorTags => 'タグ（任意）';

  @override
  String wordListsEditorTagsFull(int p0) {
    return 'タグは$p0個までです';
  }

  @override
  String wordListsEditorTagsHelp(int p0) {
    return '使っているタグから選ぶか、入力して新しく作成します（$p0個まで）。リスト名やタグでの検索に使えます。';
  }

  @override
  String get wordListsEmptyCatalogLink => '公式パックをフォローする';

  @override
  String get wordListsEmptyPackDescription =>
      'まだパックがありません。公式パックをフォローするか、新しいパックを作りましょう';

  @override
  String get wordListsEmptyPackTitle => '単語パックはまだありません';

  @override
  String get wordListsFilterAllCategories => 'すべてのカテゴリ';

  @override
  String get wordListsFilterAllTags => 'すべてのタグ';

  @override
  String get wordListsFilterCategory => 'カテゴリで絞り込む';

  @override
  String wordListsFilterCategoryCurrent(String p0) {
    return 'カテゴリ：$p0';
  }

  @override
  String get wordListsFilterClear => '絞り込みを解除';

  @override
  String get wordListsFilterClearAll => '検索と絞り込みを解除';

  @override
  String get wordListsFilterClearTags => 'タグの選択を解除';

  @override
  String get wordListsFilterNoCategory => 'カテゴリなし';

  @override
  String get wordListsFilterNoMatch => '条件に一致するパックはありません。';

  @override
  String wordListsFilterOption(String p0, int p1) {
    return '$p0（$p1）';
  }

  @override
  String get wordListsFilterSeparator => '・';

  @override
  String wordListsFilterTagsCurrent(String p0) {
    return 'タグ：$p0';
  }

  @override
  String get wordListsFilterTagsHint => '選んだタグをすべて持つパック';

  @override
  String get wordListsFollowBadge => '公式';

  @override
  String get wordListsFollowConfirm => 'フォロー解除する';

  @override
  String get wordListsFollowConfirming => '解除中…';

  @override
  String wordListsFollowDescription(String p0) {
    return '「$p0」のフォローを解除します。このパックの記録も消えます。';
  }

  @override
  String wordListsFollowDone(String p0) {
    return '「$p0」のフォローを解除しました';
  }

  @override
  String wordListsFollowTitle(String p0) {
    return '「$p0」のフォローを解除しますか？';
  }

  @override
  String get wordListsFollowUnfollow => 'フォロー解除';

  @override
  String get wordListsImportReadFailed => 'ファイルを読み込めませんでした。';

  @override
  String get wordListsLabelsCategory => 'カテゴリ';

  @override
  String get wordListsLabelsTag => 'タグ';

  @override
  String get wordListsManagerClearSearch => '検索をクリア';

  @override
  String get wordListsManagerCreateList => '単語リストを作成';

  @override
  String get wordListsManagerCreatePack => '新しいパック';

  @override
  String wordListsManagerFollowedCount(int p0, int p1) {
    return 'フォロー $p0 / $p1パック';
  }

  @override
  String wordListsManagerFull(int p0) {
    return '自作の単語リストは$p0件まで保存できます。使わなくなったリストを削除すると作成できます。フォローしたパックのリストは数えません。';
  }

  @override
  String get wordListsManagerImportFile => 'ファイルから取り込む';

  @override
  String wordListsManagerLimitTitle(int p0, int p1) {
    return '自作のリストは$p0件まで、公式パックは$p1個までフォローできます。フォローしたパックのリストは自作の件数に数えません。';
  }

  @override
  String wordListsManagerOwnCount(int p0, int p1) {
    return '自作 $p0 / $p1';
  }

  @override
  String wordListsOrderCurrent(String p0) {
    return '並び順：$p0';
  }

  @override
  String get wordListsPackAddList => 'リストを追加';

  @override
  String get wordListsPackCopy => '複製';

  @override
  String get wordListsPackDelete => '削除';

  @override
  String get wordListsPackEdit => 'パックを編集';

  @override
  String get wordListsPackExport => '書き出す';

  @override
  String wordListsPackLists(int p0) {
    return '$p0リスト';
  }

  @override
  String wordListsPackListsOf(String p0) {
    return '$p0 のリスト';
  }

  @override
  String wordListsPackMoreFor(String p0) {
    return '$p0 のパックの操作';
  }

  @override
  String get wordListsPackPractice => '練習';

  @override
  String wordListsPackPracticed(int p0, int p1) {
    return '練習済み $p0/$p1';
  }

  @override
  String wordListsPackWordCount(int p0) {
    return '$p0語';
  }

  @override
  String get wordListsPackEditorChoose => '単語リスト';

  @override
  String get wordListsPackEditorChooseFilter => '単語リストを名前で絞り込む';

  @override
  String get wordListsPackEditorChooseHelp =>
      '選んだリストは、今入っているパックからこのパックへ移ります。リストがなくなったパックは削除されます。';

  @override
  String wordListsPackEditorChosen(int p0) {
    return '$p0件を選択中';
  }

  @override
  String get wordListsPackEditorCreateDescription =>
      'パックの情報を入力し、パックにまとめる単語リストを選びます。リストはあとから追加できます。';

  @override
  String get wordListsPackEditorCreateList => '単語リストを作成';

  @override
  String get wordListsPackEditorCreateTitle => 'パックを作成';

  @override
  String wordListsPackEditorCreated(String p0) {
    return 'パック「$p0」を作成しました。';
  }

  @override
  String get wordListsPackEditorDescriptionLabel => '説明（任意）';

  @override
  String get wordListsPackEditorDescriptionPlaceholder => 'このパックの内容など';

  @override
  String wordListsPackEditorDrag(String p0) {
    return '$p0 をドラッグして並べ替え';
  }

  @override
  String get wordListsPackEditorDragTitle => 'ドラッグして並べ替え';

  @override
  String get wordListsPackEditorEditDescription => 'パックの情報と、中のリストの順番を変更します。';

  @override
  String get wordListsPackEditorEditTitle => 'パックを編集';

  @override
  String wordListsPackEditorInPack(String p0) {
    return 'パック「$p0」';
  }

  @override
  String wordListsPackEditorLevels(String p0) {
    return '難易度: $p0';
  }

  @override
  String wordListsPackEditorListActions(String p0) {
    return '$p0 の操作';
  }

  @override
  String get wordListsPackEditorLists => 'リスト';

  @override
  String get wordListsPackEditorListsHelp => 'つまみをドラッグするか、「…」のメニューで並べ替えます。';

  @override
  String get wordListsPackEditorName => 'パック名';

  @override
  String get wordListsPackEditorNameHelp => 'パックの一覧と、練習するパックの選択に表示されます。';

  @override
  String get wordListsPackEditorNoLevels => '難易度なし';

  @override
  String get wordListsPackEditorNoLists =>
      'パックにまとめられる単語リストがありません。先に単語リストを作成してください。';

  @override
  String get wordListsPackEditorNoMatch => '一致する単語リストはありません。';

  @override
  String wordListsPackEditorUpdated(String p0) {
    return 'パック「$p0」を更新しました。';
  }

  @override
  String wordListsPackEditorWordCount(int p0) {
    return '$p0語';
  }

  @override
  String get wordListsPageCatalog => '公式パック';

  @override
  String wordListsPagePackDeleted(String p0) {
    return 'パック「$p0」を削除しました。';
  }

  @override
  String wordListsPageUpdated(String p0) {
    return '「$p0」を更新しました。';
  }

  @override
  String get wordListsRowExamples => '単語の例';

  @override
  String get wordListsRowMoreActions => 'その他の操作';

  @override
  String get wordListsRowPractice => '練習';

  @override
  String wordListsRowRecordCount(int p0) {
    return '$p0件';
  }

  @override
  String get navLinksWords => '単語一覧';

  @override
  String get navLinksInterests => '関心';

  @override
  String commonPackList(String p0, String p1) {
    return '$p0 › $p1';
  }

  @override
  String get wordListsWordsTitle => '単語一覧';

  @override
  String get wordListsWordsDescription => '単語リストを選ぶと、そのリストの入力する文字と補足を一覧で表示します。';

  @override
  String get wordListsWordsLists => '単語リスト';

  @override
  String get wordListsWordsFilter => 'リスト名・カテゴリ・タグで絞り込む';

  @override
  String get wordListsWordsNoMatch => '一致するリストがありません。';

  @override
  String get wordListsWordsCandidates => '単語リストの候補';

  @override
  String get wordListsWordsPickerTitle => '単語リストを選ぶ';

  @override
  String get wordListsWordsPickerDescription => '選んだリストの単語を一覧で表示します。';

  @override
  String get wordListsWordsSwitch => 'リストを選ぶ';

  @override
  String wordListsWordsSwitchList(String p0) {
    return '単語リストを選ぶ（現在: $p0）';
  }

  @override
  String wordListsWordsWordCount(int p0) {
    return '$p0語';
  }

  @override
  String get wordListsWordsPractice => '練習';

  @override
  String wordListsWordsPracticeList(String p0) {
    return '$p0 を練習';
  }

  @override
  String get wordListsWordsEdit => '編集';

  @override
  String wordListsWordsEditList(String p0) {
    return '$p0 を編集';
  }

  @override
  String get wordListsWordsNumber => '番号';

  @override
  String practiceOptionsSelected(String p0) {
    return '$p0 を選択中';
  }

  @override
  String practiceOptionsSelect(String p0) {
    return '$p0 を選択';
  }

  @override
  String practiceOptionsGroupSelected(String p0, String p1) {
    return '$p0 · $p1';
  }

  @override
  String practiceOptionsGroupLists(int p0) {
    return '$p0リスト · 難易度を選ぶ';
  }

  @override
  String practiceOptionsGroupListsPlain(int p0) {
    return '$p0リスト · リストを選ぶ';
  }

  @override
  String practiceOptionsLevels(String p0) {
    return '$p0 の難易度';
  }

  @override
  String practiceOptionsListsOf(String p0) {
    return '$p0 のリスト';
  }

  @override
  String get practiceOptionsChooseLevel => '難易度を選んでください。';

  @override
  String get practiceOptionsChooseList => 'リストを選んでください。';

  @override
  String get practiceOptionsMatch => '検索に一致';

  @override
  String interestsChildrenLabel(String p0) {
    return '$p0の関心';
  }

  @override
  String get interestsPacksTitle => '関心に合う公式パック';

  @override
  String get interestsPacksDescription =>
      'スイッチをオンにしたパックを「追加」でフォローします。フォロー中のパックのスイッチをオフにすると、フォローを解除します。チェックを付けたパックは、下の「まとめてフォロー」「まとめて解除」で一度にフォローしたり、フォローを解除したりできます。';

  @override
  String get interestsPacksPick => '関心を選ぶと、合う公式パックがここに並びます。';

  @override
  String get interestsPacksNone => '選んだ関心に合う公式パックはありません。';

  @override
  String get interestsPacksLists => '含まれる単語リスト';

  @override
  String get interestsPacksSeparator => '、';

  @override
  String interestsPacksSwitch(String p0) {
    return '$p0 をフォローする';
  }

  @override
  String interestsPacksSelect(String p0) {
    return '$p0 を選ぶ';
  }

  @override
  String get interestsPacksSelectAll => 'すべて選択';

  @override
  String interestsPacksSelected(int p0) {
    return '$p0個を選択中';
  }

  @override
  String get interestsPacksFollowSelected => 'まとめてフォロー';

  @override
  String get interestsPacksUnfollowSelected => 'まとめて解除';

  @override
  String get interestsPacksAdd => '追加';

  @override
  String get interestsPacksSaving => '保存中…';

  @override
  String interestsPacksDoneFollowed(int p0) {
    return '$p0個のパックをフォローしました。';
  }

  @override
  String interestsPacksDoneUnfollowed(int p0) {
    return '$p0個のパックのフォローを解除しました。';
  }

  @override
  String get interestsPacksConfirmTitle => 'フォローの解除を含みます';

  @override
  String interestsPacksConfirmDescription(String p0) {
    return '$p0のフォローを解除します。これらのパックの記録も消えます。';
  }

  @override
  String get settingsAppearanceHeading => '外観';

  @override
  String get settingsAppearanceDescription => '画面の明るさを選びます。「システム」はOSの設定に合わせます。';

  @override
  String get settingsAppearanceSystem => 'システム';

  @override
  String get settingsAppearanceLight => 'ライト';

  @override
  String get settingsAppearanceDark => 'ダーク';

  @override
  String get settingsAppearanceCurrent => '使用中';

  @override
  String get practiceWritingModelDescription =>
      '画面に書いた文字を読み取るには、この言語の手書きのモデルをダウンロードします。読み取りは端末の中で行います。';

  @override
  String get practiceWritingModelDownload => 'モデルをダウンロード';

  @override
  String get practiceWritingModelDownloading => 'ダウンロードしています…';

  @override
  String get practiceWritingModelFailed => '手書きのモデルを入れられないため、OS の手書き入力を使います。';

  @override
  String get practiceWritingModelRetry => 'もう一度ダウンロード';

  @override
  String get errorsWritingModelUnavailable =>
      '手書きのモデルをダウンロードできませんでした。ネットワークの接続と空き容量を確認してください。';

  @override
  String get practiceFeedbackBackspace => '1文字戻る';

  @override
  String get practiceResultWords => '単語';

  @override
  String practiceResultWordUnit(int p0) {
    String _temp0 = intl.Intl.pluralLogic(p0, locale: localeName, other: '語');
    return '$_temp0';
  }

  @override
  String get settingsPacksHeading => '公式パック';

  @override
  String get settingsPacksDescription =>
      '関心を選んで、入門の公式パックのリストを単語リストに追加します（はじめにのツアー）。';

  @override
  String get settingsPacksOpen => '関心から公式パックを追加';

  @override
  String get settingsRomajiHeading => '日本語のローマ字入力';

  @override
  String get settingsRomajiDescription =>
      'かなを入力する単語は、日本語入力をオフにしてローマ字で入力できます。し → shi・si、しゃ → sha・sya のように、よく使うつづりはどれも正解になります。日本語入力で確定したかなも正解になります。練習中は入力欄の下にローマ字の例が出ます。';

  @override
  String get settingsRomajiKana => 'かな';

  @override
  String get settingsRomajiKeys => '入力するキー';

  @override
  String get settingsRomajiSyllabicN =>
      'ん：次が子音（な行・や行を除く）のときは n 1つでも入力できます（かんじ → kanji）。';

  @override
  String get settingsRomajiSmallTsu =>
      'っ：次のかなの子音を重ねても入力できます（きって → kitte、まっちゃ → maccha）。';

  @override
  String get wordListsRowOfficial => '公式';

  @override
  String get wordListsRowPracticeThis => 'このリストを練習';

  @override
  String get errorsSaveFailed => '保存に失敗しました。もう一度お試しください。';
}
