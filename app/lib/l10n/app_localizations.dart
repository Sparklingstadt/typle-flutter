import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
  ];

  /// No description provided for @commonClearSearch.
  ///
  /// In ja, this message translates to:
  /// **'検索をクリア'**
  String get commonClearSearch;

  /// No description provided for @commonClose.
  ///
  /// In ja, this message translates to:
  /// **'閉じる'**
  String get commonClose;

  /// No description provided for @commonDeleteConfirm.
  ///
  /// In ja, this message translates to:
  /// **'削除する'**
  String get commonDeleteConfirm;

  /// No description provided for @commonFormAdd.
  ///
  /// In ja, this message translates to:
  /// **'追加する'**
  String get commonFormAdd;

  /// No description provided for @commonFormCancel.
  ///
  /// In ja, this message translates to:
  /// **'キャンセル'**
  String get commonFormCancel;

  /// No description provided for @commonFormSave.
  ///
  /// In ja, this message translates to:
  /// **'変更を保存'**
  String get commonFormSave;

  /// No description provided for @commonLoading.
  ///
  /// In ja, this message translates to:
  /// **'読み込み中…'**
  String get commonLoading;

  /// No description provided for @commonOn.
  ///
  /// In ja, this message translates to:
  /// **'オン'**
  String get commonOn;

  /// No description provided for @commonOff.
  ///
  /// In ja, this message translates to:
  /// **'オフ'**
  String get commonOff;

  /// No description provided for @commonRetry.
  ///
  /// In ja, this message translates to:
  /// **'再試行'**
  String get commonRetry;

  /// No description provided for @dashboardTitle.
  ///
  /// In ja, this message translates to:
  /// **'練習の状況'**
  String get dashboardTitle;

  /// No description provided for @dashboardSourceLocal.
  ///
  /// In ja, this message translates to:
  /// **'このアプリに保存された記録から集計しています。'**
  String get dashboardSourceLocal;

  /// No description provided for @dashboardPractice.
  ///
  /// In ja, this message translates to:
  /// **'練習する'**
  String get dashboardPractice;

  /// No description provided for @dashboardCreate.
  ///
  /// In ja, this message translates to:
  /// **'リストを作成'**
  String get dashboardCreate;

  /// No description provided for @dashboardWeekTitle.
  ///
  /// In ja, this message translates to:
  /// **'今週のまとめ'**
  String get dashboardWeekTitle;

  /// No description provided for @dashboardWeekDescription.
  ///
  /// In ja, this message translates to:
  /// **'{p0}〜{p1}の記録です。増減は、先週の同じ曜日・時刻までの記録と比べています。'**
  String dashboardWeekDescription(String p0, String p1);

  /// No description provided for @dashboardWeekCount.
  ///
  /// In ja, this message translates to:
  /// **'今週の練習'**
  String get dashboardWeekCount;

  /// No description provided for @dashboardWeekCountUnit.
  ///
  /// In ja, this message translates to:
  /// **'{p0, plural, other{回}}'**
  String dashboardWeekCountUnit(int p0);

  /// No description provided for @dashboardWeekStreak.
  ///
  /// In ja, this message translates to:
  /// **'連続練習'**
  String get dashboardWeekStreak;

  /// No description provided for @dashboardWeekStreakUnit.
  ///
  /// In ja, this message translates to:
  /// **'{p0, plural, other{日}}'**
  String dashboardWeekStreakUnit(int p0);

  /// No description provided for @dashboardWeekAccuracy.
  ///
  /// In ja, this message translates to:
  /// **'平均正確率（直近{p0}回）'**
  String dashboardWeekAccuracy(int p0);

  /// No description provided for @dashboardWeekTime.
  ///
  /// In ja, this message translates to:
  /// **'今週の練習時間'**
  String get dashboardWeekTime;

  /// No description provided for @dashboardWeekPractisedToday.
  ///
  /// In ja, this message translates to:
  /// **'今日も練習済み'**
  String get dashboardWeekPractisedToday;

  /// No description provided for @dashboardWeekStreakNext.
  ///
  /// In ja, this message translates to:
  /// **'今日練習すると{p0}日目'**
  String dashboardWeekStreakNext(int p0);

  /// No description provided for @dashboardWeekNoComparison.
  ///
  /// In ja, this message translates to:
  /// **'比べる記録がまだありません'**
  String get dashboardWeekNoComparison;

  /// No description provided for @dashboardWeekNoAccuracy.
  ///
  /// In ja, this message translates to:
  /// **'正確率のある記録がありません'**
  String get dashboardWeekNoAccuracy;

  /// No description provided for @dashboardWeekTimes.
  ///
  /// In ja, this message translates to:
  /// **'{p0}回'**
  String dashboardWeekTimes(int p0);

  /// No description provided for @dashboardWeekSameAsLastWeek.
  ///
  /// In ja, this message translates to:
  /// **'先週と同じ'**
  String get dashboardWeekSameAsLastWeek;

  /// No description provided for @dashboardWeekMoreThanLastWeek.
  ///
  /// In ja, this message translates to:
  /// **'先週より {p0}多い'**
  String dashboardWeekMoreThanLastWeek(String p0);

  /// No description provided for @dashboardWeekLessThanLastWeek.
  ///
  /// In ja, this message translates to:
  /// **'先週より {p0}少ない'**
  String dashboardWeekLessThanLastWeek(String p0);

  /// No description provided for @dashboardChangeSame.
  ///
  /// In ja, this message translates to:
  /// **'{p0}{p1}と同じ'**
  String dashboardChangeSame(String p0, String p1);

  /// No description provided for @dashboardChangeDifferent.
  ///
  /// In ja, this message translates to:
  /// **'{p0}{p1}より {p2}'**
  String dashboardChangeDifferent(String p0, String p1, String p2);

  /// No description provided for @dashboardChangeLatest.
  ///
  /// In ja, this message translates to:
  /// **'最新の記録は、'**
  String get dashboardChangeLatest;

  /// No description provided for @dashboardChangeRecentAverage.
  ///
  /// In ja, this message translates to:
  /// **'直近{p0}回の平均は、'**
  String dashboardChangeRecentAverage(int p0);

  /// No description provided for @dashboardChangePreviousLatest.
  ///
  /// In ja, this message translates to:
  /// **'その前の記録'**
  String get dashboardChangePreviousLatest;

  /// No description provided for @dashboardChangePreviousAverage.
  ///
  /// In ja, this message translates to:
  /// **'その前の{p0}回'**
  String dashboardChangePreviousAverage(int p0);

  /// No description provided for @dashboardChangeSlower.
  ///
  /// In ja, this message translates to:
  /// **'{p0} 秒遅い'**
  String dashboardChangeSlower(String p0);

  /// No description provided for @dashboardChangeFaster.
  ///
  /// In ja, this message translates to:
  /// **'{p0} 秒速い'**
  String dashboardChangeFaster(String p0);

  /// No description provided for @dashboardChangePointsUp.
  ///
  /// In ja, this message translates to:
  /// **'+{p0}pt'**
  String dashboardChangePointsUp(String p0);

  /// No description provided for @dashboardChangePointsDown.
  ///
  /// In ja, this message translates to:
  /// **'−{p0}pt'**
  String dashboardChangePointsDown(String p0);

  /// No description provided for @dashboardNextTitle.
  ///
  /// In ja, this message translates to:
  /// **'次に練習するリスト'**
  String get dashboardNextTitle;

  /// No description provided for @dashboardNextDescription.
  ///
  /// In ja, this message translates to:
  /// **'まだ練習していないリスト、{p0}日以上練習していないリスト、直近の正確率が{p1}%未満のリストを最大3件表示します。'**
  String dashboardNextDescription(int p0, int p1);

  /// No description provided for @dashboardNextAllPractised.
  ///
  /// In ja, this message translates to:
  /// **'どのリストも最近練習できています。'**
  String get dashboardNextAllPractised;

  /// No description provided for @dashboardNextWords.
  ///
  /// In ja, this message translates to:
  /// **'{p0} 単語'**
  String dashboardNextWords(int p0);

  /// No description provided for @dashboardNextLastPracticed.
  ///
  /// In ja, this message translates to:
  /// **'最終練習 {p0}'**
  String dashboardNextLastPracticed(String p0);

  /// No description provided for @dashboardNextNoRecords.
  ///
  /// In ja, this message translates to:
  /// **'記録なし'**
  String get dashboardNextNoRecords;

  /// No description provided for @dashboardNextNew.
  ///
  /// In ja, this message translates to:
  /// **'まだ練習していません'**
  String get dashboardNextNew;

  /// No description provided for @dashboardNextStale.
  ///
  /// In ja, this message translates to:
  /// **'{p0}日間練習していません'**
  String dashboardNextStale(int p0);

  /// No description provided for @dashboardNextLowAccuracy.
  ///
  /// In ja, this message translates to:
  /// **'直近{p0}回の正確率 {p1}%'**
  String dashboardNextLowAccuracy(int p0, String p1);

  /// No description provided for @dashboardNextPractice.
  ///
  /// In ja, this message translates to:
  /// **'練習する'**
  String get dashboardNextPractice;

  /// No description provided for @dashboardTrendsTitle.
  ///
  /// In ja, this message translates to:
  /// **'リスト別の推移'**
  String get dashboardTrendsTitle;

  /// No description provided for @dashboardTrendsDescription.
  ///
  /// In ja, this message translates to:
  /// **'1単語あたりの秒数（低いほど速い）と正確率を、直近20回まで表示します。所要時間を単語数で割っているので、リストを編集した前後でも比べられます。'**
  String get dashboardTrendsDescription;

  /// No description provided for @dashboardTrendsSummary.
  ///
  /// In ja, this message translates to:
  /// **'{p0}回 · 最終練習 {p1}'**
  String dashboardTrendsSummary(int p0, String p1);

  /// No description provided for @dashboardTrendsNeedTwo.
  ///
  /// In ja, this message translates to:
  /// **'記録が2回以上になると推移を表示します。'**
  String get dashboardTrendsNeedTwo;

  /// No description provided for @dashboardTrendsPractice.
  ///
  /// In ja, this message translates to:
  /// **'練習する'**
  String get dashboardTrendsPractice;

  /// No description provided for @dashboardTrendsSpeed.
  ///
  /// In ja, this message translates to:
  /// **'1単語あたりの秒数'**
  String get dashboardTrendsSpeed;

  /// No description provided for @dashboardTrendsAccuracy.
  ///
  /// In ja, this message translates to:
  /// **'正確率'**
  String get dashboardTrendsAccuracy;

  /// No description provided for @dashboardTrendsSeconds.
  ///
  /// In ja, this message translates to:
  /// **'{p0} 秒'**
  String dashboardTrendsSeconds(String p0);

  /// No description provided for @dashboardTrendsLatest.
  ///
  /// In ja, this message translates to:
  /// **'最新'**
  String get dashboardTrendsLatest;

  /// No description provided for @dashboardTrendsNoChart.
  ///
  /// In ja, this message translates to:
  /// **'この項目のある記録が2回以上になると表示します。'**
  String get dashboardTrendsNoChart;

  /// No description provided for @dashboardTrendsBest.
  ///
  /// In ja, this message translates to:
  /// **'ベスト記録：正確率 {p0}・{p1} 秒（{p2}）'**
  String dashboardTrendsBest(String p0, String p1, String p2);

  /// No description provided for @dashboardTrendsNotRecorded.
  ///
  /// In ja, this message translates to:
  /// **'未記録'**
  String get dashboardTrendsNotRecorded;

  /// No description provided for @homeWelcomeTitle.
  ///
  /// In ja, this message translates to:
  /// **'自分の単語で、タイピング練習。'**
  String get homeWelcomeTitle;

  /// No description provided for @homeWelcomeDescription.
  ///
  /// In ja, this message translates to:
  /// **'公式パックで練習を始めるか、覚えたい単語のリストを作成しましょう。'**
  String get homeWelcomeDescription;

  /// No description provided for @devicesTitle.
  ///
  /// In ja, this message translates to:
  /// **'端末'**
  String get devicesTitle;

  /// No description provided for @devicesDescription.
  ///
  /// In ja, this message translates to:
  /// **'練習に使うキーボードを端末として登録します。「練習する」で選ぶと、どの端末で練習したかが記録に残ります。'**
  String get devicesDescription;

  /// No description provided for @devicesUsage.
  ///
  /// In ja, this message translates to:
  /// **'練習 {p0}回 · 最終 {p1}'**
  String devicesUsage(int p0, String p1);

  /// No description provided for @devicesNeverUsed.
  ///
  /// In ja, this message translates to:
  /// **'まだ練習していません'**
  String get devicesNeverUsed;

  /// No description provided for @devicesListHeading.
  ///
  /// In ja, this message translates to:
  /// **'登録済みの端末'**
  String get devicesListHeading;

  /// No description provided for @devicesCount.
  ///
  /// In ja, this message translates to:
  /// **'{p0}台'**
  String devicesCount(int p0);

  /// No description provided for @devicesAdd.
  ///
  /// In ja, this message translates to:
  /// **'端末を追加'**
  String get devicesAdd;

  /// No description provided for @devicesInUse.
  ///
  /// In ja, this message translates to:
  /// **'使用中'**
  String get devicesInUse;

  /// No description provided for @devicesDefaultDetail.
  ///
  /// In ja, this message translates to:
  /// **'登録しなくても使える端末です。名前の変更と削除はできません。'**
  String get devicesDefaultDetail;

  /// No description provided for @devicesEditLabel.
  ///
  /// In ja, this message translates to:
  /// **'{p0} を編集'**
  String devicesEditLabel(String p0);

  /// No description provided for @devicesDeleteLabel.
  ///
  /// In ja, this message translates to:
  /// **'{p0} を削除'**
  String devicesDeleteLabel(String p0);

  /// No description provided for @devicesAdded.
  ///
  /// In ja, this message translates to:
  /// **'端末「{p0}」を追加しました。'**
  String devicesAdded(String p0);

  /// No description provided for @devicesSaved.
  ///
  /// In ja, this message translates to:
  /// **'端末「{p0}」を保存しました。'**
  String devicesSaved(String p0);

  /// No description provided for @devicesDeleted.
  ///
  /// In ja, this message translates to:
  /// **'端末「{p0}」を削除しました。'**
  String devicesDeleted(String p0);

  /// No description provided for @devicesDeleteTitle.
  ///
  /// In ja, this message translates to:
  /// **'端末「{p0}」を削除しますか？'**
  String devicesDeleteTitle(String p0);

  /// No description provided for @devicesDeleteRemoval.
  ///
  /// In ja, this message translates to:
  /// **'一覧から「{p0}」を削除します。'**
  String devicesDeleteRemoval(String p0);

  /// No description provided for @devicesDeleteRecords.
  ///
  /// In ja, this message translates to:
  /// **'この端末で練習した{p0}回分の記録は削除されず、練習した時点の端末名のまま残ります。'**
  String devicesDeleteRecords(int p0);

  /// No description provided for @devicesDeleteNoRecords.
  ///
  /// In ja, this message translates to:
  /// **'この端末で練習した記録はありません。'**
  String get devicesDeleteNoRecords;

  /// No description provided for @devicesEmptyTitle.
  ///
  /// In ja, this message translates to:
  /// **'端末はまだ登録されていません'**
  String get devicesEmptyTitle;

  /// No description provided for @devicesEmptyDescription.
  ///
  /// In ja, this message translates to:
  /// **'登録した端末を「練習する」で選ぶと、どの端末で練習したかが記録に残り、端末ごとの記録を見比べられます。'**
  String get devicesEmptyDescription;

  /// No description provided for @devicesEmptyExample.
  ///
  /// In ja, this message translates to:
  /// **'例：Magic Keyboard（JIS）、HHKB（US）'**
  String get devicesEmptyExample;

  /// No description provided for @devicesCurrentHeading.
  ///
  /// In ja, this message translates to:
  /// **'練習に使う端末'**
  String get devicesCurrentHeading;

  /// No description provided for @devicesCurrentChange.
  ///
  /// In ja, this message translates to:
  /// **'変更'**
  String get devicesCurrentChange;

  /// No description provided for @devicesCurrentChangeLabel.
  ///
  /// In ja, this message translates to:
  /// **'練習に使う端末を変更（現在：{p0}）'**
  String devicesCurrentChangeLabel(String p0);

  /// No description provided for @devicesCurrentPractice.
  ///
  /// In ja, this message translates to:
  /// **'練習する'**
  String get devicesCurrentPractice;

  /// No description provided for @devicesCurrentNoteSelected.
  ///
  /// In ja, this message translates to:
  /// **'「練習する」で練習すると、この端末が記録に残ります。保存先ごとに覚えます。'**
  String get devicesCurrentNoteSelected;

  /// No description provided for @devicesCurrentNoteUnselected.
  ///
  /// In ja, this message translates to:
  /// **'未選択のときは、練習記録に端末を残しません。保存先ごとに覚えます。'**
  String get devicesCurrentNoteUnselected;

  /// No description provided for @devicesChoiceNotSelected.
  ///
  /// In ja, this message translates to:
  /// **'未選択'**
  String get devicesChoiceNotSelected;

  /// No description provided for @devicesNone.
  ///
  /// In ja, this message translates to:
  /// **'未選択（端末を記録しない）'**
  String get devicesNone;

  /// No description provided for @devicesDialogAddTitle.
  ///
  /// In ja, this message translates to:
  /// **'端末を追加'**
  String get devicesDialogAddTitle;

  /// No description provided for @devicesDialogEditTitle.
  ///
  /// In ja, this message translates to:
  /// **'端末を編集'**
  String get devicesDialogEditTitle;

  /// No description provided for @devicesDialogAddDescription.
  ///
  /// In ja, this message translates to:
  /// **'練習に使う端末を登録します。'**
  String get devicesDialogAddDescription;

  /// No description provided for @devicesDialogEditDescription.
  ///
  /// In ja, this message translates to:
  /// **'表示する名前と配列・メモを変更します。'**
  String get devicesDialogEditDescription;

  /// No description provided for @devicesDialogName.
  ///
  /// In ja, this message translates to:
  /// **'端末名'**
  String get devicesDialogName;

  /// No description provided for @devicesDialogNamePlaceholder.
  ///
  /// In ja, this message translates to:
  /// **'例：Magic Keyboard'**
  String get devicesDialogNamePlaceholder;

  /// No description provided for @devicesDialogNameHelp.
  ///
  /// In ja, this message translates to:
  /// **'練習画面の端末メニューと練習記録に表示されます。'**
  String get devicesDialogNameHelp;

  /// No description provided for @devicesDialogLayout.
  ///
  /// In ja, this message translates to:
  /// **'配列・メモ'**
  String get devicesDialogLayout;

  /// No description provided for @devicesDialogOptional.
  ///
  /// In ja, this message translates to:
  /// **'（任意）'**
  String get devicesDialogOptional;

  /// No description provided for @devicesDialogLayoutPlaceholder.
  ///
  /// In ja, this message translates to:
  /// **'例：JIS、US'**
  String get devicesDialogLayoutPlaceholder;

  /// No description provided for @devicesDialogLayoutHelp.
  ///
  /// In ja, this message translates to:
  /// **'配列や設定の違いを書いておくと、記録を見比べるときの目印になります。'**
  String get devicesDialogLayoutHelp;

  /// No description provided for @devicesDialogUse.
  ///
  /// In ja, this message translates to:
  /// **'練習に使う端末にする'**
  String get devicesDialogUse;

  /// No description provided for @devicesDialogUseHelp.
  ///
  /// In ja, this message translates to:
  /// **'「練習する」で練習したとき、この端末が記録に残ります。'**
  String get devicesDialogUseHelp;

  /// No description provided for @formatDefaultDevice.
  ///
  /// In ja, this message translates to:
  /// **'デフォルト'**
  String get formatDefaultDevice;

  /// No description provided for @formatNoDevice.
  ///
  /// In ja, this message translates to:
  /// **'未記録'**
  String get formatNoDevice;

  /// No description provided for @formatNoDeviceRecorded.
  ///
  /// In ja, this message translates to:
  /// **'端末の記録なし'**
  String get formatNoDeviceRecorded;

  /// No description provided for @formatDeviceWithLayout.
  ///
  /// In ja, this message translates to:
  /// **'{p0}（{p1}）'**
  String formatDeviceWithLayout(String p0, String p1);

  /// No description provided for @formatDateWithWeekday.
  ///
  /// In ja, this message translates to:
  /// **'{p0}（{p1}）'**
  String formatDateWithWeekday(String p0, String p1);

  /// No description provided for @formatHoursUnit.
  ///
  /// In ja, this message translates to:
  /// **'時間'**
  String get formatHoursUnit;

  /// No description provided for @formatMinutesUnit.
  ///
  /// In ja, this message translates to:
  /// **'分'**
  String get formatMinutesUnit;

  /// No description provided for @formatSecondsUnit.
  ///
  /// In ja, this message translates to:
  /// **'秒'**
  String get formatSecondsUnit;

  /// No description provided for @formatUnitSpace.
  ///
  /// In ja, this message translates to:
  /// **''**
  String get formatUnitSpace;

  /// No description provided for @formatTimeSeparator.
  ///
  /// In ja, this message translates to:
  /// **''**
  String get formatTimeSeparator;

  /// No description provided for @formatToday.
  ///
  /// In ja, this message translates to:
  /// **'今日'**
  String get formatToday;

  /// No description provided for @formatYesterday.
  ///
  /// In ja, this message translates to:
  /// **'昨日'**
  String get formatYesterday;

  /// No description provided for @listsCopySuffix.
  ///
  /// In ja, this message translates to:
  /// **'（コピー）'**
  String get listsCopySuffix;

  /// No description provided for @listsCopySuffixNumbered.
  ///
  /// In ja, this message translates to:
  /// **'（コピー{p0}）'**
  String listsCopySuffixNumbered(int p0);

  /// No description provided for @navOpenMenu.
  ///
  /// In ja, this message translates to:
  /// **'メニューを開く'**
  String get navOpenMenu;

  /// No description provided for @navCloseMenu.
  ///
  /// In ja, this message translates to:
  /// **'メニューを閉じる'**
  String get navCloseMenu;

  /// No description provided for @navHelp.
  ///
  /// In ja, this message translates to:
  /// **'ヘルプ'**
  String get navHelp;

  /// No description provided for @navGroupsPractice.
  ///
  /// In ja, this message translates to:
  /// **'練習'**
  String get navGroupsPractice;

  /// No description provided for @navGroupsWordLists.
  ///
  /// In ja, this message translates to:
  /// **'単語リスト'**
  String get navGroupsWordLists;

  /// No description provided for @navGroupsSettings.
  ///
  /// In ja, this message translates to:
  /// **'設定'**
  String get navGroupsSettings;

  /// No description provided for @navLinksHome.
  ///
  /// In ja, this message translates to:
  /// **'ホーム'**
  String get navLinksHome;

  /// No description provided for @navLinksPlay.
  ///
  /// In ja, this message translates to:
  /// **'練習する'**
  String get navLinksPlay;

  /// No description provided for @navLinksRecords.
  ///
  /// In ja, this message translates to:
  /// **'練習記録'**
  String get navLinksRecords;

  /// No description provided for @navLinksRankings.
  ///
  /// In ja, this message translates to:
  /// **'ベスト記録'**
  String get navLinksRankings;

  /// No description provided for @navLinksEdit.
  ///
  /// In ja, this message translates to:
  /// **'単語リスト'**
  String get navLinksEdit;

  /// No description provided for @navLinksCreate.
  ///
  /// In ja, this message translates to:
  /// **'リストを作成'**
  String get navLinksCreate;

  /// No description provided for @navLinksGeneral.
  ///
  /// In ja, this message translates to:
  /// **'一般'**
  String get navLinksGeneral;

  /// No description provided for @navLinksDevices.
  ///
  /// In ja, this message translates to:
  /// **'端末'**
  String get navLinksDevices;

  /// No description provided for @navLinksGuide.
  ///
  /// In ja, this message translates to:
  /// **'使い方'**
  String get navLinksGuide;

  /// No description provided for @navLinksAbout.
  ///
  /// In ja, this message translates to:
  /// **'Typleについて'**
  String get navLinksAbout;

  /// No description provided for @navThemeLabel.
  ///
  /// In ja, this message translates to:
  /// **'ダークモード'**
  String get navThemeLabel;

  /// No description provided for @navThemeToLight.
  ///
  /// In ja, this message translates to:
  /// **'ライトモードに切り替え'**
  String get navThemeToLight;

  /// No description provided for @navThemeToDark.
  ///
  /// In ja, this message translates to:
  /// **'ダークモードに切り替え'**
  String get navThemeToDark;

  /// No description provided for @storageLocal.
  ///
  /// In ja, this message translates to:
  /// **'このアプリに保存'**
  String get storageLocal;

  /// No description provided for @practiceEmpty.
  ///
  /// In ja, this message translates to:
  /// **'単語がありません。単語リストを作成してください。'**
  String get practiceEmpty;

  /// No description provided for @practiceStatsLabel.
  ///
  /// In ja, this message translates to:
  /// **'練習中の記録'**
  String get practiceStatsLabel;

  /// No description provided for @practiceStatsElapsed.
  ///
  /// In ja, this message translates to:
  /// **'経過'**
  String get practiceStatsElapsed;

  /// No description provided for @practiceStatsSpeed.
  ///
  /// In ja, this message translates to:
  /// **'速度'**
  String get practiceStatsSpeed;

  /// No description provided for @practiceStatsSpeedUnit.
  ///
  /// In ja, this message translates to:
  /// **'打/分'**
  String get practiceStatsSpeedUnit;

  /// No description provided for @practiceStatsAccuracy.
  ///
  /// In ja, this message translates to:
  /// **'正確率'**
  String get practiceStatsAccuracy;

  /// No description provided for @practiceStatsMistakes.
  ///
  /// In ja, this message translates to:
  /// **'ミス'**
  String get practiceStatsMistakes;

  /// No description provided for @practiceProgressLabel.
  ///
  /// In ja, this message translates to:
  /// **'単語の進捗'**
  String get practiceProgressLabel;

  /// No description provided for @practiceProgressValue.
  ///
  /// In ja, this message translates to:
  /// **'{p0} / {p1} 語'**
  String practiceProgressValue(int p0, int p1);

  /// No description provided for @practiceFeedbackMismatch.
  ///
  /// In ja, this message translates to:
  /// **'{p0}文字目から違います。Backspace で直してください。'**
  String practiceFeedbackMismatch(int p0);

  /// No description provided for @practiceFeedbackComposing.
  ///
  /// In ja, this message translates to:
  /// **'変換中の文字は、確定してから判定します'**
  String get practiceFeedbackComposing;

  /// No description provided for @practiceFeedbackBackspace.
  ///
  /// In ja, this message translates to:
  /// **'1文字戻る'**
  String get practiceFeedbackBackspace;

  /// No description provided for @practiceFeedbackRestart.
  ///
  /// In ja, this message translates to:
  /// **'最初からやり直す'**
  String get practiceFeedbackRestart;

  /// No description provided for @practiceHeaderSwitchList.
  ///
  /// In ja, this message translates to:
  /// **'単語リストを切り替える（現在: {p0}）'**
  String practiceHeaderSwitchList(String p0);

  /// No description provided for @practiceHeaderWordCount.
  ///
  /// In ja, this message translates to:
  /// **'{p0}語'**
  String practiceHeaderWordCount(int p0);

  /// No description provided for @practiceHeaderRestart.
  ///
  /// In ja, this message translates to:
  /// **'最初からやり直す'**
  String get practiceHeaderRestart;

  /// No description provided for @practiceHeaderRestartShort.
  ///
  /// In ja, this message translates to:
  /// **'やり直す'**
  String get practiceHeaderRestartShort;

  /// No description provided for @practiceHeaderLiveStats.
  ///
  /// In ja, this message translates to:
  /// **'練習中の記録を表示'**
  String get practiceHeaderLiveStats;

  /// No description provided for @practiceWordTypeThis.
  ///
  /// In ja, this message translates to:
  /// **'入力する文字'**
  String get practiceWordTypeThis;

  /// No description provided for @practiceWordResume.
  ///
  /// In ja, this message translates to:
  /// **'タップまたは任意のキーで再開'**
  String get practiceWordResume;

  /// No description provided for @practiceWordPlaceholder.
  ///
  /// In ja, this message translates to:
  /// **'ここに入力'**
  String get practiceWordPlaceholder;

  /// No description provided for @practiceUpcomingNext.
  ///
  /// In ja, this message translates to:
  /// **'次の単語'**
  String get practiceUpcomingNext;

  /// No description provided for @practiceUpcomingLast.
  ///
  /// In ja, this message translates to:
  /// **'これが最後の単語です'**
  String get practiceUpcomingLast;

  /// No description provided for @practiceUpcomingMore.
  ///
  /// In ja, this message translates to:
  /// **'ほか {p0} 語'**
  String practiceUpcomingMore(int p0);

  /// No description provided for @practiceUpcomingShowAll.
  ///
  /// In ja, this message translates to:
  /// **'すべての単語を表示'**
  String get practiceUpcomingShowAll;

  /// No description provided for @practiceUpcomingDone.
  ///
  /// In ja, this message translates to:
  /// **'（完了）'**
  String get practiceUpcomingDone;

  /// No description provided for @practiceUpcomingCurrent.
  ///
  /// In ja, this message translates to:
  /// **'（入力中）'**
  String get practiceUpcomingCurrent;

  /// No description provided for @practiceAsideLists.
  ///
  /// In ja, this message translates to:
  /// **'単語リスト'**
  String get practiceAsideLists;

  /// No description provided for @practiceAsideCreate.
  ///
  /// In ja, this message translates to:
  /// **'作成'**
  String get practiceAsideCreate;

  /// No description provided for @practiceAsideAllLists.
  ///
  /// In ja, this message translates to:
  /// **'すべてのリストから選ぶ'**
  String get practiceAsideAllLists;

  /// No description provided for @practiceAsideBest.
  ///
  /// In ja, this message translates to:
  /// **'ベスト記録'**
  String get practiceAsideBest;

  /// No description provided for @practiceAsideBestOrder.
  ///
  /// In ja, this message translates to:
  /// **'正確率が高い順・同じなら速い順'**
  String get practiceAsideBestOrder;

  /// No description provided for @practiceAsideBestOrderAtCount.
  ///
  /// In ja, this message translates to:
  /// **'正確率が高い順・同じなら速い順・今の{p0}語の記録'**
  String practiceAsideBestOrderAtCount(int p0);

  /// No description provided for @practiceAsideAllBest.
  ///
  /// In ja, this message translates to:
  /// **'すべてのベスト記録'**
  String get practiceAsideAllBest;

  /// No description provided for @practicePickerTitle.
  ///
  /// In ja, this message translates to:
  /// **'単語リストを選ぶ'**
  String get practicePickerTitle;

  /// No description provided for @practicePickerDescription.
  ///
  /// In ja, this message translates to:
  /// **'練習の途中で別のリストを選ぶと、中断してよいか確認します。'**
  String get practicePickerDescription;

  /// No description provided for @practicePickerFilter.
  ///
  /// In ja, this message translates to:
  /// **'リスト名で絞り込む'**
  String get practicePickerFilter;

  /// No description provided for @practicePickerNoMatch.
  ///
  /// In ja, this message translates to:
  /// **'一致するリストがありません。'**
  String get practicePickerNoMatch;

  /// No description provided for @practiceSwitchTitle.
  ///
  /// In ja, this message translates to:
  /// **'練習を中断しますか？'**
  String get practiceSwitchTitle;

  /// No description provided for @practiceSwitchDescription.
  ///
  /// In ja, this message translates to:
  /// **'「{p0}」の進捗（{p1} / {p2} 語）は記録されません。「{p3}」に切り替えます。'**
  String practiceSwitchDescription(String p0, int p1, int p2, String p3);

  /// No description provided for @practiceSwitchContinue.
  ///
  /// In ja, this message translates to:
  /// **'練習を続ける'**
  String get practiceSwitchContinue;

  /// No description provided for @practiceSwitchConfirm.
  ///
  /// In ja, this message translates to:
  /// **'中断して切り替える'**
  String get practiceSwitchConfirm;

  /// No description provided for @practiceDeviceHeading.
  ///
  /// In ja, this message translates to:
  /// **'使用端末（練習の開始前だけ変更できます）'**
  String get practiceDeviceHeading;

  /// No description provided for @practiceDeviceLabel.
  ///
  /// In ja, this message translates to:
  /// **'使用端末：{p0}'**
  String practiceDeviceLabel(String p0);

  /// No description provided for @practiceDeviceManage.
  ///
  /// In ja, this message translates to:
  /// **'端末を管理'**
  String get practiceDeviceManage;

  /// No description provided for @practiceResultTitle.
  ///
  /// In ja, this message translates to:
  /// **'おつかれさまでした！'**
  String get practiceResultTitle;

  /// No description provided for @practiceResultNewBest.
  ///
  /// In ja, this message translates to:
  /// **'自己ベスト更新'**
  String get practiceResultNewBest;

  /// No description provided for @practiceResultCompleted.
  ///
  /// In ja, this message translates to:
  /// **'練習完了：{p0}'**
  String practiceResultCompleted(String p0);

  /// No description provided for @practiceResultTime.
  ///
  /// In ja, this message translates to:
  /// **'所要時間'**
  String get practiceResultTime;

  /// No description provided for @practiceResultSeconds.
  ///
  /// In ja, this message translates to:
  /// **'秒'**
  String get practiceResultSeconds;

  /// No description provided for @practiceResultAccuracy.
  ///
  /// In ja, this message translates to:
  /// **'正確率'**
  String get practiceResultAccuracy;

  /// No description provided for @practiceResultMistakes.
  ///
  /// In ja, this message translates to:
  /// **'ミス {p0} 文字'**
  String practiceResultMistakes(int p0);

  /// No description provided for @practiceResultSpeed.
  ///
  /// In ja, this message translates to:
  /// **'速度'**
  String get practiceResultSpeed;

  /// No description provided for @practiceResultSpeedUnit.
  ///
  /// In ja, this message translates to:
  /// **'打/分'**
  String get practiceResultSpeedUnit;

  /// No description provided for @practiceResultCorrect.
  ///
  /// In ja, this message translates to:
  /// **'{p0} 文字'**
  String practiceResultCorrect(int p0);

  /// No description provided for @practiceResultWords.
  ///
  /// In ja, this message translates to:
  /// **'単語'**
  String get practiceResultWords;

  /// No description provided for @practiceResultWordUnit.
  ///
  /// In ja, this message translates to:
  /// **'{p0, plural, other{語}}'**
  String practiceResultWordUnit(int p0);

  /// No description provided for @practiceResultFirstAtCount.
  ///
  /// In ja, this message translates to:
  /// **'今の{p0}語では最初の記録'**
  String practiceResultFirstAtCount(int p0);

  /// No description provided for @practiceResultFirstForList.
  ///
  /// In ja, this message translates to:
  /// **'このリストの最初の記録'**
  String get practiceResultFirstForList;

  /// No description provided for @practiceResultFaster.
  ///
  /// In ja, this message translates to:
  /// **'ベスト比 −{p0} 秒'**
  String practiceResultFaster(String p0);

  /// No description provided for @practiceResultBestByAccuracy.
  ///
  /// In ja, this message translates to:
  /// **'正確率でベストを更新'**
  String get practiceResultBestByAccuracy;

  /// No description provided for @practiceResultBehind.
  ///
  /// In ja, this message translates to:
  /// **'ベストは {p0} 秒・{p1}%'**
  String practiceResultBehind(String p0, String p1);

  /// No description provided for @practiceResultBehindNoAccuracy.
  ///
  /// In ja, this message translates to:
  /// **'ベストは {p0} 秒・正確率未記録'**
  String practiceResultBehindNoAccuracy(String p0);

  /// No description provided for @practiceResultSaveFailed.
  ///
  /// In ja, this message translates to:
  /// **'記録を保存できませんでした。結果はこの画面に残っています。通信状態を確認して再試行してください。'**
  String get practiceResultSaveFailed;

  /// No description provided for @practiceResultRetry.
  ///
  /// In ja, this message translates to:
  /// **'記録の保存を再試行'**
  String get practiceResultRetry;

  /// No description provided for @practiceResultSaved.
  ///
  /// In ja, this message translates to:
  /// **'練習記録を保存しました。このリストの {p0} 位です。'**
  String practiceResultSaved(int p0);

  /// No description provided for @practiceResultSaving.
  ///
  /// In ja, this message translates to:
  /// **'記録を保存しています…'**
  String get practiceResultSaving;

  /// No description provided for @practiceResultAgain.
  ///
  /// In ja, this message translates to:
  /// **'もう一度'**
  String get practiceResultAgain;

  /// No description provided for @practiceResultChooseList.
  ///
  /// In ja, this message translates to:
  /// **'別のリストを選ぶ'**
  String get practiceResultChooseList;

  /// No description provided for @practiceResultViewRecords.
  ///
  /// In ja, this message translates to:
  /// **'記録を見る'**
  String get practiceResultViewRecords;

  /// No description provided for @practiceBestEmpty.
  ///
  /// In ja, this message translates to:
  /// **'まだ記録がありません。最後まで打つと、ここに上位5件が表示されます。'**
  String get practiceBestEmpty;

  /// No description provided for @practiceBestSeconds.
  ///
  /// In ja, this message translates to:
  /// **'{p0} 秒'**
  String practiceBestSeconds(String p0);

  /// No description provided for @practiceBestNoAccuracy.
  ///
  /// In ja, this message translates to:
  /// **'未記録'**
  String get practiceBestNoAccuracy;

  /// No description provided for @practiceOptionsWithBest.
  ///
  /// In ja, this message translates to:
  /// **'{p0}語 · ベスト {p1} 秒'**
  String practiceOptionsWithBest(int p0, String p1);

  /// No description provided for @practiceOptionsNoRecord.
  ///
  /// In ja, this message translates to:
  /// **'{p0}語 · 記録なし'**
  String practiceOptionsNoRecord(int p0);

  /// No description provided for @rankingsTitle.
  ///
  /// In ja, this message translates to:
  /// **'ベスト記録'**
  String get rankingsTitle;

  /// No description provided for @rankingsIntro.
  ///
  /// In ja, this message translates to:
  /// **'単語リストごとの自己ベストです。リストを選ぶと、上位の記録と所要時間の推移を表示します。'**
  String get rankingsIntro;

  /// No description provided for @rankingsFilterDevice.
  ///
  /// In ja, this message translates to:
  /// **'端末'**
  String get rankingsFilterDevice;

  /// No description provided for @rankingsFilterAllDevices.
  ///
  /// In ja, this message translates to:
  /// **'すべての端末'**
  String get rankingsFilterAllDevices;

  /// No description provided for @rankingsOrderAccuracy.
  ///
  /// In ja, this message translates to:
  /// **'正確率を優先'**
  String get rankingsOrderAccuracy;

  /// No description provided for @rankingsOrderSpeed.
  ///
  /// In ja, this message translates to:
  /// **'速さを優先'**
  String get rankingsOrderSpeed;

  /// No description provided for @rankingsOrderNotesAccuracy.
  ///
  /// In ja, this message translates to:
  /// **'正確率が高い順。同じ正確率なら速い順'**
  String get rankingsOrderNotesAccuracy;

  /// No description provided for @rankingsOrderNotesSpeed.
  ///
  /// In ja, this message translates to:
  /// **'速い順。同じ時間なら正確率が高い順'**
  String get rankingsOrderNotesSpeed;

  /// No description provided for @rankingsFallback.
  ///
  /// In ja, this message translates to:
  /// **'今の{p0}語の記録がないため、すべての記録を比べています。'**
  String rankingsFallback(int p0);

  /// No description provided for @rankingsListSearch.
  ///
  /// In ja, this message translates to:
  /// **'リストを検索'**
  String get rankingsListSearch;

  /// No description provided for @rankingsListNoDeviceRecords.
  ///
  /// In ja, this message translates to:
  /// **'この端末の記録がないリスト（{p0}）'**
  String rankingsListNoDeviceRecords(int p0);

  /// No description provided for @rankingsListNoRecords.
  ///
  /// In ja, this message translates to:
  /// **'まだ記録のないリスト（{p0}）'**
  String rankingsListNoRecords(int p0);

  /// No description provided for @rankingsListWords.
  ///
  /// In ja, this message translates to:
  /// **'{p0}語'**
  String rankingsListWords(int p0);

  /// No description provided for @rankingsListNoMatch.
  ///
  /// In ja, this message translates to:
  /// **'「{p0}」に一致するリストはありません。'**
  String rankingsListNoMatch(String p0);

  /// No description provided for @rankingsListImproved.
  ///
  /// In ja, this message translates to:
  /// **'更新'**
  String get rankingsListImproved;

  /// No description provided for @rankingsListRuns.
  ///
  /// In ja, this message translates to:
  /// **'{p0}回'**
  String rankingsListRuns(int p0);

  /// No description provided for @rankingsListSortLabel.
  ///
  /// In ja, this message translates to:
  /// **'並び順：{p0}'**
  String rankingsListSortLabel(String p0);

  /// No description provided for @rankingsListSortsRecent.
  ///
  /// In ja, this message translates to:
  /// **'最近練習した順'**
  String get rankingsListSortsRecent;

  /// No description provided for @rankingsListSortsName.
  ///
  /// In ja, this message translates to:
  /// **'名前順'**
  String get rankingsListSortsName;

  /// No description provided for @rankingsListSortsCount.
  ///
  /// In ja, this message translates to:
  /// **'記録が多い順'**
  String get rankingsListSortsCount;

  /// No description provided for @rankingsDetailBack.
  ///
  /// In ja, this message translates to:
  /// **'リスト一覧'**
  String get rankingsDetailBack;

  /// No description provided for @rankingsDetailWords.
  ///
  /// In ja, this message translates to:
  /// **'{p0}語'**
  String rankingsDetailWords(int p0);

  /// No description provided for @rankingsDetailRecords.
  ///
  /// In ja, this message translates to:
  /// **'記録 {p0}回'**
  String rankingsDetailRecords(int p0);

  /// No description provided for @rankingsDetailLastPracticed.
  ///
  /// In ja, this message translates to:
  /// **'最終練習 {p0}'**
  String rankingsDetailLastPracticed(String p0);

  /// No description provided for @rankingsDetailViewRecords.
  ///
  /// In ja, this message translates to:
  /// **'記録を見る'**
  String get rankingsDetailViewRecords;

  /// No description provided for @rankingsDetailPractice.
  ///
  /// In ja, this message translates to:
  /// **'このリストを練習'**
  String get rankingsDetailPractice;

  /// No description provided for @rankingsDetailNotPractisedTitle.
  ///
  /// In ja, this message translates to:
  /// **'まだ練習していません'**
  String get rankingsDetailNotPractisedTitle;

  /// No description provided for @rankingsDetailNotPractisedDescription.
  ///
  /// In ja, this message translates to:
  /// **'最後まで打つと、このリストの自己ベストと上位の記録がここに並びます。'**
  String get rankingsDetailNotPractisedDescription;

  /// No description provided for @rankingsDetailStatsBest.
  ///
  /// In ja, this message translates to:
  /// **'自己ベスト'**
  String get rankingsDetailStatsBest;

  /// No description provided for @rankingsDetailStatsBestNote.
  ///
  /// In ja, this message translates to:
  /// **'{p0} · {p1}'**
  String rankingsDetailStatsBestNote(String p0, String p1);

  /// No description provided for @rankingsDetailStatsRecentAverage.
  ///
  /// In ja, this message translates to:
  /// **'直近{p0}回の平均'**
  String rankingsDetailStatsRecentAverage(int p0);

  /// No description provided for @rankingsDetailStatsSameAsBest.
  ///
  /// In ja, this message translates to:
  /// **'ベストと同じ'**
  String get rankingsDetailStatsSameAsBest;

  /// No description provided for @rankingsDetailStatsBehindBest.
  ///
  /// In ja, this message translates to:
  /// **'ベストより {p0} 秒遅い'**
  String rankingsDetailStatsBehindBest(String p0);

  /// No description provided for @rankingsDetailStatsAccuracy.
  ///
  /// In ja, this message translates to:
  /// **'平均正確率'**
  String get rankingsDetailStatsAccuracy;

  /// No description provided for @rankingsDetailStatsRecent.
  ///
  /// In ja, this message translates to:
  /// **'直近{p0}回'**
  String rankingsDetailStatsRecent(int p0);

  /// No description provided for @rankingsDetailStatsRuns.
  ///
  /// In ja, this message translates to:
  /// **'練習回数'**
  String get rankingsDetailStatsRuns;

  /// No description provided for @rankingsDetailStatsRunsUnit.
  ///
  /// In ja, this message translates to:
  /// **'{p0, plural, other{回}}'**
  String rankingsDetailStatsRunsUnit(int p0);

  /// No description provided for @rankingsDetailStatsAtCount.
  ///
  /// In ja, this message translates to:
  /// **'今の{p0}語で練習'**
  String rankingsDetailStatsAtCount(int p0);

  /// No description provided for @rankingsDetailTrendTitle.
  ///
  /// In ja, this message translates to:
  /// **'所要時間の推移'**
  String get rankingsDetailTrendTitle;

  /// No description provided for @rankingsDetailTrendRecent.
  ///
  /// In ja, this message translates to:
  /// **'直近{p0}回'**
  String rankingsDetailTrendRecent(int p0);

  /// No description provided for @rankingsDetailTrendNeedTwo.
  ///
  /// In ja, this message translates to:
  /// **'2回以上練習すると推移を表示します。'**
  String get rankingsDetailTrendNeedTwo;

  /// No description provided for @rankingsDetailTopTitle.
  ///
  /// In ja, this message translates to:
  /// **'上位の記録'**
  String get rankingsDetailTopTitle;

  /// No description provided for @rankingsDetailTopAccuracy.
  ///
  /// In ja, this message translates to:
  /// **'正確率を優先'**
  String get rankingsDetailTopAccuracy;

  /// No description provided for @rankingsDetailTopSpeed.
  ///
  /// In ja, this message translates to:
  /// **'速さを優先'**
  String get rankingsDetailTopSpeed;

  /// No description provided for @rankingsDetailTopShown.
  ///
  /// In ja, this message translates to:
  /// **'{p0} / {p1}件'**
  String rankingsDetailTopShown(int p0, int p1);

  /// No description provided for @rankingsDetailTopShowTop.
  ///
  /// In ja, this message translates to:
  /// **'上位{p0}件だけ表示'**
  String rankingsDetailTopShowTop(int p0);

  /// No description provided for @rankingsDetailTopShowAll.
  ///
  /// In ja, this message translates to:
  /// **'すべて表示（{p0}件）'**
  String rankingsDetailTopShowAll(int p0);

  /// No description provided for @rankingsDetailColumnsRank.
  ///
  /// In ja, this message translates to:
  /// **'順位'**
  String get rankingsDetailColumnsRank;

  /// No description provided for @rankingsDetailColumnsDevice.
  ///
  /// In ja, this message translates to:
  /// **'端末'**
  String get rankingsDetailColumnsDevice;

  /// No description provided for @rankingsDetailColumnsDate.
  ///
  /// In ja, this message translates to:
  /// **'日時'**
  String get rankingsDetailColumnsDate;

  /// No description provided for @recordsTitle.
  ///
  /// In ja, this message translates to:
  /// **'練習記録'**
  String get recordsTitle;

  /// No description provided for @recordsIntro.
  ///
  /// In ja, this message translates to:
  /// **'これまでの練習を新しい順に表示します。リストごとの上位はベスト記録、推移はホームで見られます。'**
  String get recordsIntro;

  /// No description provided for @recordsFilterList.
  ///
  /// In ja, this message translates to:
  /// **'リスト'**
  String get recordsFilterList;

  /// No description provided for @recordsFilterAllLists.
  ///
  /// In ja, this message translates to:
  /// **'すべてのリスト'**
  String get recordsFilterAllLists;

  /// No description provided for @recordsFilterDevice.
  ///
  /// In ja, this message translates to:
  /// **'端末'**
  String get recordsFilterDevice;

  /// No description provided for @recordsFilterAllDevices.
  ///
  /// In ja, this message translates to:
  /// **'すべての端末'**
  String get recordsFilterAllDevices;

  /// No description provided for @recordsFilterClear.
  ///
  /// In ja, this message translates to:
  /// **'絞り込みを解除'**
  String get recordsFilterClear;

  /// No description provided for @recordsFilterCount.
  ///
  /// In ja, this message translates to:
  /// **'{p0}件'**
  String recordsFilterCount(int p0);

  /// No description provided for @recordsFilterFilteredCount.
  ///
  /// In ja, this message translates to:
  /// **'{p0}件 / 全{p1}件'**
  String recordsFilterFilteredCount(int p0, int p1);

  /// No description provided for @recordsFilterMenuAll.
  ///
  /// In ja, this message translates to:
  /// **'すべて'**
  String get recordsFilterMenuAll;

  /// No description provided for @recordsFilterMenuOption.
  ///
  /// In ja, this message translates to:
  /// **'{p0}（{p1}）'**
  String recordsFilterMenuOption(String p0, int p1);

  /// No description provided for @recordsColumnsTime.
  ///
  /// In ja, this message translates to:
  /// **'時刻'**
  String get recordsColumnsTime;

  /// No description provided for @recordsColumnsListDevice.
  ///
  /// In ja, this message translates to:
  /// **'リスト・端末'**
  String get recordsColumnsListDevice;

  /// No description provided for @recordsColumnsDuration.
  ///
  /// In ja, this message translates to:
  /// **'所要時間'**
  String get recordsColumnsDuration;

  /// No description provided for @recordsColumnsAccuracy.
  ///
  /// In ja, this message translates to:
  /// **'正確率'**
  String get recordsColumnsAccuracy;

  /// No description provided for @recordsColumnsPerWord.
  ///
  /// In ja, this message translates to:
  /// **'1語あたり'**
  String get recordsColumnsPerWord;

  /// No description provided for @recordsColumnsMistakes.
  ///
  /// In ja, this message translates to:
  /// **'ミス'**
  String get recordsColumnsMistakes;

  /// No description provided for @recordsDayHeading.
  ///
  /// In ja, this message translates to:
  /// **'{p0}・{p1}'**
  String recordsDayHeading(String p0, String p1);

  /// No description provided for @recordsDaySummary.
  ///
  /// In ja, this message translates to:
  /// **'{p0}回・{p1}'**
  String recordsDaySummary(int p0, String p1);

  /// No description provided for @recordsNote.
  ///
  /// In ja, this message translates to:
  /// **'単語数・端末名は練習した時点のものです。'**
  String get recordsNote;

  /// No description provided for @recordsRecallBadge.
  ///
  /// In ja, this message translates to:
  /// **'思い出す'**
  String get recordsRecallBadge;

  /// No description provided for @recordsRowBest.
  ///
  /// In ja, this message translates to:
  /// **'ベスト'**
  String get recordsRowBest;

  /// No description provided for @recordsRowWords.
  ///
  /// In ja, this message translates to:
  /// **'{p0}語'**
  String recordsRowWords(int p0);

  /// No description provided for @recordsRowPerWordUnit.
  ///
  /// In ja, this message translates to:
  /// **'秒/語'**
  String get recordsRowPerWordUnit;

  /// No description provided for @recordsRowDeleteLabel.
  ///
  /// In ja, this message translates to:
  /// **'{p0}（{p1}）の記録を削除'**
  String recordsRowDeleteLabel(String p0, String p1);

  /// No description provided for @recordsDeleteTitle.
  ///
  /// In ja, this message translates to:
  /// **'この練習記録を削除しますか？'**
  String get recordsDeleteTitle;

  /// No description provided for @recordsDeleteDescription.
  ///
  /// In ja, this message translates to:
  /// **'「{p0}」の記録を1件削除します。'**
  String recordsDeleteDescription(String p0);

  /// No description provided for @recordsDeleteDone.
  ///
  /// In ja, this message translates to:
  /// **'「{p0}」の練習記録（{p1}）を削除しました。'**
  String recordsDeleteDone(String p0, String p1);

  /// No description provided for @recordsEmptyTitle.
  ///
  /// In ja, this message translates to:
  /// **'まだ練習記録がありません'**
  String get recordsEmptyTitle;

  /// No description provided for @recordsEmptyDescription.
  ///
  /// In ja, this message translates to:
  /// **'「練習する」でリストを最後まで入力すると、所要時間・正確率・ミス・使った端末がここに残ります。'**
  String get recordsEmptyDescription;

  /// No description provided for @recordsEmptyPractice.
  ///
  /// In ja, this message translates to:
  /// **'練習する'**
  String get recordsEmptyPractice;

  /// No description provided for @recordsFilteredEmptyTitle.
  ///
  /// In ja, this message translates to:
  /// **'条件に合う記録はありません'**
  String get recordsFilteredEmptyTitle;

  /// No description provided for @recordsFilteredEmptyDescription.
  ///
  /// In ja, this message translates to:
  /// **'リストや端末の条件を変えてください。'**
  String get recordsFilteredEmptyDescription;

  /// No description provided for @settingsTitle.
  ///
  /// In ja, this message translates to:
  /// **'一般'**
  String get settingsTitle;

  /// No description provided for @settingsDescription.
  ///
  /// In ja, this message translates to:
  /// **'Typleの表示と保存先に関する設定です。'**
  String get settingsDescription;

  /// No description provided for @settingsLanguageHeading.
  ///
  /// In ja, this message translates to:
  /// **'表示言語'**
  String get settingsLanguageHeading;

  /// No description provided for @settingsLanguageDescription.
  ///
  /// In ja, this message translates to:
  /// **'画面に表示する言語を選びます。単語リストの内容や練習記録は変わりません。'**
  String get settingsLanguageDescription;

  /// No description provided for @settingsLanguageNote.
  ///
  /// In ja, this message translates to:
  /// **'選んだ言語はこのアプリに保存されます。'**
  String get settingsLanguageNote;

  /// No description provided for @settingsLanguageCurrent.
  ///
  /// In ja, this message translates to:
  /// **'使用中'**
  String get settingsLanguageCurrent;

  /// No description provided for @settingsLanguageNamesJa.
  ///
  /// In ja, this message translates to:
  /// **'日本語'**
  String get settingsLanguageNamesJa;

  /// No description provided for @settingsLanguageNamesEn.
  ///
  /// In ja, this message translates to:
  /// **'English'**
  String get settingsLanguageNamesEn;

  /// No description provided for @settingsLanguagesJa.
  ///
  /// In ja, this message translates to:
  /// **'日本語'**
  String get settingsLanguagesJa;

  /// No description provided for @settingsLanguagesEn.
  ///
  /// In ja, this message translates to:
  /// **'英語'**
  String get settingsLanguagesEn;

  /// No description provided for @wordListsPageTitle.
  ///
  /// In ja, this message translates to:
  /// **'単語リスト'**
  String get wordListsPageTitle;

  /// No description provided for @wordListsPageDescription.
  ///
  /// In ja, this message translates to:
  /// **'練習に使う単語リストを作成・編集します。CSVで書き出すと、別の端末やアカウントで読み込めます。'**
  String get wordListsPageDescription;

  /// No description provided for @wordListsPageNotFound.
  ///
  /// In ja, this message translates to:
  /// **'開こうとした単語リストは見つかりません。削除された可能性があります。'**
  String get wordListsPageNotFound;

  /// No description provided for @wordListsPageEditTitle.
  ///
  /// In ja, this message translates to:
  /// **'単語リストを編集'**
  String get wordListsPageEditTitle;

  /// No description provided for @wordListsPageCreateTitle.
  ///
  /// In ja, this message translates to:
  /// **'単語リストを作成'**
  String get wordListsPageCreateTitle;

  /// No description provided for @wordListsPageEditDescription.
  ///
  /// In ja, this message translates to:
  /// **'{p0}語 · {p1}'**
  String wordListsPageEditDescription(int p0, String p1);

  /// No description provided for @wordListsPageCreated.
  ///
  /// In ja, this message translates to:
  /// **'「{p0}」を作成しました。'**
  String wordListsPageCreated(String p0);

  /// No description provided for @wordListsPageDeleted.
  ///
  /// In ja, this message translates to:
  /// **'「{p0}」を削除しました。'**
  String wordListsPageDeleted(String p0);

  /// No description provided for @wordListsManagerHeading.
  ///
  /// In ja, this message translates to:
  /// **'保存済みのリスト'**
  String get wordListsManagerHeading;

  /// No description provided for @wordListsManagerCreate.
  ///
  /// In ja, this message translates to:
  /// **'新しいリストを作成'**
  String get wordListsManagerCreate;

  /// No description provided for @wordListsManagerSearch.
  ///
  /// In ja, this message translates to:
  /// **'リスト名・単語で検索'**
  String get wordListsManagerSearch;

  /// No description provided for @wordListsManagerCountFiltered.
  ///
  /// In ja, this message translates to:
  /// **'{p0}件 / 全{p1}件'**
  String wordListsManagerCountFiltered(int p0, int p1);

  /// No description provided for @wordListsManagerCount.
  ///
  /// In ja, this message translates to:
  /// **'{p0}件'**
  String wordListsManagerCount(int p0);

  /// No description provided for @wordListsManagerNoMatch.
  ///
  /// In ja, this message translates to:
  /// **'「{p0}」に一致するリストはありません。リスト名と単語から探します。'**
  String wordListsManagerNoMatch(String p0);

  /// No description provided for @wordListsManagerCsvNote.
  ///
  /// In ja, this message translates to:
  /// **'CSVエクスポートは表示する単語・入力する文字・補足を保存します（練習記録は含みません）。作成・編集画面の「CSV・TSVを読み込む」で使えます。'**
  String get wordListsManagerCsvNote;

  /// No description provided for @wordListsDeleteTitle.
  ///
  /// In ja, this message translates to:
  /// **'「{p0}」を削除しますか？'**
  String wordListsDeleteTitle(String p0);

  /// No description provided for @wordListsDeleteWithRecords.
  ///
  /// In ja, this message translates to:
  /// **'単語リストと、このリストの練習記録をすべて削除します。'**
  String get wordListsDeleteWithRecords;

  /// No description provided for @wordListsDeleteListOnly.
  ///
  /// In ja, this message translates to:
  /// **'単語リストを削除します。'**
  String get wordListsDeleteListOnly;

  /// No description provided for @wordListsOrderLabel.
  ///
  /// In ja, this message translates to:
  /// **'並び順'**
  String get wordListsOrderLabel;

  /// No description provided for @wordListsOrderAdded.
  ///
  /// In ja, this message translates to:
  /// **'追加した順'**
  String get wordListsOrderAdded;

  /// No description provided for @wordListsOrderPracticed.
  ///
  /// In ja, this message translates to:
  /// **'最近練習した順'**
  String get wordListsOrderPracticed;

  /// No description provided for @wordListsOrderName.
  ///
  /// In ja, this message translates to:
  /// **'名前順'**
  String get wordListsOrderName;

  /// No description provided for @wordListsOrderWords.
  ///
  /// In ja, this message translates to:
  /// **'単語が多い順'**
  String get wordListsOrderWords;

  /// No description provided for @wordListsEmptyTitle.
  ///
  /// In ja, this message translates to:
  /// **'単語リストはまだありません'**
  String get wordListsEmptyTitle;

  /// No description provided for @wordListsEmptyDescription.
  ///
  /// In ja, this message translates to:
  /// **'練習したい単語と、正解として入力する文字を登録します。CSV・TSVファイルから読み込むこともできます。'**
  String get wordListsEmptyDescription;

  /// No description provided for @wordListsRowSeparator.
  ///
  /// In ja, this message translates to:
  /// **'・'**
  String get wordListsRowSeparator;

  /// No description provided for @wordListsRowMore.
  ///
  /// In ja, this message translates to:
  /// **'{p0} ほか{p1}語'**
  String wordListsRowMore(String p0, int p1);

  /// No description provided for @wordListsRowWordCount.
  ///
  /// In ja, this message translates to:
  /// **'{p0}語'**
  String wordListsRowWordCount(int p0);

  /// No description provided for @wordListsRowNotPracticed.
  ///
  /// In ja, this message translates to:
  /// **'まだ練習していません'**
  String get wordListsRowNotPracticed;

  /// No description provided for @wordListsRowPracticed.
  ///
  /// In ja, this message translates to:
  /// **'練習 {p0}回 · 最終 {p1}'**
  String wordListsRowPracticed(int p0, String p1);

  /// No description provided for @wordListsRowPracticeList.
  ///
  /// In ja, this message translates to:
  /// **'{p0} を練習'**
  String wordListsRowPracticeList(String p0);

  /// No description provided for @wordListsRowEdit.
  ///
  /// In ja, this message translates to:
  /// **'編集'**
  String get wordListsRowEdit;

  /// No description provided for @wordListsRowOfficial.
  ///
  /// In ja, this message translates to:
  /// **'公式'**
  String get wordListsRowOfficial;

  /// No description provided for @wordListsRowEditList.
  ///
  /// In ja, this message translates to:
  /// **'{p0} を編集'**
  String wordListsRowEditList(String p0);

  /// No description provided for @wordListsRowMoreFor.
  ///
  /// In ja, this message translates to:
  /// **'{p0} のその他の操作'**
  String wordListsRowMoreFor(String p0);

  /// No description provided for @wordListsRowPracticeThis.
  ///
  /// In ja, this message translates to:
  /// **'このリストを練習'**
  String get wordListsRowPracticeThis;

  /// No description provided for @wordListsRowRankings.
  ///
  /// In ja, this message translates to:
  /// **'ベスト記録を見る'**
  String get wordListsRowRankings;

  /// No description provided for @wordListsRowRecords.
  ///
  /// In ja, this message translates to:
  /// **'練習記録を見る'**
  String get wordListsRowRecords;

  /// No description provided for @wordListsRowExport.
  ///
  /// In ja, this message translates to:
  /// **'CSVエクスポート'**
  String get wordListsRowExport;

  /// No description provided for @wordListsRowCopy.
  ///
  /// In ja, this message translates to:
  /// **'複製'**
  String get wordListsRowCopy;

  /// No description provided for @wordListsRowDelete.
  ///
  /// In ja, this message translates to:
  /// **'削除'**
  String get wordListsRowDelete;

  /// No description provided for @wordListsWordRowDrag.
  ///
  /// In ja, this message translates to:
  /// **'単語 {p0} をドラッグして並べ替え'**
  String wordListsWordRowDrag(int p0);

  /// No description provided for @wordListsEditorBack.
  ///
  /// In ja, this message translates to:
  /// **'単語リスト'**
  String get wordListsEditorBack;

  /// No description provided for @wordListsEditorDescription.
  ///
  /// In ja, this message translates to:
  /// **'タイピングで表示する単語と、正解として入力する文字を登録します。'**
  String get wordListsEditorDescription;

  /// No description provided for @wordListsEditorDisplayRequired.
  ///
  /// In ja, this message translates to:
  /// **'表示する単語を入力するか、この行を削除してください（空の行は保存できません）。'**
  String get wordListsEditorDisplayRequired;

  /// No description provided for @wordListsEditorInputBlank.
  ///
  /// In ja, this message translates to:
  /// **'入力する文字が空白だけです。空欄にすると表示する単語と同じになります。'**
  String get wordListsEditorInputBlank;

  /// No description provided for @wordListsEditorName.
  ///
  /// In ja, this message translates to:
  /// **'単語リスト名'**
  String get wordListsEditorName;

  /// No description provided for @wordListsEditorNameHelp.
  ///
  /// In ja, this message translates to:
  /// **'練習画面と単語リスト一覧に表示されます。'**
  String get wordListsEditorNameHelp;

  /// No description provided for @wordListsEditorWords.
  ///
  /// In ja, this message translates to:
  /// **'単語'**
  String get wordListsEditorWords;

  /// No description provided for @wordListsEditorDisplay.
  ///
  /// In ja, this message translates to:
  /// **'表示する単語'**
  String get wordListsEditorDisplay;

  /// No description provided for @wordListsEditorInput.
  ///
  /// In ja, this message translates to:
  /// **'入力する文字'**
  String get wordListsEditorInput;

  /// No description provided for @wordListsEditorInputHint.
  ///
  /// In ja, this message translates to:
  /// **'空欄なら表示と同じ'**
  String get wordListsEditorInputHint;

  /// No description provided for @wordListsEditorAnnotationOptional.
  ///
  /// In ja, this message translates to:
  /// **'補足（任意）'**
  String get wordListsEditorAnnotationOptional;

  /// No description provided for @wordListsEditorDisplayLabel.
  ///
  /// In ja, this message translates to:
  /// **'表示する単語 {p0}'**
  String wordListsEditorDisplayLabel(int p0);

  /// No description provided for @wordListsEditorDisplayPlaceholder.
  ///
  /// In ja, this message translates to:
  /// **'単語を入力'**
  String get wordListsEditorDisplayPlaceholder;

  /// No description provided for @wordListsEditorInputLabel.
  ///
  /// In ja, this message translates to:
  /// **'入力する文字 {p0}'**
  String wordListsEditorInputLabel(int p0);

  /// No description provided for @wordListsEditorAnnotationLabel.
  ///
  /// In ja, this message translates to:
  /// **'補足 {p0}'**
  String wordListsEditorAnnotationLabel(int p0);

  /// No description provided for @wordListsEditorAnnotationPlaceholder.
  ///
  /// In ja, this message translates to:
  /// **'読み・意味など'**
  String get wordListsEditorAnnotationPlaceholder;

  /// No description provided for @wordListsEditorWordActions.
  ///
  /// In ja, this message translates to:
  /// **'単語 {p0} の操作'**
  String wordListsEditorWordActions(int p0);

  /// No description provided for @wordListsEditorMoveUp.
  ///
  /// In ja, this message translates to:
  /// **'上へ移動'**
  String get wordListsEditorMoveUp;

  /// No description provided for @wordListsEditorMoveDown.
  ///
  /// In ja, this message translates to:
  /// **'下へ移動'**
  String get wordListsEditorMoveDown;

  /// No description provided for @wordListsEditorMoveFirst.
  ///
  /// In ja, this message translates to:
  /// **'先頭へ移動'**
  String get wordListsEditorMoveFirst;

  /// No description provided for @wordListsEditorMoveLast.
  ///
  /// In ja, this message translates to:
  /// **'末尾へ移動'**
  String get wordListsEditorMoveLast;

  /// No description provided for @wordListsEditorDeleteWord.
  ///
  /// In ja, this message translates to:
  /// **'この単語を削除'**
  String get wordListsEditorDeleteWord;

  /// No description provided for @wordListsEditorDeleteWordN.
  ///
  /// In ja, this message translates to:
  /// **'単語 {p0} を削除'**
  String wordListsEditorDeleteWordN(int p0);

  /// No description provided for @wordListsEditorAddWord.
  ///
  /// In ja, this message translates to:
  /// **'単語を追加'**
  String get wordListsEditorAddWord;

  /// No description provided for @wordListsEditorShortcutNext.
  ///
  /// In ja, this message translates to:
  /// **'次の欄へ（最後の単語では行を追加）'**
  String get wordListsEditorShortcutNext;

  /// No description provided for @wordListsEditorShortcutSave.
  ///
  /// In ja, this message translates to:
  /// **'保存'**
  String get wordListsEditorShortcutSave;

  /// No description provided for @wordListsEditorShortcutDrag.
  ///
  /// In ja, this message translates to:
  /// **'ドラッグで並べ替え'**
  String get wordListsEditorShortcutDrag;

  /// No description provided for @wordListsEditorRecount.
  ///
  /// In ja, this message translates to:
  /// **'単語数が{p0}語から{p1}語に変わります。{p0}語で練習した記録（{p2}件）は残りますが、ベスト記録の順位には含まれなくなります。'**
  String wordListsEditorRecount(int p0, int p1, int p2);

  /// No description provided for @wordListsEditorErrorCount.
  ///
  /// In ja, this message translates to:
  /// **'{p0}件のエラーがあります'**
  String wordListsEditorErrorCount(int p0);

  /// No description provided for @wordListsEditorUnsaved.
  ///
  /// In ja, this message translates to:
  /// **'未保存の変更があります'**
  String get wordListsEditorUnsaved;

  /// No description provided for @wordListsEditorNoChanges.
  ///
  /// In ja, this message translates to:
  /// **'変更はありません'**
  String get wordListsEditorNoChanges;

  /// No description provided for @wordListsEditorWordTotal.
  ///
  /// In ja, this message translates to:
  /// **'・ {p0}語'**
  String wordListsEditorWordTotal(int p0);

  /// No description provided for @wordListsEditorSave.
  ///
  /// In ja, this message translates to:
  /// **'保存'**
  String get wordListsEditorSave;

  /// No description provided for @wordListsEditorDiscardTitle.
  ///
  /// In ja, this message translates to:
  /// **'保存していない変更があります'**
  String get wordListsEditorDiscardTitle;

  /// No description provided for @wordListsEditorDiscardDescription.
  ///
  /// In ja, this message translates to:
  /// **'このまま移動すると、入力した内容は失われます。'**
  String get wordListsEditorDiscardDescription;

  /// No description provided for @wordListsEditorKeepEditing.
  ///
  /// In ja, this message translates to:
  /// **'編集を続ける'**
  String get wordListsEditorKeepEditing;

  /// No description provided for @wordListsEditorDiscard.
  ///
  /// In ja, this message translates to:
  /// **'破棄して移動'**
  String get wordListsEditorDiscard;

  /// No description provided for @wordListsImportOpen.
  ///
  /// In ja, this message translates to:
  /// **'CSV・TSVを読み込む'**
  String get wordListsImportOpen;

  /// No description provided for @wordListsImportExisting.
  ///
  /// In ja, this message translates to:
  /// **'入力済みの単語の扱い'**
  String get wordListsImportExisting;

  /// No description provided for @wordListsImportAppendHint.
  ///
  /// In ja, this message translates to:
  /// **'入力済みの{p0}語のあとに{p1}語を追加できます。'**
  String wordListsImportAppendHint(int p0, int p1);

  /// No description provided for @wordListsImportAdd.
  ///
  /// In ja, this message translates to:
  /// **'{p0}語を追加'**
  String wordListsImportAdd(int p0);

  /// No description provided for @wordListsImportReplaceWith.
  ///
  /// In ja, this message translates to:
  /// **'{p0}語で置き換える'**
  String wordListsImportReplaceWith(int p0);

  /// No description provided for @errorsWorkspaceRequestFailed.
  ///
  /// In ja, this message translates to:
  /// **'データを取得・保存できませんでした。'**
  String get errorsWorkspaceRequestFailed;

  /// No description provided for @errorsInvalidServerData.
  ///
  /// In ja, this message translates to:
  /// **'サーバーからのデータが不正です。'**
  String get errorsInvalidServerData;

  /// No description provided for @errorsLoginRequired.
  ///
  /// In ja, this message translates to:
  /// **'ログインしてください。'**
  String get errorsLoginRequired;

  /// No description provided for @errorsDatabaseUnavailable.
  ///
  /// In ja, this message translates to:
  /// **'DBに接続できません。しばらくしてから再試行してください。'**
  String get errorsDatabaseUnavailable;

  /// No description provided for @errorsForbiddenRequest.
  ///
  /// In ja, this message translates to:
  /// **'許可されていないリクエストです。'**
  String get errorsForbiddenRequest;

  /// No description provided for @errorsEmptyRequest.
  ///
  /// In ja, this message translates to:
  /// **'データがありません。'**
  String get errorsEmptyRequest;

  /// No description provided for @errorsWorkspaceTooLarge.
  ///
  /// In ja, this message translates to:
  /// **'保存データは1MB以内にしてください。'**
  String get errorsWorkspaceTooLarge;

  /// No description provided for @errorsLoginAccountChanged.
  ///
  /// In ja, this message translates to:
  /// **'ログインアカウントが変わりました。画面を開き直してください。'**
  String get errorsLoginAccountChanged;

  /// No description provided for @errorsInvalidWorkspace.
  ///
  /// In ja, this message translates to:
  /// **'保存データの形式やサイズを確認してください。'**
  String get errorsInvalidWorkspace;

  /// No description provided for @errorsConflict.
  ///
  /// In ja, this message translates to:
  /// **'別の画面で更新されています。最新データを読み込んでから再試行してください。'**
  String get errorsConflict;

  /// No description provided for @errorsWorkspaceSaveFailed.
  ///
  /// In ja, this message translates to:
  /// **'保存できませんでした。入力内容を残したまま再試行できます。'**
  String get errorsWorkspaceSaveFailed;

  /// No description provided for @errorsGuestReadFailed.
  ///
  /// In ja, this message translates to:
  /// **'ブラウザーの保存データを読み込めません。元のデータは変更していません。'**
  String get errorsGuestReadFailed;

  /// No description provided for @errorsGuestQuotaExceeded.
  ///
  /// In ja, this message translates to:
  /// **'保存できるデータ量を超えています。単語リストや記録を整理してください。'**
  String get errorsGuestQuotaExceeded;

  /// No description provided for @errorsGuestWriteFailed.
  ///
  /// In ja, this message translates to:
  /// **'ブラウザーに保存できません。空き容量や保存設定を確認して再試行してください。'**
  String get errorsGuestWriteFailed;

  /// No description provided for @errorsLoadFailed.
  ///
  /// In ja, this message translates to:
  /// **'読み込みに失敗しました。'**
  String get errorsLoadFailed;

  /// No description provided for @errorsSaveFailed.
  ///
  /// In ja, this message translates to:
  /// **'保存に失敗しました。もう一度お試しください。'**
  String get errorsSaveFailed;

  /// No description provided for @errorsListNameRequired.
  ///
  /// In ja, this message translates to:
  /// **'単語リスト名を入力してください。'**
  String get errorsListNameRequired;

  /// No description provided for @errorsListNameDuplicate.
  ///
  /// In ja, this message translates to:
  /// **'同じ名前の単語リストがあります。別の名前を指定してください。'**
  String get errorsListNameDuplicate;

  /// No description provided for @errorsWordsRequired.
  ///
  /// In ja, this message translates to:
  /// **'単語を1つ以上追加してください。'**
  String get errorsWordsRequired;

  /// No description provided for @errorsWordFieldsRequired.
  ///
  /// In ja, this message translates to:
  /// **'表示する単語と入力する文字をすべて入力してください。'**
  String get errorsWordFieldsRequired;

  /// No description provided for @errorsSavedDataUnreadable.
  ///
  /// In ja, this message translates to:
  /// **'保存データの形式を読み取れません。'**
  String get errorsSavedDataUnreadable;

  /// No description provided for @errorsSavedDataCorrupted.
  ///
  /// In ja, this message translates to:
  /// **'保存データが壊れています。元のデータは変更していません。'**
  String get errorsSavedDataCorrupted;

  /// No description provided for @errorsListDeleted.
  ///
  /// In ja, this message translates to:
  /// **'この単語リストは削除されています。画面を開き直してください。'**
  String get errorsListDeleted;

  /// No description provided for @errorsPackFollowed.
  ///
  /// In ja, this message translates to:
  /// **'公式パックの単語リストは編集・削除できません。複製すると自分のリストとして編集できます。'**
  String get errorsPackFollowed;

  /// No description provided for @errorsListLimit.
  ///
  /// In ja, this message translates to:
  /// **'単語リストは{max}件まで保存できます。'**
  String errorsListLimit(String max);

  /// No description provided for @errorsImportFileType.
  ///
  /// In ja, this message translates to:
  /// **'CSVまたはTSVファイルを選択してください。'**
  String get errorsImportFileType;

  /// No description provided for @errorsImportFileEncoding.
  ///
  /// In ja, this message translates to:
  /// **'UTF-8形式で保存したファイルを選択してください。'**
  String get errorsImportFileEncoding;

  /// No description provided for @errorsImportTooLarge.
  ///
  /// In ja, this message translates to:
  /// **'ファイルは1 MiB以内にしてください。'**
  String get errorsImportTooLarge;

  /// No description provided for @errorsImportQuote.
  ///
  /// In ja, this message translates to:
  /// **'{line}行目の引用符の形式が正しくありません。'**
  String errorsImportQuote(String line);

  /// No description provided for @errorsImportHeaderRequired.
  ///
  /// In ja, this message translates to:
  /// **'見出しに input と display が必要です。annotation は省略できます。'**
  String get errorsImportHeaderRequired;

  /// No description provided for @errorsImportHeaderDuplicate.
  ///
  /// In ja, this message translates to:
  /// **'見出しのカラム名が重複しています。'**
  String get errorsImportHeaderDuplicate;

  /// No description provided for @errorsImportHeaderUnknown.
  ///
  /// In ja, this message translates to:
  /// **'カラム名は input、display、annotation を使用してください。'**
  String get errorsImportHeaderUnknown;

  /// No description provided for @errorsImportNoRows.
  ///
  /// In ja, this message translates to:
  /// **'単語を1行以上追加してください。'**
  String get errorsImportNoRows;

  /// No description provided for @errorsImportTooManyRows.
  ///
  /// In ja, this message translates to:
  /// **'単語は1リストにつき1,000件までです。'**
  String get errorsImportTooManyRows;

  /// No description provided for @errorsImportColumnCount.
  ///
  /// In ja, this message translates to:
  /// **'{line}行目のカラム数が見出しと一致しません。'**
  String errorsImportColumnCount(String line);

  /// No description provided for @errorsImportFieldRequired.
  ///
  /// In ja, this message translates to:
  /// **'{line}行目の input と display は必須です。'**
  String errorsImportFieldRequired(String line);

  /// No description provided for @errorsImportFieldTooLong.
  ///
  /// In ja, this message translates to:
  /// **'{line}行目が文字数の上限を超えています（input・display: 1,000文字、annotation: 2,000文字）。'**
  String errorsImportFieldTooLong(String line);

  /// No description provided for @errorsDeviceDataInvalid.
  ///
  /// In ja, this message translates to:
  /// **'端末データの形式を確認してください。'**
  String get errorsDeviceDataInvalid;

  /// No description provided for @errorsDeviceNameRequired.
  ///
  /// In ja, this message translates to:
  /// **'端末名を入力してください。'**
  String get errorsDeviceNameRequired;

  /// No description provided for @errorsDeviceNameTooLong.
  ///
  /// In ja, this message translates to:
  /// **'端末名は{max}文字以内で入力してください。'**
  String errorsDeviceNameTooLong(String max);

  /// No description provided for @errorsDeviceLayoutTooLong.
  ///
  /// In ja, this message translates to:
  /// **'配列・メモは{max}文字以内で入力してください。'**
  String errorsDeviceLayoutTooLong(String max);

  /// No description provided for @errorsDeviceDeleted.
  ///
  /// In ja, this message translates to:
  /// **'この端末は別の画面で削除されています。'**
  String get errorsDeviceDeleted;

  /// No description provided for @errorsDeviceNameDuplicate.
  ///
  /// In ja, this message translates to:
  /// **'「{name}」はすでに登録されています。別の名前にしてください。'**
  String errorsDeviceNameDuplicate(String name);

  /// No description provided for @errorsDeviceLimit.
  ///
  /// In ja, this message translates to:
  /// **'端末は{max}台まで登録できます。使わなくなった端末を削除してから追加してください。'**
  String errorsDeviceLimit(String max);

  /// No description provided for @errorsPracticeIncomplete.
  ///
  /// In ja, this message translates to:
  /// **'練習が完了していません。'**
  String get errorsPracticeIncomplete;

  /// No description provided for @errorsRecordListDeleted.
  ///
  /// In ja, this message translates to:
  /// **'単語リストが削除されているため、記録を保存できません。'**
  String get errorsRecordListDeleted;

  /// No description provided for @errorsLocalReadFailed.
  ///
  /// In ja, this message translates to:
  /// **'このアプリの保存データを読み込めません。元のデータは変更していません。'**
  String get errorsLocalReadFailed;

  /// No description provided for @errorsLocalWriteFailed.
  ///
  /// In ja, this message translates to:
  /// **'このアプリに保存できません。空き容量を確認して再試行してください。'**
  String get errorsLocalWriteFailed;

  /// No description provided for @practiceModeLabel.
  ///
  /// In ja, this message translates to:
  /// **'練習の方法'**
  String get practiceModeLabel;

  /// No description provided for @practiceModeTyping.
  ///
  /// In ja, this message translates to:
  /// **'タイピング'**
  String get practiceModeTyping;

  /// No description provided for @practiceModeWriting.
  ///
  /// In ja, this message translates to:
  /// **'Handwriting'**
  String get practiceModeWriting;

  /// No description provided for @practiceWritingMethodLabel.
  ///
  /// In ja, this message translates to:
  /// **'書き方'**
  String get practiceWritingMethodLabel;

  /// No description provided for @practiceWritingCanvas.
  ///
  /// In ja, this message translates to:
  /// **'画面に書く'**
  String get practiceWritingCanvas;

  /// No description provided for @practiceWritingSystem.
  ///
  /// In ja, this message translates to:
  /// **'OS の手書き入力'**
  String get practiceWritingSystem;

  /// No description provided for @practiceWritingUnsupported.
  ///
  /// In ja, this message translates to:
  /// **'この端末はこの言語の手書きを読み取れないため、OS の手書き入力を使います。'**
  String get practiceWritingUnsupported;

  /// No description provided for @practiceWritingCopyThis.
  ///
  /// In ja, this message translates to:
  /// **'書き写す単語：{p0}'**
  String practiceWritingCopyThis(String p0);

  /// No description provided for @practiceWritingCanvasLabel.
  ///
  /// In ja, this message translates to:
  /// **'手書きの欄'**
  String get practiceWritingCanvasLabel;

  /// No description provided for @practiceWritingInput.
  ///
  /// In ja, this message translates to:
  /// **'ここに手書きで入力'**
  String get practiceWritingInput;

  /// No description provided for @practiceWritingUndo.
  ///
  /// In ja, this message translates to:
  /// **'1画戻す'**
  String get practiceWritingUndo;

  /// No description provided for @practiceWritingClear.
  ///
  /// In ja, this message translates to:
  /// **'消す'**
  String get practiceWritingClear;

  /// No description provided for @practiceWritingCheck.
  ///
  /// In ja, this message translates to:
  /// **'判定'**
  String get practiceWritingCheck;

  /// No description provided for @practiceWritingSkip.
  ///
  /// In ja, this message translates to:
  /// **'飛ばす'**
  String get practiceWritingSkip;

  /// No description provided for @practiceWritingRead.
  ///
  /// In ja, this message translates to:
  /// **'「{p0}」と読めました'**
  String practiceWritingRead(String p0);

  /// No description provided for @practiceWritingUnreadable.
  ///
  /// In ja, this message translates to:
  /// **'読み取れませんでした'**
  String get practiceWritingUnreadable;

  /// No description provided for @practiceWritingCanvasHint.
  ///
  /// In ja, this message translates to:
  /// **'見本を書き写してください。手を止めると読み取り、合っていれば次の単語に進みます。'**
  String get practiceWritingCanvasHint;

  /// No description provided for @practiceWritingSystemHint.
  ///
  /// In ja, this message translates to:
  /// **'スクリブルなどの手書きで入力してください。合っていれば次の単語に進みます。'**
  String get practiceWritingSystemHint;

  /// No description provided for @practiceModeSwitchConfirm.
  ///
  /// In ja, this message translates to:
  /// **'中断して切り替える'**
  String get practiceModeSwitchConfirm;

  /// No description provided for @practiceModeSwitchDescription.
  ///
  /// In ja, this message translates to:
  /// **'「{p0}」の進捗（{p1} / {p2} 語）は記録されません。練習の方法を切り替えます。'**
  String practiceModeSwitchDescription(String p0, int p1, int p2);

  /// No description provided for @practiceResultWritingMistakes.
  ///
  /// In ja, this message translates to:
  /// **'ミス {p0} 回'**
  String practiceResultWritingMistakes(int p0);

  /// No description provided for @rankingsModeLabel.
  ///
  /// In ja, this message translates to:
  /// **'練習のモード'**
  String get rankingsModeLabel;

  /// No description provided for @rankingsModeNormal.
  ///
  /// In ja, this message translates to:
  /// **'通常'**
  String get rankingsModeNormal;

  /// No description provided for @rankingsModeRecall.
  ///
  /// In ja, this message translates to:
  /// **'思い出す'**
  String get rankingsModeRecall;

  /// No description provided for @rankingsModeWriting.
  ///
  /// In ja, this message translates to:
  /// **'Handwriting'**
  String get rankingsModeWriting;

  /// No description provided for @recordsWritingBadge.
  ///
  /// In ja, this message translates to:
  /// **'Handwriting'**
  String get recordsWritingBadge;

  /// No description provided for @wordListsEditorWritingToggle.
  ///
  /// In ja, this message translates to:
  /// **'手書き練習（Typle Handwriting）に使う'**
  String get wordListsEditorWritingToggle;

  /// No description provided for @wordListsEditorWritingToggleHelp.
  ///
  /// In ja, this message translates to:
  /// **'このリストを手書きで練習できるようにします。認識する言語は手書きの文字を読み取るときに使います。'**
  String get wordListsEditorWritingToggleHelp;

  /// No description provided for @wordListsEditorWritingLanguage.
  ///
  /// In ja, this message translates to:
  /// **'認識する言語'**
  String get wordListsEditorWritingLanguage;

  /// No description provided for @homeHelpTitle.
  ///
  /// In ja, this message translates to:
  /// **'はじめての方へ'**
  String get homeHelpTitle;

  /// No description provided for @homeHelpGuideTitle.
  ///
  /// In ja, this message translates to:
  /// **'使い方'**
  String get homeHelpGuideTitle;

  /// No description provided for @homeHelpGuideText.
  ///
  /// In ja, this message translates to:
  /// **'練習の始め方、単語リストの作り方、記録の見方（Web 版のページ）'**
  String get homeHelpGuideText;

  /// No description provided for @homeHelpAboutTitle.
  ///
  /// In ja, this message translates to:
  /// **'Typleについて'**
  String get homeHelpAboutTitle;

  /// No description provided for @homeHelpAboutText.
  ///
  /// In ja, this message translates to:
  /// **'できること、データの保存先、バージョン（Web 版のページ）'**
  String get homeHelpAboutText;

  /// No description provided for @homePreviewTitle.
  ///
  /// In ja, this message translates to:
  /// **'練習を続けると、ここに練習の状況が表示されます'**
  String get homePreviewTitle;

  /// No description provided for @homePreviewBadge.
  ///
  /// In ja, this message translates to:
  /// **'見本'**
  String get homePreviewBadge;

  /// No description provided for @homePreviewText.
  ///
  /// In ja, this message translates to:
  /// **'下は見本のデータです。練習すると、今週のまとめ・次に練習するリスト・リスト別の推移が、あなたの記録から表示されます。'**
  String get homePreviewText;

  /// No description provided for @tourStep.
  ///
  /// In ja, this message translates to:
  /// **'ステップ {p0} / {p1}'**
  String tourStep(int p0, int p1);

  /// No description provided for @tourLater.
  ///
  /// In ja, this message translates to:
  /// **'あとで'**
  String get tourLater;

  /// No description provided for @tourNext.
  ///
  /// In ja, this message translates to:
  /// **'次へ'**
  String get tourNext;

  /// No description provided for @tourInterestsHeading.
  ///
  /// In ja, this message translates to:
  /// **'何を打てるようになりたい？'**
  String get tourInterestsHeading;

  /// No description provided for @tourInterestsText.
  ///
  /// In ja, this message translates to:
  /// **'選ぶたびに、右に最初の練習が並びます。'**
  String get tourInterestsText;

  /// No description provided for @tourPacksHeading.
  ///
  /// In ja, this message translates to:
  /// **'この{p0}つから始めよう'**
  String tourPacksHeading(int p0);

  /// No description provided for @tourPacksHeadingOne.
  ///
  /// In ja, this message translates to:
  /// **'この1つから始めよう'**
  String get tourPacksHeadingOne;

  /// No description provided for @tourPacksText.
  ///
  /// In ja, this message translates to:
  /// **'選んだパックのリストで、練習を始めます。ほかの公式パックは「一般」の設定からいつでも追加できます。'**
  String get tourPacksText;

  /// No description provided for @tourPacksTextAdd.
  ///
  /// In ja, this message translates to:
  /// **'選んだパックのリストを、単語リストに追加します。'**
  String get tourPacksTextAdd;

  /// No description provided for @tourPacksKeys.
  ///
  /// In ja, this message translates to:
  /// **'1〜{p0} キーで切り替え、← キーで関心に戻る'**
  String tourPacksKeys(int p0);

  /// No description provided for @tourPacksAdd.
  ///
  /// In ja, this message translates to:
  /// **'追加する'**
  String get tourPacksAdd;

  /// No description provided for @tourPacksAdding.
  ///
  /// In ja, this message translates to:
  /// **'追加しています…'**
  String get tourPacksAdding;

  /// No description provided for @tourPacksBack.
  ///
  /// In ja, this message translates to:
  /// **'戻る'**
  String get tourPacksBack;

  /// No description provided for @tourPacksSelect.
  ///
  /// In ja, this message translates to:
  /// **'{p0} を選ぶ'**
  String tourPacksSelect(String p0);

  /// No description provided for @tourPacksStats.
  ///
  /// In ja, this message translates to:
  /// **'{p0}リスト・{p1}語'**
  String tourPacksStats(int p0, int p1);

  /// No description provided for @tourPacksFirst.
  ///
  /// In ja, this message translates to:
  /// **'最初のリスト：{p0}'**
  String tourPacksFirst(String p0);

  /// No description provided for @tourPanelTitle.
  ///
  /// In ja, this message translates to:
  /// **'あなたの最初の練習'**
  String get tourPanelTitle;

  /// No description provided for @tourPanelEmpty.
  ///
  /// In ja, this message translates to:
  /// **'関心を選ぶと、ここに練習が並びます。'**
  String get tourPanelEmpty;

  /// No description provided for @tourStartHeading.
  ///
  /// In ja, this message translates to:
  /// **'準備ができました'**
  String get tourStartHeading;

  /// No description provided for @tourStartText.
  ///
  /// In ja, this message translates to:
  /// **'「{p0}」の最初の単語から打ってみましょう。ほかのリストは「練習する」の画面から選べます。'**
  String tourStartText(String p0);

  /// No description provided for @tourStartButton.
  ///
  /// In ja, this message translates to:
  /// **'練習を始める'**
  String get tourStartButton;

  /// No description provided for @interestsParentLanguage.
  ///
  /// In ja, this message translates to:
  /// **'語学'**
  String get interestsParentLanguage;

  /// No description provided for @interestsParentProgramming.
  ///
  /// In ja, this message translates to:
  /// **'プログラミング'**
  String get interestsParentProgramming;

  /// No description provided for @interestsNameZh.
  ///
  /// In ja, this message translates to:
  /// **'中国語'**
  String get interestsNameZh;

  /// No description provided for @interestsNameRu.
  ///
  /// In ja, this message translates to:
  /// **'ロシア語'**
  String get interestsNameRu;

  /// No description provided for @interestsNameKo.
  ///
  /// In ja, this message translates to:
  /// **'韓国語'**
  String get interestsNameKo;

  /// No description provided for @interestsNameEn.
  ///
  /// In ja, this message translates to:
  /// **'英語'**
  String get interestsNameEn;

  /// No description provided for @interestsNameEs.
  ///
  /// In ja, this message translates to:
  /// **'スペイン語'**
  String get interestsNameEs;

  /// No description provided for @interestsNameFr.
  ///
  /// In ja, this message translates to:
  /// **'フランス語'**
  String get interestsNameFr;

  /// No description provided for @interestsNameDe.
  ///
  /// In ja, this message translates to:
  /// **'ドイツ語'**
  String get interestsNameDe;

  /// No description provided for @interestsNameCs.
  ///
  /// In ja, this message translates to:
  /// **'チェコ語'**
  String get interestsNameCs;

  /// No description provided for @interestsNameJa.
  ///
  /// In ja, this message translates to:
  /// **'日本語'**
  String get interestsNameJa;

  /// No description provided for @interestsNameGo.
  ///
  /// In ja, this message translates to:
  /// **'Go'**
  String get interestsNameGo;

  /// No description provided for @interestsNameKotlin.
  ///
  /// In ja, this message translates to:
  /// **'Kotlin'**
  String get interestsNameKotlin;

  /// No description provided for @interestsNameJava.
  ///
  /// In ja, this message translates to:
  /// **'Java'**
  String get interestsNameJava;

  /// No description provided for @interestsNameTypescript.
  ///
  /// In ja, this message translates to:
  /// **'TypeScript'**
  String get interestsNameTypescript;

  /// No description provided for @interestsNamePhp.
  ///
  /// In ja, this message translates to:
  /// **'PHP'**
  String get interestsNamePhp;

  /// No description provided for @interestsNameRuby.
  ///
  /// In ja, this message translates to:
  /// **'Ruby'**
  String get interestsNameRuby;

  /// No description provided for @interestsNameSql.
  ///
  /// In ja, this message translates to:
  /// **'SQL'**
  String get interestsNameSql;

  /// No description provided for @interestsNameLinux.
  ///
  /// In ja, this message translates to:
  /// **'Linux'**
  String get interestsNameLinux;

  /// No description provided for @interestsNameVim.
  ///
  /// In ja, this message translates to:
  /// **'Vim'**
  String get interestsNameVim;

  /// No description provided for @interestsNameTest.
  ///
  /// In ja, this message translates to:
  /// **'テスト'**
  String get interestsNameTest;

  /// No description provided for @interestsNameNode.
  ///
  /// In ja, this message translates to:
  /// **'Node.js'**
  String get interestsNameNode;

  /// No description provided for @interestsNameShell.
  ///
  /// In ja, this message translates to:
  /// **'シェル'**
  String get interestsNameShell;

  /// No description provided for @interestsNameCloud.
  ///
  /// In ja, this message translates to:
  /// **'クラウド'**
  String get interestsNameCloud;

  /// No description provided for @settingsPacksHeading.
  ///
  /// In ja, this message translates to:
  /// **'公式パック'**
  String get settingsPacksHeading;

  /// No description provided for @settingsPacksDescription.
  ///
  /// In ja, this message translates to:
  /// **'関心を選んで、入門の公式パックのリストを単語リストに追加します（はじめにのツアー）。'**
  String get settingsPacksDescription;

  /// No description provided for @settingsPacksOpen.
  ///
  /// In ja, this message translates to:
  /// **'関心から公式パックを追加'**
  String get settingsPacksOpen;

  /// No description provided for @settingsRomajiHeading.
  ///
  /// In ja, this message translates to:
  /// **'日本語のローマ字入力'**
  String get settingsRomajiHeading;

  /// No description provided for @settingsRomajiDescription.
  ///
  /// In ja, this message translates to:
  /// **'かなを入力する単語は、日本語入力をオフにしてローマ字で入力できます。し → shi・si、しゃ → sha・sya のように、よく使うつづりはどれも正解になります。日本語入力で確定したかなも正解になります。練習中は入力欄の下にローマ字の例が出ます。'**
  String get settingsRomajiDescription;

  /// No description provided for @settingsRomajiKana.
  ///
  /// In ja, this message translates to:
  /// **'かな'**
  String get settingsRomajiKana;

  /// No description provided for @settingsRomajiKeys.
  ///
  /// In ja, this message translates to:
  /// **'入力するキー'**
  String get settingsRomajiKeys;

  /// No description provided for @settingsRomajiSyllabicN.
  ///
  /// In ja, this message translates to:
  /// **'ん：次が子音（な行・や行を除く）のときは n 1つでも入力できます（かんじ → kanji）。'**
  String get settingsRomajiSyllabicN;

  /// No description provided for @settingsRomajiSmallTsu.
  ///
  /// In ja, this message translates to:
  /// **'っ：次のかなの子音を重ねても入力できます（きって → kitte、まっちゃ → maccha）。'**
  String get settingsRomajiSmallTsu;

  /// No description provided for @practiceWordRomaji.
  ///
  /// In ja, this message translates to:
  /// **'ローマ字'**
  String get practiceWordRomaji;

  /// No description provided for @settingsAppearanceHeading.
  ///
  /// In ja, this message translates to:
  /// **'外観'**
  String get settingsAppearanceHeading;

  /// No description provided for @settingsAppearanceDescription.
  ///
  /// In ja, this message translates to:
  /// **'画面の明るさを選びます。「システム」はOSの設定に合わせます。'**
  String get settingsAppearanceDescription;

  /// No description provided for @settingsAppearanceSystem.
  ///
  /// In ja, this message translates to:
  /// **'システム'**
  String get settingsAppearanceSystem;

  /// No description provided for @settingsAppearanceLight.
  ///
  /// In ja, this message translates to:
  /// **'ライト'**
  String get settingsAppearanceLight;

  /// No description provided for @settingsAppearanceDark.
  ///
  /// In ja, this message translates to:
  /// **'ダーク'**
  String get settingsAppearanceDark;

  /// No description provided for @settingsAppearanceCurrent.
  ///
  /// In ja, this message translates to:
  /// **'使用中'**
  String get settingsAppearanceCurrent;

  /// No description provided for @practiceWritingModelDescription.
  ///
  /// In ja, this message translates to:
  /// **'画面に書いた文字を読み取るには、この言語の手書きのモデルをダウンロードします。読み取りは端末の中で行います。'**
  String get practiceWritingModelDescription;

  /// No description provided for @practiceWritingModelDownload.
  ///
  /// In ja, this message translates to:
  /// **'モデルをダウンロード'**
  String get practiceWritingModelDownload;

  /// No description provided for @practiceWritingModelDownloading.
  ///
  /// In ja, this message translates to:
  /// **'ダウンロードしています…'**
  String get practiceWritingModelDownloading;

  /// No description provided for @practiceWritingModelFailed.
  ///
  /// In ja, this message translates to:
  /// **'手書きのモデルを入れられないため、OS の手書き入力を使います。'**
  String get practiceWritingModelFailed;

  /// No description provided for @practiceWritingModelRetry.
  ///
  /// In ja, this message translates to:
  /// **'もう一度ダウンロード'**
  String get practiceWritingModelRetry;

  /// No description provided for @errorsWritingModelUnavailable.
  ///
  /// In ja, this message translates to:
  /// **'手書きのモデルをダウンロードできませんでした。ネットワークの接続と空き容量を確認してください。'**
  String get errorsWritingModelUnavailable;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ja'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ja':
      return AppLocalizationsJa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
