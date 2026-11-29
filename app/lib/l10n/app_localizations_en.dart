// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get commonClearSearch => 'Clear search';

  @override
  String get commonClose => 'Close';

  @override
  String get commonDeleteConfirm => 'Delete';

  @override
  String get commonFormAdd => 'Add';

  @override
  String get commonFormCancel => 'Cancel';

  @override
  String get commonFormSave => 'Save changes';

  @override
  String get commonLoading => 'Loading…';

  @override
  String get commonOn => 'On';

  @override
  String get commonOff => 'Off';

  @override
  String get commonRetry => 'Try again';

  @override
  String get dashboardTitle => 'Practice overview';

  @override
  String get dashboardSourceLocal =>
      'Totals are based on the records saved in this app.';

  @override
  String get dashboardPractice => 'Practice';

  @override
  String get dashboardCreate => 'Create a list';

  @override
  String get dashboardWeekTitle => 'This week';

  @override
  String dashboardWeekDescription(String p0, String p1) {
    return 'Records from $p0 to $p1. Changes are compared with last week up to the same day and time.';
  }

  @override
  String get dashboardWeekCount => 'Runs this week';

  @override
  String dashboardWeekCountUnit(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'runs',
      one: 'run',
    );
    return '$_temp0';
  }

  @override
  String get dashboardWeekStreak => 'Streak';

  @override
  String dashboardWeekStreakUnit(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'days',
      one: 'day',
    );
    return '$_temp0';
  }

  @override
  String dashboardWeekAccuracy(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'Average accuracy (last $p0)',
      one: 'Accuracy (latest run)',
    );
    return '$_temp0';
  }

  @override
  String get dashboardWeekTime => 'Practice time this week';

  @override
  String get dashboardWeekPractisedToday => 'Practiced today';

  @override
  String dashboardWeekStreakNext(int p0) {
    return 'Practice today for day $p0';
  }

  @override
  String get dashboardWeekNoComparison => 'Nothing to compare with yet';

  @override
  String get dashboardWeekNoAccuracy => 'No records with accuracy';

  @override
  String dashboardWeekTimes(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 runs',
      one: '$p0 run',
    );
    return '$_temp0';
  }

  @override
  String get dashboardWeekSameAsLastWeek => 'Same as last week';

  @override
  String dashboardWeekMoreThanLastWeek(String p0) {
    return '$p0 more than last week';
  }

  @override
  String dashboardWeekLessThanLastWeek(String p0) {
    return '$p0 less than last week';
  }

  @override
  String dashboardChangeSame(String p0, String p1) {
    return '${p0}same as $p1';
  }

  @override
  String dashboardChangeDifferent(String p0, String p1, String p2) {
    return '$p0$p2 vs. $p1';
  }

  @override
  String get dashboardChangeLatest => 'Latest run: ';

  @override
  String dashboardChangeRecentAverage(int p0) {
    return 'Average of last $p0: ';
  }

  @override
  String get dashboardChangePreviousLatest => 'the run before';

  @override
  String dashboardChangePreviousAverage(int p0) {
    return 'the previous $p0';
  }

  @override
  String dashboardChangeSlower(String p0) {
    return '$p0 s slower';
  }

  @override
  String dashboardChangeFaster(String p0) {
    return '$p0 s faster';
  }

  @override
  String dashboardChangePointsUp(String p0) {
    return '+$p0 pts';
  }

  @override
  String dashboardChangePointsDown(String p0) {
    return '−$p0 pts';
  }

  @override
  String get dashboardNextTitle => 'Lists to practice next';

  @override
  String dashboardNextDescription(int p0, int p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 days',
      one: '1 day',
    );
    return 'Shows up to 3 lists you have not practiced yet, have not practiced for $_temp0 or more, or with recent accuracy below $p1%.';
  }

  @override
  String get dashboardNextAllPractised =>
      'You have practiced every list recently.';

  @override
  String dashboardNextWords(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 words',
      one: '$p0 word',
    );
    return '$_temp0';
  }

  @override
  String dashboardNextLastPracticed(String p0) {
    return 'Last practiced $p0';
  }

  @override
  String get dashboardNextNoRecords => 'No records';

  @override
  String get dashboardNextNew => 'Not practiced yet';

  @override
  String dashboardNextStale(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'Not practiced for $p0 days',
      one: 'Not practiced for $p0 day',
    );
    return '$_temp0';
  }

  @override
  String dashboardNextLowAccuracy(int p0, String p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'Accuracy over last $p0 runs: $p1%',
      one: 'Latest accuracy $p1%',
    );
    return '$_temp0';
  }

  @override
  String get dashboardNextPractice => 'Practice';

  @override
  String get dashboardTrendsTitle => 'Trends by list';

  @override
  String get dashboardTrendsDescription =>
      'Seconds per word (lower is faster) and accuracy for up to the last 20 runs. Time is divided by the number of words, so runs before and after editing a list can be compared.';

  @override
  String dashboardTrendsSummary(int p0, String p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 runs · Last practiced $p1',
      one: '$p0 run · Last practiced $p1',
    );
    return '$_temp0';
  }

  @override
  String get dashboardTrendsNeedTwo =>
      'The trend appears once there are at least two records.';

  @override
  String get dashboardTrendsPractice => 'Practice';

  @override
  String get dashboardTrendsSpeed => 'Seconds per word';

  @override
  String get dashboardTrendsAccuracy => 'Accuracy';

  @override
  String dashboardTrendsSeconds(String p0) {
    return '$p0 s';
  }

  @override
  String get dashboardTrendsLatest => 'Latest';

  @override
  String get dashboardTrendsNoChart =>
      'Shown once at least two records include this value.';

  @override
  String dashboardTrendsBest(String p0, String p1, String p2) {
    return 'Best record: accuracy $p0 · $p1 s ($p2)';
  }

  @override
  String get dashboardTrendsNotRecorded => 'not recorded';

  @override
  String get homeWelcomeTitle => 'Typing practice with your own words.';

  @override
  String get homeWelcomeDescription =>
      'Start practicing with an official pack, or create a list of the words you want to learn.';

  @override
  String get devicesTitle => 'Devices';

  @override
  String get devicesDescription =>
      'Register the keyboards you practise on as devices. Choose one in “Practice” and your records will show which device you used.';

  @override
  String devicesUsage(int p0, String p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'Practised $p0 times · last $p1',
      one: 'Practised $p0 time · last $p1',
    );
    return '$_temp0';
  }

  @override
  String get devicesNeverUsed => 'Not practised yet';

  @override
  String get devicesListHeading => 'Registered devices';

  @override
  String devicesCount(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 devices',
      one: '$p0 device',
    );
    return '$_temp0';
  }

  @override
  String get devicesAdd => 'Add device';

  @override
  String get devicesInUse => 'In use';

  @override
  String get devicesDefaultDetail =>
      'Ready to use without registering. It can’t be renamed or deleted.';

  @override
  String devicesEditLabel(String p0) {
    return 'Edit $p0';
  }

  @override
  String devicesDeleteLabel(String p0) {
    return 'Delete $p0';
  }

  @override
  String devicesAdded(String p0) {
    return 'Added the device “$p0”.';
  }

  @override
  String devicesSaved(String p0) {
    return 'Saved the device “$p0”.';
  }

  @override
  String devicesDeleted(String p0) {
    return 'Deleted the device “$p0”.';
  }

  @override
  String devicesDeleteTitle(String p0) {
    return 'Delete the device “$p0”?';
  }

  @override
  String devicesDeleteRemoval(String p0) {
    return '“$p0” will be removed from the list. ';
  }

  @override
  String devicesDeleteRecords(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other:
          'The $p0 records practised on this device will not be deleted and will keep the device name used at the time.',
      one:
          'The $p0 record practised on this device will not be deleted and will keep the device name used at the time.',
    );
    return '$_temp0';
  }

  @override
  String get devicesDeleteNoRecords =>
      'There are no records practised on this device.';

  @override
  String get devicesEmptyTitle => 'No devices registered yet';

  @override
  String get devicesEmptyDescription =>
      'Choose a registered device in “Practice” and your records will show which device you used, so you can compare records by device.';

  @override
  String get devicesEmptyExample => 'e.g. Magic Keyboard (JIS), HHKB (US)';

  @override
  String get devicesCurrentHeading => 'Device used for practice';

  @override
  String get devicesCurrentChange => 'Change';

  @override
  String devicesCurrentChangeLabel(String p0) {
    return 'Change the device used for practice (current: $p0)';
  }

  @override
  String get devicesCurrentPractice => 'Practice';

  @override
  String get devicesCurrentNoteSelected =>
      'When you practise in “Practice”, this device is saved with your records. Each storage location remembers its own choice.';

  @override
  String get devicesCurrentNoteUnselected =>
      'While nothing is selected, no device is saved with your records. Each storage location remembers its own choice.';

  @override
  String get devicesChoiceNotSelected => 'Not selected';

  @override
  String get devicesNone => 'None (don’t record a device)';

  @override
  String get devicesDialogAddTitle => 'Add device';

  @override
  String get devicesDialogEditTitle => 'Edit device';

  @override
  String get devicesDialogAddDescription =>
      'Register a device you practise on.';

  @override
  String get devicesDialogEditDescription =>
      'Change the displayed name and the layout / notes.';

  @override
  String get devicesDialogName => 'Device name';

  @override
  String get devicesDialogNamePlaceholder => 'e.g. Magic Keyboard';

  @override
  String get devicesDialogNameHelp =>
      'Shown in the device menu on the practice screen and in your records.';

  @override
  String get devicesDialogLayout => 'Layout / notes';

  @override
  String get devicesDialogOptional => ' (optional)';

  @override
  String get devicesDialogLayoutPlaceholder => 'e.g. JIS, US';

  @override
  String get devicesDialogLayoutHelp =>
      'Noting the layout or settings helps when you compare records.';

  @override
  String get devicesDialogUse => 'Use this device for practice';

  @override
  String get devicesDialogUseHelp =>
      'This device is saved with the records of your practice in “Practice”.';

  @override
  String get formatDefaultDevice => 'Default';

  @override
  String get formatNoDevice => 'Not recorded';

  @override
  String get formatNoDeviceRecorded => 'No device recorded';

  @override
  String formatDeviceWithLayout(String p0, String p1) {
    return '$p0 ($p1)';
  }

  @override
  String formatDateWithWeekday(String p0, String p1) {
    return '$p1, $p0';
  }

  @override
  String get formatHoursUnit => 'h';

  @override
  String get formatMinutesUnit => 'min';

  @override
  String get formatSecondsUnit => 's';

  @override
  String get formatUnitSpace => ' ';

  @override
  String get formatTimeSeparator => ' ';

  @override
  String get formatToday => 'Today';

  @override
  String get formatYesterday => 'Yesterday';

  @override
  String get listsCopySuffix => ' (copy)';

  @override
  String listsCopySuffixNumbered(int p0) {
    return ' (copy $p0)';
  }

  @override
  String get navOpenMenu => 'Open menu';

  @override
  String get navCloseMenu => 'Close menu';

  @override
  String get navHelp => 'Help';

  @override
  String get navGroupsPractice => 'Practice';

  @override
  String get navGroupsWordLists => 'Word lists';

  @override
  String get navGroupsSettings => 'Settings';

  @override
  String get navLinksHome => 'Home';

  @override
  String get navLinksPlay => 'Practice';

  @override
  String get navLinksRecords => 'Practice history';

  @override
  String get navLinksRankings => 'Best records';

  @override
  String get navLinksEdit => 'Word packs';

  @override
  String get navLinksCreate => 'Create a pack';

  @override
  String get navLinksGeneral => 'General';

  @override
  String get navLinksDevices => 'Devices';

  @override
  String get navLinksGuide => 'How to use';

  @override
  String get navLinksAbout => 'About Typle';

  @override
  String get navThemeLabel => 'Dark mode';

  @override
  String get navThemeToLight => 'Switch to light mode';

  @override
  String get navThemeToDark => 'Switch to dark mode';

  @override
  String get storageLocal => 'Saved in this app';

  @override
  String get practiceEmpty =>
      'No packs yet. Follow an official pack or create a new one.';

  @override
  String get practiceStatsLabel => 'Current run';

  @override
  String get practiceStatsElapsed => 'Elapsed';

  @override
  String get practiceStatsSpeed => 'Speed';

  @override
  String get practiceStatsSpeedUnit => 'keys/min';

  @override
  String get practiceStatsAccuracy => 'Accuracy';

  @override
  String get practiceStatsMistakes => 'Mistakes';

  @override
  String get practiceProgressLabel => 'Word progress';

  @override
  String practiceProgressValue(int p0, int p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p1,
      locale: localeName,
      other: '$p0 / $p1 words',
      one: '$p0 / $p1 word',
    );
    return '$_temp0';
  }

  @override
  String practiceFeedbackMismatch(int p0) {
    return 'Character $p0 doesn’t match. Type the correct character.';
  }

  @override
  String get practiceFeedbackComposing =>
      'Text you are still composing is checked once you confirm it';

  @override
  String get practiceFeedbackRestart => 'Start over';

  @override
  String practiceHeaderSwitchList(String p0) {
    return 'Switch word list (current: $p0)';
  }

  @override
  String practiceHeaderWordCount(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 words',
      one: '$p0 word',
    );
    return '$_temp0';
  }

  @override
  String get practiceHeaderRestart => 'Start over';

  @override
  String get practiceHeaderRestartShort => 'Start over';

  @override
  String get practiceHeaderLiveStats => 'Show live stats';

  @override
  String get practiceWordTypeThis => 'Type';

  @override
  String get practiceWordResume => 'Tap or press any key to resume';

  @override
  String get practiceWordPlaceholder => 'Type here';

  @override
  String get practiceUpcomingNext => 'Next';

  @override
  String get practiceUpcomingLast => 'This is the last word';

  @override
  String practiceUpcomingMore(int p0) {
    return '$p0 more';
  }

  @override
  String get practiceUpcomingShowAll => 'Show all words';

  @override
  String get practiceUpcomingDone => ' (done)';

  @override
  String get practiceUpcomingCurrent => ' (typing)';

  @override
  String get practiceAsideLists => 'Word lists';

  @override
  String get practiceAsideCreate => 'New pack';

  @override
  String get practiceAsideAllLists => 'Choose from all lists';

  @override
  String get practiceAsideBest => 'Best records';

  @override
  String get practiceAsideBestOrder => 'Highest accuracy first, then fastest';

  @override
  String practiceAsideBestOrderAtCount(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other:
          'Highest accuracy first, then fastest · runs at the current $p0 words',
      one:
          'Highest accuracy first, then fastest · runs at the current $p0 word',
    );
    return '$_temp0';
  }

  @override
  String get practiceAsideAllBest => 'All best records';

  @override
  String get practicePickerTitle => 'Choose a word list';

  @override
  String get practicePickerDescription =>
      'If you choose another list in the middle of a run, you’ll be asked to confirm before it stops.';

  @override
  String get practicePickerFilter => 'Filter by list name';

  @override
  String get practicePickerNoMatch => 'No lists match.';

  @override
  String get practiceSwitchTitle => 'Stop practicing?';

  @override
  String practiceSwitchDescription(String p0, int p1, int p2, String p3) {
    String _temp0 = intl.Intl.pluralLogic(
      p2,
      locale: localeName,
      other: '$p2 words',
      one: '1 word',
    );
    return 'Your progress on “$p0” ($p1 / $_temp0) won’t be recorded. You’ll switch to “$p3”.';
  }

  @override
  String get practiceSwitchContinue => 'Keep practicing';

  @override
  String get practiceSwitchConfirm => 'Stop and switch';

  @override
  String get practiceDeviceHeading =>
      'Practice device (can be changed only before a run starts)';

  @override
  String practiceDeviceLabel(String p0) {
    return 'Device: $p0';
  }

  @override
  String get practiceDeviceManage => 'Manage devices';

  @override
  String get practiceResultTitle => 'Well done!';

  @override
  String get practiceResultNewBest => 'New personal best';

  @override
  String practiceResultCompleted(String p0) {
    return 'Practice complete: $p0';
  }

  @override
  String get practiceResultTime => 'Time';

  @override
  String get practiceResultSeconds => 's';

  @override
  String get practiceResultAccuracy => 'Accuracy';

  @override
  String practiceResultMistakes(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 mistakes',
      one: '$p0 mistake',
    );
    return '$_temp0';
  }

  @override
  String get practiceResultSpeed => 'Speed';

  @override
  String get practiceResultSpeedUnit => 'keys/min';

  @override
  String practiceResultCorrect(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 characters',
      one: '$p0 character',
    );
    return '$_temp0';
  }

  @override
  String practiceResultFirstAtCount(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'First record at the current $p0 words',
      one: 'First record at the current $p0 word',
    );
    return '$_temp0';
  }

  @override
  String get practiceResultFirstForList => 'First record for this list';

  @override
  String practiceResultFaster(String p0) {
    return '$p0 s faster than your best';
  }

  @override
  String get practiceResultBestByAccuracy => 'New best by accuracy';

  @override
  String practiceResultBehind(String p0, String p1) {
    return 'Best: $p0 s · $p1%';
  }

  @override
  String practiceResultBehindNoAccuracy(String p0) {
    return 'Best: $p0 s · accuracy not recorded';
  }

  @override
  String get practiceResultSaveFailed =>
      'Could not save the record. The result stays on this screen. Check your connection and try again.';

  @override
  String get practiceResultRetry => 'Retry saving the record';

  @override
  String practiceResultSaved(int p0) {
    return 'Saved. This run ranks #$p0 on this list.';
  }

  @override
  String get practiceResultSaving => 'Saving the record…';

  @override
  String get practiceResultAgain => 'Again';

  @override
  String get practiceResultChooseList => 'Choose another list';

  @override
  String get practiceResultViewRecords => 'View records';

  @override
  String get practiceBestEmpty =>
      'No records yet. Type a list to the end and the top 5 will appear here.';

  @override
  String practiceBestSeconds(String p0) {
    return '$p0 s';
  }

  @override
  String get practiceBestNoAccuracy => 'not recorded';

  @override
  String practiceOptionsWithBest(int p0, String p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 words · best $p1 s',
      one: '$p0 word · best $p1 s',
    );
    return '$_temp0';
  }

  @override
  String practiceOptionsNoRecord(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 words · no records',
      one: '$p0 word · no records',
    );
    return '$_temp0';
  }

  @override
  String get rankingsTitle => 'Best records';

  @override
  String get rankingsIntro =>
      'Your personal best for each word list. Choose a list to see its top records and how your time has changed.';

  @override
  String get rankingsFilterDevice => 'Device';

  @override
  String get rankingsFilterAllDevices => 'All devices';

  @override
  String get rankingsOrderAccuracy => 'Accuracy first';

  @override
  String get rankingsOrderSpeed => 'Speed first';

  @override
  String get rankingsOrderNotesAccuracy =>
      'Highest accuracy first; ties go to the faster run';

  @override
  String get rankingsOrderNotesSpeed =>
      'Fastest first; ties go to the higher accuracy';

  @override
  String rankingsFallback(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other:
          'There are no records at the current $p0 words, so all records are compared.',
      one:
          'There are no records at the current $p0 word, so all records are compared.',
    );
    return '$_temp0';
  }

  @override
  String get rankingsListSearch => 'Search lists';

  @override
  String rankingsListNoDeviceRecords(int p0) {
    return 'Lists without records on this device ($p0)';
  }

  @override
  String rankingsListNoRecords(int p0) {
    return 'Lists without records yet ($p0)';
  }

  @override
  String rankingsListWords(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 words',
      one: '$p0 word',
    );
    return '$_temp0';
  }

  @override
  String rankingsListNoMatch(String p0) {
    return 'No lists match “$p0”.';
  }

  @override
  String get rankingsListImproved => 'New';

  @override
  String rankingsListRuns(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 runs',
      one: '$p0 run',
    );
    return '$_temp0';
  }

  @override
  String rankingsListSortLabel(String p0) {
    return 'Sort: $p0';
  }

  @override
  String get rankingsListSortsRecent => 'Recently practiced';

  @override
  String get rankingsListSortsName => 'Name';

  @override
  String get rankingsListSortsCount => 'Most records';

  @override
  String get rankingsDetailBack => 'All lists';

  @override
  String rankingsDetailWords(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 words',
      one: '$p0 word',
    );
    return '$_temp0';
  }

  @override
  String rankingsDetailRecords(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 records',
      one: '$p0 record',
    );
    return '$_temp0';
  }

  @override
  String rankingsDetailLastPracticed(String p0) {
    return 'Last practiced $p0';
  }

  @override
  String get rankingsDetailViewRecords => 'View records';

  @override
  String get rankingsDetailPractice => 'Practice this list';

  @override
  String get rankingsDetailNotPractisedTitle => 'Not practiced yet';

  @override
  String get rankingsDetailNotPractisedDescription =>
      'Type this list to the end, and its personal best and top records will appear here.';

  @override
  String get rankingsDetailStatsBest => 'Personal best';

  @override
  String rankingsDetailStatsBestNote(String p0, String p1) {
    return '$p0 · $p1';
  }

  @override
  String rankingsDetailStatsRecentAverage(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'Average of last $p0',
      one: 'Latest run',
    );
    return '$_temp0';
  }

  @override
  String get rankingsDetailStatsSameAsBest => 'Same as your best';

  @override
  String rankingsDetailStatsBehindBest(String p0) {
    return '$p0 s behind your best';
  }

  @override
  String get rankingsDetailStatsAccuracy => 'Average accuracy';

  @override
  String rankingsDetailStatsRecent(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'Last $p0 runs',
      one: 'Latest run',
    );
    return '$_temp0';
  }

  @override
  String get rankingsDetailStatsRuns => 'Runs';

  @override
  String rankingsDetailStatsRunsUnit(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'runs',
      one: 'run',
    );
    return '$_temp0';
  }

  @override
  String rankingsDetailStatsAtCount(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'At the current $p0 words',
      one: 'At the current $p0 word',
    );
    return '$_temp0';
  }

  @override
  String get rankingsDetailTrendTitle => 'Time trend';

  @override
  String rankingsDetailTrendRecent(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'last $p0 runs',
      one: 'latest run',
    );
    return '$_temp0';
  }

  @override
  String get rankingsDetailTrendNeedTwo =>
      'Practice at least twice to see the trend.';

  @override
  String get rankingsDetailTopTitle => 'Top records';

  @override
  String get rankingsDetailTopAccuracy => 'Accuracy first';

  @override
  String get rankingsDetailTopSpeed => 'Speed first';

  @override
  String rankingsDetailTopShown(int p0, int p1) {
    return '$p0 / $p1';
  }

  @override
  String rankingsDetailTopShowTop(int p0) {
    return 'Show only the top $p0';
  }

  @override
  String rankingsDetailTopShowAll(int p0) {
    return 'Show all ($p0)';
  }

  @override
  String get rankingsDetailColumnsRank => 'Rank';

  @override
  String get rankingsDetailColumnsDevice => 'Device';

  @override
  String get rankingsDetailColumnsDate => 'Date';

  @override
  String get recordsTitle => 'Practice history';

  @override
  String get recordsIntro =>
      'Your practice runs, newest first. See each list’s top records in Best records and your progress on Home.';

  @override
  String get recordsFilterList => 'List';

  @override
  String get recordsFilterAllLists => 'All lists';

  @override
  String get recordsFilterDevice => 'Device';

  @override
  String get recordsFilterAllDevices => 'All devices';

  @override
  String get recordsFilterClear => 'Clear filters';

  @override
  String recordsFilterCount(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 records',
      one: '$p0 record',
    );
    return '$_temp0';
  }

  @override
  String recordsFilterFilteredCount(int p0, int p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p1,
      locale: localeName,
      other: '$p1 records',
      one: '1 record',
    );
    return '$p0 of $_temp0';
  }

  @override
  String get recordsFilterMenuAll => 'All';

  @override
  String recordsFilterMenuOption(String p0, int p1) {
    return '$p0 ($p1)';
  }

  @override
  String get recordsColumnsTime => 'Time';

  @override
  String get recordsColumnsListDevice => 'List · device';

  @override
  String get recordsColumnsDuration => 'Duration';

  @override
  String get recordsColumnsAccuracy => 'Accuracy';

  @override
  String get recordsColumnsPerWord => 'Per word';

  @override
  String get recordsColumnsMistakes => 'Mistakes';

  @override
  String recordsDayHeading(String p0, String p1) {
    return '$p0 · $p1';
  }

  @override
  String recordsDaySummary(int p0, String p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 runs · $p1',
      one: '$p0 run · $p1',
    );
    return '$_temp0';
  }

  @override
  String get recordsNote =>
      'Word counts and device names are as they were at the time of practice.';

  @override
  String get recordsRecallBadge => 'Recall';

  @override
  String get recordsRowBest => 'Best';

  @override
  String recordsRowWords(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 words',
      one: '$p0 word',
    );
    return '$_temp0';
  }

  @override
  String get recordsRowPerWordUnit => 's/word';

  @override
  String recordsRowDeleteLabel(String p0, String p1) {
    return 'Delete the record for $p0 ($p1)';
  }

  @override
  String get recordsDeleteTitle => 'Delete this practice record?';

  @override
  String recordsDeleteDescription(String p0) {
    return 'One record of “$p0” will be deleted.';
  }

  @override
  String recordsDeleteDone(String p0, String p1) {
    return 'Deleted the practice record of “$p0” ($p1).';
  }

  @override
  String get recordsEmptyTitle => 'No practice records yet';

  @override
  String get recordsEmptyDescription =>
      'Type a list to the end in “Practice”, and the time, accuracy, mistakes and device you used will be kept here.';

  @override
  String get recordsEmptyPractice => 'Practice';

  @override
  String get recordsFilteredEmptyTitle => 'No records match the filters';

  @override
  String get recordsFilteredEmptyDescription =>
      'Change the list or device filter.';

  @override
  String get settingsTitle => 'General';

  @override
  String get settingsDescription =>
      'Settings for how Typle is displayed and where it saves.';

  @override
  String get settingsLanguageHeading => 'Display language';

  @override
  String get settingsLanguageDescription =>
      'Choose the language used on screen. Your word lists and practice records stay as they are.';

  @override
  String get settingsLanguageNote =>
      'The language you choose is saved in this app.';

  @override
  String get settingsLanguageCurrent => 'In use';

  @override
  String get settingsLanguageNamesJa => '日本語';

  @override
  String get settingsLanguageNamesEn => 'English';

  @override
  String get settingsLanguagesJa => 'Japanese';

  @override
  String get settingsLanguagesEn => 'English';

  @override
  String get wordListsPageTitle => 'Word packs';

  @override
  String get wordListsPageDescription =>
      'Create and edit the word packs you practice with. Export a list as CSV to import it on another device or account.';

  @override
  String get wordListsPageNotFound =>
      'The word list you tried to open could not be found. It may have been deleted.';

  @override
  String get wordListsPageEditTitle => 'Edit word list';

  @override
  String get wordListsPageCreateTitle => 'Create a word list';

  @override
  String wordListsPageEditDescription(int p0, String p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 words · $p1',
      one: '$p0 word · $p1',
    );
    return '$_temp0';
  }

  @override
  String wordListsPageCreated(String p0) {
    return '“$p0” created.';
  }

  @override
  String wordListsPageDeleted(String p0) {
    return '“$p0” deleted.';
  }

  @override
  String get wordListsManagerHeading => 'Saved packs';

  @override
  String get wordListsManagerCreate => 'Create a new pack';

  @override
  String get wordListsManagerSearch =>
      'Search by pack name, list name, category, tag or word';

  @override
  String wordListsManagerCountFiltered(int p0, int p1) {
    return '$p0 of $p1';
  }

  @override
  String wordListsManagerCount(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 lists',
      one: '$p0 list',
    );
    return '$_temp0';
  }

  @override
  String wordListsManagerNoMatch(String p0) {
    return 'No packs match “$p0”. Searches pack names, list names, categories, tags and words.';
  }

  @override
  String get wordListsManagerCsvNote =>
      'CSV export saves the words, what to type, and notes (practice history is not included). Use it with “Import CSV/TSV” on the create and edit screens.';

  @override
  String wordListsDeleteTitle(String p0) {
    return 'Delete “$p0”?';
  }

  @override
  String get wordListsDeleteWithRecords =>
      'This deletes the word list and all of its practice history.';

  @override
  String get wordListsDeleteListOnly => 'This deletes the word list.';

  @override
  String get wordListsOrderLabel => 'Sort';

  @override
  String get wordListsOrderAdded => 'Recently added';

  @override
  String get wordListsOrderPracticed => 'Recently practiced';

  @override
  String get wordListsOrderName => 'Name';

  @override
  String get wordListsOrderWords => 'Most words';

  @override
  String get wordListsEmptyTitle => 'No word lists yet';

  @override
  String get wordListsEmptyDescription =>
      'Add the words you want to practice and the text to type as the answer. You can also import them from a CSV file.';

  @override
  String get wordListsRowSeparator => ', ';

  @override
  String wordListsRowMore(String p0, int p1) {
    return '$p0 and $p1 more';
  }

  @override
  String wordListsRowWordCount(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 words',
      one: '$p0 word',
    );
    return '$_temp0';
  }

  @override
  String get wordListsRowNotPracticed => 'Not practiced yet';

  @override
  String wordListsRowPracticed(int p0, String p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'Practiced $p0 times · Last: $p1',
      one: 'Practiced $p0 time · Last: $p1',
    );
    return '$_temp0';
  }

  @override
  String wordListsRowPracticeList(String p0) {
    return 'Practice $p0';
  }

  @override
  String get wordListsRowEdit => 'Edit';

  @override
  String wordListsRowEditList(String p0) {
    return 'Edit $p0';
  }

  @override
  String wordListsRowMoreFor(String p0) {
    return 'More actions for $p0';
  }

  @override
  String get wordListsRowRankings => 'View best records';

  @override
  String get wordListsRowRecords => 'View practice history';

  @override
  String get wordListsRowExport => 'Export CSV';

  @override
  String get wordListsRowCopy => 'Duplicate';

  @override
  String get wordListsRowDelete => 'Delete';

  @override
  String wordListsWordRowDrag(int p0) {
    return 'Drag word $p0 to reorder';
  }

  @override
  String get wordListsEditorBack => 'Word packs';

  @override
  String get wordListsEditorDescription =>
      'Add the words shown while typing and the text to type as the answer.';

  @override
  String get wordListsEditorDisplayRequired =>
      'Enter the word to show, or delete this row (empty rows can’t be saved).';

  @override
  String get wordListsEditorInputBlank =>
      'The text to type is only spaces. Leave it empty to use the word shown.';

  @override
  String get wordListsEditorName => 'Word list name';

  @override
  String get wordListsEditorNameHelp =>
      'Shown on the practice screen and in the word lists.';

  @override
  String get wordListsEditorWords => 'Words';

  @override
  String get wordListsEditorDisplay => 'Word to show';

  @override
  String get wordListsEditorInput => 'Text to type';

  @override
  String get wordListsEditorInputHint => 'same as shown if empty';

  @override
  String get wordListsEditorAnnotationOptional => 'Note (optional)';

  @override
  String wordListsEditorDisplayLabel(int p0) {
    return 'Word to show $p0';
  }

  @override
  String get wordListsEditorDisplayPlaceholder => 'Enter a word';

  @override
  String wordListsEditorInputLabel(int p0) {
    return 'Text to type $p0';
  }

  @override
  String wordListsEditorAnnotationLabel(int p0) {
    return 'Note $p0';
  }

  @override
  String get wordListsEditorAnnotationPlaceholder => 'Reading, meaning…';

  @override
  String wordListsEditorWordActions(int p0) {
    return 'Actions for word $p0';
  }

  @override
  String get wordListsEditorMoveUp => 'Move up';

  @override
  String get wordListsEditorMoveDown => 'Move down';

  @override
  String get wordListsEditorMoveFirst => 'Move to top';

  @override
  String get wordListsEditorMoveLast => 'Move to bottom';

  @override
  String get wordListsEditorDeleteWord => 'Delete this word';

  @override
  String wordListsEditorDeleteWordN(int p0) {
    return 'Delete word $p0';
  }

  @override
  String get wordListsEditorAddWord => 'Add word';

  @override
  String get wordListsEditorShortcutNext =>
      'Next field (adds a row after the last word)';

  @override
  String get wordListsEditorShortcutSave => 'Save';

  @override
  String get wordListsEditorShortcutDrag => 'Drag to reorder';

  @override
  String wordListsEditorRecount(int p0, int p1, int p2) {
    String _temp0 = intl.Intl.pluralLogic(
      p2,
      locale: localeName,
      other: '$p2 records',
      one: '1 record',
    );
    String _temp1 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 words',
      one: '1 word',
    );
    return 'The word count changes from $p0 to $p1. The $_temp0 practised at $_temp1 are kept but no longer count toward the best records.';
  }

  @override
  String wordListsEditorErrorCount(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'There are $p0 errors',
      one: 'There is $p0 error',
    );
    return '$_temp0';
  }

  @override
  String get wordListsEditorUnsaved => 'Unsaved changes';

  @override
  String get wordListsEditorNoChanges => 'No changes';

  @override
  String wordListsEditorWordTotal(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '· $p0 words',
      one: '· $p0 word',
    );
    return '$_temp0';
  }

  @override
  String get wordListsEditorSave => 'Save';

  @override
  String get wordListsEditorDiscardTitle => 'You have unsaved changes';

  @override
  String get wordListsEditorDiscardDescription =>
      'If you leave now, what you entered will be lost.';

  @override
  String get wordListsEditorKeepEditing => 'Keep editing';

  @override
  String get wordListsEditorDiscard => 'Discard and leave';

  @override
  String get wordListsImportOpen => 'Import CSV/TSV';

  @override
  String get wordListsImportExisting => 'Words already entered';

  @override
  String wordListsImportAppendHint(int p0, int p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p1,
      locale: localeName,
      other: '$p1 words',
      one: '1 word',
    );
    return 'You can add $_temp0 after the $p0 already entered.';
  }

  @override
  String wordListsImportAdd(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'Add $p0 words',
      one: 'Add $p0 word',
    );
    return '$_temp0';
  }

  @override
  String wordListsImportReplaceWith(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'Replace with $p0 words',
      one: 'Replace with $p0 word',
    );
    return '$_temp0';
  }

  @override
  String get errorsWorkspaceRequestFailed =>
      'Could not load or save your data.';

  @override
  String get errorsInvalidWorkspace =>
      'Please check the format and size of the saved data.';

  @override
  String get errorsGuestQuotaExceeded =>
      'This exceeds the amount of data that can be saved. Please tidy up your word lists or records.';

  @override
  String get errorsLoadFailed => 'Failed to load.';

  @override
  String get errorsListNameRequired => 'Enter a name for the word list.';

  @override
  String get errorsListNameDuplicate =>
      'A word list with the same name already exists. Choose a different name.';

  @override
  String get errorsWordsRequired => 'Add at least one word.';

  @override
  String get errorsWordFieldsRequired =>
      'Fill in both the word to display and the text to type for every word.';

  @override
  String get errorsSavedDataUnreadable =>
      'The format of the saved data cannot be read.';

  @override
  String get errorsSavedDataCorrupted =>
      'The saved data is corrupted. The original data has not been changed.';

  @override
  String get errorsListDeleted =>
      'This word list has been deleted. Please reopen this page.';

  @override
  String get errorsPackFollowed =>
      'Official packs cannot be edited. Copy the pack to edit it as your own.';

  @override
  String errorsFollowLimit(String max) {
    return 'You can follow up to $max official packs.';
  }

  @override
  String get errorsPackNameRequired => 'Enter a pack name.';

  @override
  String get errorsPackNameDuplicate =>
      'A pack with the same name already exists.';

  @override
  String get errorsPackListsRequired =>
      'Choose at least one word list for the pack.';

  @override
  String get errorsPackDeleted => 'This pack has been deleted.';

  @override
  String get errorsLevelsConflict =>
      'This pack already has a list with the same difficulty (or, for a list without one, the same name).';

  @override
  String get errorsTooManyLevels => 'A list can have only one difficulty.';

  @override
  String get errorsPackFileUnreadable =>
      'This file could not be read as a word pack.';

  @override
  String get errorsInvalidPackFile =>
      'This file has an item that is over the limit for saving.';

  @override
  String errorsListLimit(String max) {
    return 'You can save up to $max word lists.';
  }

  @override
  String get errorsImportFileType => 'Choose a CSV or TSV file.';

  @override
  String get errorsImportFileEncoding => 'Choose a file saved in UTF-8.';

  @override
  String get errorsImportTooLarge => 'The file must be 1 MiB or less.';

  @override
  String errorsImportQuote(String line) {
    return 'Line $line: the quotation marks are not formatted correctly.';
  }

  @override
  String get errorsImportHeaderRequired =>
      'The header needs input and display. annotation is optional.';

  @override
  String get errorsImportHeaderDuplicate =>
      'The header contains duplicate column names.';

  @override
  String get errorsImportHeaderUnknown =>
      'Use input, display and annotation as column names.';

  @override
  String get errorsImportNoRows => 'Add at least one row of words.';

  @override
  String get errorsImportTooManyRows => 'A list can contain up to 1,000 words.';

  @override
  String errorsImportColumnCount(String line) {
    return 'Line $line: the number of columns does not match the header.';
  }

  @override
  String errorsImportFieldRequired(String line) {
    return 'Line $line: input and display are required.';
  }

  @override
  String errorsImportFieldTooLong(String line) {
    return 'Line $line exceeds the length limit (input and display: 1,000 characters, annotation: 2,000 characters).';
  }

  @override
  String get errorsDeviceDataInvalid =>
      'Please check the format of the device data.';

  @override
  String get errorsDeviceNameRequired => 'Enter a device name.';

  @override
  String errorsDeviceNameTooLong(String max) {
    return 'Device names can be up to $max characters.';
  }

  @override
  String errorsDeviceLayoutTooLong(String max) {
    return 'Layout / notes can be up to $max characters.';
  }

  @override
  String get errorsDeviceDeleted =>
      'This device was deleted on another screen.';

  @override
  String errorsDeviceNameDuplicate(String name) {
    return '“$name” is already registered. Choose a different name.';
  }

  @override
  String errorsDeviceLimit(String max) {
    return 'You can register up to $max devices. Delete devices you no longer use before adding more.';
  }

  @override
  String get errorsPracticeIncomplete => 'The practice is not finished yet.';

  @override
  String get errorsRecordListDeleted =>
      'The word list has been deleted, so the record cannot be saved.';

  @override
  String get errorsLocalReadFailed =>
      'Cannot read the data saved in this app. The original data has not been changed.';

  @override
  String get errorsLocalWriteFailed =>
      'Cannot save in this app. Check the free space and try again.';

  @override
  String get practiceModeLabel => 'Practice mode';

  @override
  String get practiceModeTyping => 'Typing';

  @override
  String get practiceModeWriting => 'Handwriting';

  @override
  String get practiceWritingMethodLabel => 'How to write';

  @override
  String get practiceWritingCanvas => 'Write on screen';

  @override
  String get practiceWritingSystem => 'System handwriting';

  @override
  String get practiceWritingUnsupported =>
      'This device cannot read handwriting in this language, so the system\'s handwriting input is used.';

  @override
  String practiceWritingCopyThis(String p0) {
    return 'Word to copy: $p0';
  }

  @override
  String get practiceWritingCanvasLabel => 'Handwriting area';

  @override
  String get practiceWritingInput => 'Write here by hand';

  @override
  String get practiceWritingUndo => 'Undo stroke';

  @override
  String get practiceWritingClear => 'Clear';

  @override
  String get practiceWritingCheck => 'Check';

  @override
  String get practiceWritingSkip => 'Skip';

  @override
  String practiceWritingRead(String p0) {
    return 'Read as “$p0”';
  }

  @override
  String get practiceWritingUnreadable => 'Could not read it';

  @override
  String get practiceWritingCanvasHint =>
      'Copy the word. It is read when you stop writing, and a match moves on to the next word.';

  @override
  String get practiceWritingSystemHint =>
      'Write with Scribble or another handwriting input. A match moves on to the next word.';

  @override
  String get practiceModeSwitchConfirm => 'Stop and switch';

  @override
  String practiceModeSwitchDescription(String p0, int p1, int p2) {
    String _temp0 = intl.Intl.pluralLogic(
      p2,
      locale: localeName,
      other: '$p2 words',
      one: '1 word',
    );
    return 'Progress on “$p0” ($p1 / $_temp0) will not be recorded. The practice mode will change.';
  }

  @override
  String practiceResultWritingMistakes(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 mistakes',
      one: '1 mistake',
    );
    return '$_temp0';
  }

  @override
  String get rankingsModeLabel => 'Practice mode';

  @override
  String get rankingsModeNormal => 'Normal';

  @override
  String get rankingsModeRecall => 'Recall';

  @override
  String get rankingsModeWriting => 'Handwriting';

  @override
  String get recordsWritingBadge => 'Handwriting';

  @override
  String get wordListsEditorWritingToggle =>
      'Use for handwriting practice (Typle Handwriting)';

  @override
  String get wordListsEditorWritingToggleHelp =>
      'Lets this list be practised by hand. The recognition language is used to read the handwriting.';

  @override
  String get wordListsEditorWritingLanguage => 'Recognition language';

  @override
  String get homeHelpTitle => 'New to Typle';

  @override
  String get homeHelpGuideTitle => 'How to use';

  @override
  String get homeHelpGuideText =>
      'Starting a practice, making word lists, reading your records (on the web)';

  @override
  String get homeHelpAboutTitle => 'About Typle';

  @override
  String get homeHelpAboutText =>
      'What it does, where your data is kept, the version (on the web)';

  @override
  String get homePreviewTitle => 'As you practice, your progress appears here';

  @override
  String get homePreviewBadge => 'Sample';

  @override
  String get homePreviewText =>
      'Below is sample data. Once you practice, your week, the lists to practice next and each list\'s trend are shown from your own records.';

  @override
  String tourStep(int p0, int p1) {
    return 'Step $p0 of $p1';
  }

  @override
  String get tourLater => 'Later';

  @override
  String get tourNext => 'Next';

  @override
  String get tourInterestsHeading => 'What do you want to type?';

  @override
  String get tourInterestsText =>
      'Each choice adds your first practice on the right.';

  @override
  String tourPacksHeading(int p0) {
    return 'Start with these $p0';
  }

  @override
  String get tourPacksHeadingOne => 'Start with this one';

  @override
  String get tourPacksText =>
      'Your practice starts with the lists of the packs you choose. You can add other official packs in General at any time.';

  @override
  String get tourPacksTextAdd =>
      'The lists of the packs you choose are added to your word lists.';

  @override
  String tourPacksKeys(int p0) {
    return '1–$p0 to toggle, ← to go back to interests';
  }

  @override
  String get tourPacksAdd => 'Add';

  @override
  String get tourPacksAdding => 'Adding…';

  @override
  String get tourPacksBack => 'Back';

  @override
  String tourPacksSelect(String p0) {
    return 'Select $p0';
  }

  @override
  String tourPacksStats(int p0, int p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 lists',
      one: '1 list',
    );
    String _temp1 = intl.Intl.pluralLogic(
      p1,
      locale: localeName,
      other: '$p1 words',
      one: '1 word',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String tourPacksFirst(String p0) {
    return 'First list: $p0';
  }

  @override
  String get tourPanelTitle => 'Your first practice';

  @override
  String get tourPanelEmpty =>
      'Choose interests and your practice appears here.';

  @override
  String get tourStartHeading => 'You’re all set';

  @override
  String tourStartText(String p0) {
    return 'Try typing the first word of “$p0”. You can choose your other lists on the Practice screen.';
  }

  @override
  String get tourStartButton => 'Start practice';

  @override
  String get interestsParentLanguage => 'Languages';

  @override
  String get interestsParentProgramming => 'Programming';

  @override
  String get interestsNameZh => 'Chinese';

  @override
  String get interestsNameRu => 'Russian';

  @override
  String get interestsNameKo => 'Korean';

  @override
  String get interestsNameEn => 'English';

  @override
  String get interestsNameEs => 'Spanish';

  @override
  String get interestsNameFr => 'French';

  @override
  String get interestsNameDe => 'German';

  @override
  String get interestsNameCs => 'Czech';

  @override
  String get interestsNameJa => 'Japanese';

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
  String get interestsNameTest => 'Testing';

  @override
  String get interestsNameNode => 'Node.js';

  @override
  String get interestsNameShell => 'Shell';

  @override
  String get interestsNameCloud => 'Cloud';

  @override
  String get practiceWordRomaji => 'Romaji';

  @override
  String get navLinksInput => 'Input';

  @override
  String get inputTitle => 'Input';

  @override
  String get inputDescription => 'Settings for how you type during practice.';

  @override
  String get inputNote => 'This setting is saved in this app.';

  @override
  String get inputSimpleSpecialHeading => 'Simple special-character input';

  @override
  String get inputSimpleSpecialDescription =>
      'Lets you type letters with accents, tildes and other marks — like í, ó, ñ and č in Czech or Spanish — with the plain letter (i, o, n, c). Typing the marked letter itself is still correct. Russian Cyrillic letters also accept Latin input, for example привет → privet, школа → shkola and я → ya. Direct Cyrillic input is still correct.';

  @override
  String get inputSimpleSpecialLabel => 'Use simple special-character input';

  @override
  String get inputSimpleSpecialHint =>
      'When on, you can type á → a, č → c, ш → sh and я → ya.';

  @override
  String get inputIgnoreCaseHeading => 'Ignore upper and lower case';

  @override
  String get inputIgnoreCaseDescription =>
      'Treats upper and lower case, such as A and a, as the same letter. Typing with or without Shift is correct either way.';

  @override
  String get inputIgnoreCaseLabel => 'Ignore upper and lower case';

  @override
  String get inputIgnoreCaseHint =>
      'When on, capitals such as A and É count as correct when you type a and é (and the other way round).';

  @override
  String get inputSimpleTableHeading => 'Simple input reference';

  @override
  String get inputSimpleTableDescription =>
      'The keys you can type instead of each letter when simple special-character input is on.';

  @override
  String get inputSimpleTableLatin => 'Latin letters with marks';

  @override
  String get inputSimpleTableOther => 'Other symbols';

  @override
  String get inputSimpleTableCyrillic => 'Cyrillic (Russian)';

  @override
  String get inputSimpleTableLetter => 'Letter';

  @override
  String get inputSimpleTableKey => 'Type';

  @override
  String get inputSimpleTableCapitals =>
      'Capitals work the same way (Á → A, Ш → Sh or SH).';

  @override
  String get inputRomajiHeading => 'Romaji input for Japanese';

  @override
  String get inputRomajiDescription =>
      'Words written in kana can be typed in romaji with the Japanese input method turned off. Every common spelling is accepted, such as shi or si for し and sha or sya for しゃ. Kana committed through a Japanese input method are accepted too. A romaji spelling is shown under the field while you practise.';

  @override
  String get inputRomajiKana => 'Kana';

  @override
  String get inputRomajiKeys => 'Keys';

  @override
  String get inputRomajiSyllabicN =>
      'Before a consonant other than n and y, a single n is enough (かんじ → kanji).';

  @override
  String get inputRomajiSmallTsu =>
      'You can also double the consonant of the next kana (きって → kitte, まっちゃ → maccha).';

  @override
  String get practiceWordSimpleKeys => 'Simple input';

  @override
  String get practiceWordSimpleKeysAll => 'Full table';

  @override
  String get practiceRecallToggle => 'Type from memory';

  @override
  String get practiceRecallReveal => 'Show answer';

  @override
  String get practiceRecallNoHint => 'No hint available';

  @override
  String get practiceRecallResultHeading => 'Typed from memory';

  @override
  String get practiceResultReviewNote =>
      'Reviews of missed words are not recorded.';

  @override
  String get practiceResultReviewNoteWeak =>
      'This review is not recorded. Words you typed without a mistake are no longer weak words.';

  @override
  String practiceResultReviewing(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'Reviewing $p0 missed words (not recorded)',
      one: 'Reviewing $p0 missed word (not recorded)',
    );
    return '$_temp0';
  }

  @override
  String practiceResultReviewingWeak(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'Reviewing $p0 weak words (not recorded)',
      one: 'Reviewing $p0 weak word (not recorded)',
    );
    return '$_temp0';
  }

  @override
  String get practiceResultMissedTile => 'Missed words';

  @override
  String practiceResultMissedOf(int p0) {
    return '/ $p0';
  }

  @override
  String get practiceResultMissedTitle => 'Missed words';

  @override
  String get practiceResultMissedNone => 'No missed words.';

  @override
  String practiceResultMissedTyped(int p0, String p1) {
    return 'Typed $p1 at character $p0';
  }

  @override
  String practiceResultMissedWrote(String p0) {
    return 'Wrote “$p0”';
  }

  @override
  String get practiceResultMissedRevealed => 'Answer revealed';

  @override
  String get practiceResultMissedSkipped => 'Skipped';

  @override
  String get practiceResultMissedSpace => 'Space';

  @override
  String practiceResultMissedCount(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 times',
      one: '$p0 time',
    );
    return '$_temp0';
  }

  @override
  String practiceResultMissedReview(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'Practice the $p0 missed words',
      one: 'Practice the $p0 missed word',
    );
    return '$_temp0';
  }

  @override
  String get dashboardWeakTitle => 'Weak words';

  @override
  String dashboardWeakDescription(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other:
          'For each list, the words missed in its last $p0 runs (not counting Handwriting), most often missed first. Words you type without a mistake when practising only the weak words leave this list.',
      one: 'For each list, the words missed in its last run (not counting Handwriting), most often missed first. Words you type without a mistake when practising only the weak words leave this list.',
    );
    return '$_temp0';
  }

  @override
  String get dashboardWeakNone =>
      'No weak words yet. Words you miss in practice show up here.';

  @override
  String dashboardWeakWordsOf(String p0) {
    return 'Weak words of $p0';
  }

  @override
  String dashboardWeakRuns(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 runs',
      one: '$p0 run',
    );
    return '$_temp0';
  }

  @override
  String dashboardWeakMore(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 more words',
      one: '$p0 more word',
    );
    return '$_temp0';
  }

  @override
  String dashboardWeakPractice(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'Practice the $p0 weak words',
      one: 'Practice the $p0 weak word',
    );
    return '$_temp0';
  }

  @override
  String dashboardWeakPracticeList(String p0, int p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p1,
      locale: localeName,
      other: 'Practice the $p1 weak words of $p0',
      one: 'Practice the $p1 weak word of $p0',
    );
    return '$_temp0';
  }

  @override
  String get commonDeleteDeleting => 'Deleting…';

  @override
  String commonDeleteDescription(String description) {
    return '$description This cannot be undone.';
  }

  @override
  String get commonFormSaving => 'Saving…';

  @override
  String get interestsDescription =>
      'Follow the official packs that fit your interests. The official pack list also shows them first.';

  @override
  String get interestsTitle => 'Interests';

  @override
  String get wordListsCatalogBack => 'Back to packs';

  @override
  String get wordListsCatalogChangeInterests => 'Change interests';

  @override
  String get wordListsCatalogDescription =>
      'Ready-made packs. Follow one to use the official content as it is; it stays up to date. You cannot edit it, but you can duplicate it to make your own pack.';

  @override
  String get wordListsCatalogFollow => 'Follow';

  @override
  String wordListsCatalogFollowPack(String p0) {
    return 'Follow $p0';
  }

  @override
  String wordListsCatalogFollowed(String p0) {
    return 'Followed “$p0”.';
  }

  @override
  String get wordListsCatalogFollowing => 'Following';

  @override
  String wordListsCatalogFull(int p0) {
    return 'You can follow up to $p0 official packs. Unfollow packs you no longer use.';
  }

  @override
  String get wordListsCatalogMatching => 'Packs matching your interests';

  @override
  String get wordListsCatalogNoMatching => 'No packs match your interests yet';

  @override
  String get wordListsCatalogOpen => 'Open';

  @override
  String get wordListsCatalogOthers => 'Other packs';

  @override
  String get wordListsCatalogTitle => 'Official packs';

  @override
  String wordListsCatalogUnfollowPack(String p0) {
    return 'Unfollow $p0';
  }

  @override
  String get wordListsDeleteExport => 'Export CSV';

  @override
  String get wordListsDeleteExportHint =>
      'You can keep the words by exporting them as CSV (practice history is not included).';

  @override
  String wordListsDeleteLastInPack(String p0) {
    return 'The pack “$p0” will be deleted too.';
  }

  @override
  String get wordListsDeleteNoRecords => 'No practice history';

  @override
  String wordListsDeletePackDescription(int p0, int p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 lists',
      one: '$p0 list',
    );
    String _temp1 = intl.Intl.pluralLogic(
      p1,
      locale: localeName,
      other: '$p1 practice records',
      one: '$p1 practice record',
    );
    return 'This also deletes $_temp0 and $_temp1.';
  }

  @override
  String wordListsDeletePackTitle(String p0) {
    return 'Delete “$p0”?';
  }

  @override
  String wordListsDeleteRecords(int p0, String p1) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 practice records',
      one: '$p0 practice record',
    );
    return '$_temp0 (last: $p1)';
  }

  @override
  String wordListsDeleteWordCount(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 words',
      one: '$p0 word',
    );
    return '$_temp0';
  }

  @override
  String get wordListsEditorAddTag => 'Choose or create tags';

  @override
  String wordListsEditorAddingTo(String p0) {
    return 'The list will be added to the pack “$p0”.';
  }

  @override
  String get wordListsEditorCategory => 'Category (optional)';

  @override
  String get wordListsEditorCategoryHelp =>
      'Choose one of the categories in use, or type to create one. Lists can be narrowed down by it.';

  @override
  String get wordListsEditorCategoryPlaceholder => 'Programming, Languages…';

  @override
  String get wordListsEditorChooseCategory => 'Choose a category';

  @override
  String get wordListsEditorClearCategory => 'Remove the category';

  @override
  String get wordListsEditorLevelPlaceholder => 'e.g. Beginner';

  @override
  String get wordListsEditorLevels => 'Difficulty (optional)';

  @override
  String get wordListsEditorLevelsHelp =>
      'Used to choose among the lists of a pack on the practice screen, such as Beginner.';

  @override
  String get wordListsEditorNewPack => 'New pack (named after the list)';

  @override
  String get wordListsEditorPack => 'Pack';

  @override
  String get wordListsEditorPackHelp =>
      'The pack this list belongs to. Choosing another pack moves the list there.';

  @override
  String wordListsEditorPackWillBeDeleted(String p0) {
    return 'The pack “$p0” will be deleted.';
  }

  @override
  String wordListsEditorRemoveTag(String p0) {
    return 'Remove tag “$p0”';
  }

  @override
  String get wordListsEditorTagList => 'Tags on this pack';

  @override
  String get wordListsEditorTagPlaceholder => 'Kotlin, PostgreSQL…';

  @override
  String get wordListsEditorTags => 'Tags (optional)';

  @override
  String wordListsEditorTagsFull(int p0) {
    return 'Up to $p0 tags';
  }

  @override
  String wordListsEditorTagsHelp(int p0) {
    return 'Choose tags in use, or type to create them (up to $p0). Searches look at tags too.';
  }

  @override
  String get wordListsEmptyCatalogLink => 'Follow an official pack';

  @override
  String get wordListsEmptyPackDescription =>
      'No packs yet. Follow an official pack or create a new one.';

  @override
  String get wordListsEmptyPackTitle => 'No word packs yet';

  @override
  String get wordListsFilterAllCategories => 'All categories';

  @override
  String get wordListsFilterAllTags => 'All tags';

  @override
  String get wordListsFilterCategory => 'Filter by category';

  @override
  String wordListsFilterCategoryCurrent(String p0) {
    return 'Category: $p0';
  }

  @override
  String get wordListsFilterClear => 'Clear filters';

  @override
  String get wordListsFilterClearAll => 'Clear search and filters';

  @override
  String get wordListsFilterClearTags => 'Clear tags';

  @override
  String get wordListsFilterNoCategory => 'No category';

  @override
  String get wordListsFilterNoMatch => 'No packs match these filters.';

  @override
  String wordListsFilterOption(String p0, int p1) {
    return '$p0 ($p1)';
  }

  @override
  String get wordListsFilterSeparator => ', ';

  @override
  String wordListsFilterTagsCurrent(String p0) {
    return 'Tags: $p0';
  }

  @override
  String get wordListsFilterTagsHint => 'Packs with every chosen tag';

  @override
  String get wordListsFollowBadge => 'Official';

  @override
  String get wordListsFollowConfirm => 'Unfollow';

  @override
  String get wordListsFollowConfirming => 'Unfollowing…';

  @override
  String wordListsFollowDescription(String p0) {
    return 'Unfollow “$p0”. The records of this pack will be deleted too.';
  }

  @override
  String wordListsFollowDone(String p0) {
    return 'Unfollowed “$p0”.';
  }

  @override
  String wordListsFollowTitle(String p0) {
    return 'Unfollow “$p0”?';
  }

  @override
  String get wordListsFollowUnfollow => 'Unfollow';

  @override
  String get wordListsImportReadFailed => 'Could not read the file.';

  @override
  String get wordListsLabelsCategory => 'Category';

  @override
  String get wordListsLabelsTag => 'Tag';

  @override
  String get wordListsManagerClearSearch => 'Clear search';

  @override
  String get wordListsManagerCreateList => 'Create a word list';

  @override
  String get wordListsManagerCreatePack => 'New pack';

  @override
  String wordListsManagerFollowedCount(int p0, int p1) {
    return 'Following $p0 / $p1 packs';
  }

  @override
  String wordListsManagerFull(int p0) {
    return 'You can save up to $p0 word lists of your own. Delete lists you no longer use to create new ones. Lists of followed packs are not counted.';
  }

  @override
  String get wordListsManagerImportFile => 'Import from file';

  @override
  String wordListsManagerLimitTitle(int p0, int p1) {
    return 'Up to $p0 lists of your own and $p1 followed official packs. Lists of followed packs do not count toward your own.';
  }

  @override
  String wordListsManagerOwnCount(int p0, int p1) {
    return 'Own $p0 / $p1';
  }

  @override
  String wordListsOrderCurrent(String p0) {
    return 'Sort: $p0';
  }

  @override
  String get wordListsPackAddList => 'Add a list';

  @override
  String get wordListsPackCopy => 'Duplicate';

  @override
  String get wordListsPackDelete => 'Delete';

  @override
  String get wordListsPackEdit => 'Edit pack';

  @override
  String get wordListsPackExport => 'Export';

  @override
  String wordListsPackLists(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 lists',
      one: '$p0 list',
    );
    return '$_temp0';
  }

  @override
  String wordListsPackListsOf(String p0) {
    return 'Lists of $p0';
  }

  @override
  String wordListsPackMoreFor(String p0) {
    return 'Actions for pack $p0';
  }

  @override
  String get wordListsPackPractice => 'Practice';

  @override
  String wordListsPackPracticed(int p0, int p1) {
    return '$p0/$p1 practiced';
  }

  @override
  String wordListsPackWordCount(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 words',
      one: '$p0 word',
    );
    return '$_temp0';
  }

  @override
  String get wordListsPackEditorChoose => 'Word lists';

  @override
  String get wordListsPackEditorChooseFilter => 'Filter word lists by name';

  @override
  String get wordListsPackEditorChooseHelp =>
      'The lists you choose move from their current pack into this one. A pack left with no lists is deleted.';

  @override
  String wordListsPackEditorChosen(int p0) {
    return '$p0 selected';
  }

  @override
  String get wordListsPackEditorCreateDescription =>
      'Enter the pack\'s details and choose the word lists it holds. You can add more lists later.';

  @override
  String get wordListsPackEditorCreateList => 'Create a word list';

  @override
  String get wordListsPackEditorCreateTitle => 'Create a pack';

  @override
  String wordListsPackEditorCreated(String p0) {
    return 'Pack “$p0” created.';
  }

  @override
  String get wordListsPackEditorDescriptionLabel => 'Description (optional)';

  @override
  String get wordListsPackEditorDescriptionPlaceholder =>
      'What this pack contains';

  @override
  String wordListsPackEditorDrag(String p0) {
    return 'Drag $p0 to reorder';
  }

  @override
  String get wordListsPackEditorDragTitle => 'Drag to reorder';

  @override
  String get wordListsPackEditorEditDescription =>
      'Change the pack\'s details and the order of its lists.';

  @override
  String get wordListsPackEditorEditTitle => 'Edit pack';

  @override
  String wordListsPackEditorInPack(String p0) {
    return 'Pack “$p0”';
  }

  @override
  String wordListsPackEditorLevels(String p0) {
    return 'Difficulty: $p0';
  }

  @override
  String wordListsPackEditorListActions(String p0) {
    return 'Actions for $p0';
  }

  @override
  String get wordListsPackEditorLists => 'Lists';

  @override
  String get wordListsPackEditorListsHelp =>
      'Drag the handle, or use the “…” menu, to change the order.';

  @override
  String get wordListsPackEditorName => 'Pack name';

  @override
  String get wordListsPackEditorNameHelp =>
      'Shown in the pack list and when choosing a pack to practice.';

  @override
  String get wordListsPackEditorNoLevels => 'No difficulty';

  @override
  String get wordListsPackEditorNoLists =>
      'There are no word lists to put in a pack. Create a word list first.';

  @override
  String get wordListsPackEditorNoMatch => 'No word lists match.';

  @override
  String wordListsPackEditorUpdated(String p0) {
    return 'Pack “$p0” updated.';
  }

  @override
  String wordListsPackEditorWordCount(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 words',
      one: '$p0 word',
    );
    return '$_temp0';
  }

  @override
  String get wordListsPageCatalog => 'Official packs';

  @override
  String wordListsPagePackDeleted(String p0) {
    return 'Pack “$p0” deleted.';
  }

  @override
  String wordListsPageUpdated(String p0) {
    return '“$p0” updated.';
  }

  @override
  String get wordListsRowExamples => 'Example words:';

  @override
  String get wordListsRowMoreActions => 'More actions';

  @override
  String get wordListsRowPractice => 'Practice';

  @override
  String wordListsRowRecordCount(int p0) {
    return '$p0';
  }

  @override
  String get navLinksWords => 'Browse words';

  @override
  String get navLinksInterests => 'Interests';

  @override
  String commonPackList(String p0, String p1) {
    return '$p0 › $p1';
  }

  @override
  String get wordListsWordsTitle => 'Browse words';

  @override
  String get wordListsWordsDescription =>
      'Choose a word list to see all its words, with the text to type and its note.';

  @override
  String get wordListsWordsLists => 'Word lists';

  @override
  String get wordListsWordsFilter => 'Filter by list name, category, or tag';

  @override
  String get wordListsWordsNoMatch => 'No lists match.';

  @override
  String get wordListsWordsCandidates => 'Word lists to choose from';

  @override
  String get wordListsWordsPickerTitle => 'Choose a word list';

  @override
  String get wordListsWordsPickerDescription =>
      'The words of the list you choose are shown in a table.';

  @override
  String get wordListsWordsSwitch => 'Choose list';

  @override
  String wordListsWordsSwitchList(String p0) {
    return 'Choose a word list (current: $p0)';
  }

  @override
  String wordListsWordsWordCount(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 words',
      one: '$p0 word',
    );
    return '$_temp0';
  }

  @override
  String get wordListsWordsPractice => 'Practice';

  @override
  String wordListsWordsPracticeList(String p0) {
    return 'Practice $p0';
  }

  @override
  String get wordListsWordsEdit => 'Edit';

  @override
  String wordListsWordsEditList(String p0) {
    return 'Edit $p0';
  }

  @override
  String get wordListsWordsNumber => 'Number';

  @override
  String practiceOptionsSelected(String p0) {
    return '$p0, selected';
  }

  @override
  String practiceOptionsSelect(String p0) {
    return 'Select $p0';
  }

  @override
  String practiceOptionsGroupSelected(String p0, String p1) {
    return '$p0 · $p1';
  }

  @override
  String practiceOptionsGroupLists(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 lists · choose a level',
      one: '$p0 list · choose a level',
    );
    return '$_temp0';
  }

  @override
  String practiceOptionsGroupListsPlain(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 lists · choose a list',
      one: '$p0 list · choose a list',
    );
    return '$_temp0';
  }

  @override
  String practiceOptionsLevels(String p0) {
    return 'Levels of $p0';
  }

  @override
  String practiceOptionsListsOf(String p0) {
    return 'Lists of $p0';
  }

  @override
  String get practiceOptionsChooseLevel => 'Choose a difficulty.';

  @override
  String get practiceOptionsChooseList => 'Choose a list.';

  @override
  String get practiceOptionsMatch => 'Matches the search';

  @override
  String interestsChildrenLabel(String p0) {
    return '$p0: details';
  }

  @override
  String get interestsPacksTitle => 'Official packs for your interests';

  @override
  String get interestsPacksDescription =>
      '“Add” follows the packs you switch on. Switching off a followed pack unfollows it. Check packs to follow or unfollow them all at once with the buttons below.';

  @override
  String get interestsPacksPick =>
      'Choose interests to see the official packs that fit them here.';

  @override
  String get interestsPacksNone =>
      'No official packs fit the interests you chose.';

  @override
  String get interestsPacksLists => 'Word lists';

  @override
  String get interestsPacksSeparator => ', ';

  @override
  String interestsPacksSwitch(String p0) {
    return 'Follow $p0';
  }

  @override
  String interestsPacksSelect(String p0) {
    return 'Select $p0';
  }

  @override
  String get interestsPacksSelectAll => 'Select all';

  @override
  String interestsPacksSelected(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: '$p0 selected',
      one: '$p0 selected',
    );
    return '$_temp0';
  }

  @override
  String get interestsPacksFollowSelected => 'Follow selected';

  @override
  String get interestsPacksUnfollowSelected => 'Unfollow selected';

  @override
  String get interestsPacksAdd => 'Add';

  @override
  String get interestsPacksSaving => 'Saving…';

  @override
  String interestsPacksDoneFollowed(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'Followed $p0 packs. ',
      one: 'Followed $p0 pack. ',
    );
    return '$_temp0';
  }

  @override
  String interestsPacksDoneUnfollowed(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'Unfollowed $p0 packs.',
      one: 'Unfollowed $p0 pack.',
    );
    return '$_temp0';
  }

  @override
  String get interestsPacksConfirmTitle => 'This includes unfollowing';

  @override
  String interestsPacksConfirmDescription(String p0) {
    return '$p0 will be unfollowed. Their practice history will be deleted too.';
  }

  @override
  String get settingsAppearanceHeading => 'Appearance';

  @override
  String get settingsAppearanceDescription =>
      'Choose the screen brightness. “System” follows your system setting.';

  @override
  String get settingsAppearanceSystem => 'System';

  @override
  String get settingsAppearanceLight => 'Light';

  @override
  String get settingsAppearanceDark => 'Dark';

  @override
  String get settingsAppearanceCurrent => 'In use';

  @override
  String get practiceWritingModelDescription =>
      'To read what you write on the screen, download the handwriting model for this language. Reading happens on this device.';

  @override
  String get practiceWritingModelDownload => 'Download model';

  @override
  String get practiceWritingModelDownloading => 'Downloading…';

  @override
  String get practiceWritingModelFailed =>
      'The handwriting model can’t be installed, so your system’s handwriting input is used instead.';

  @override
  String get practiceWritingModelRetry => 'Try downloading again';

  @override
  String get errorsWritingModelUnavailable =>
      'Couldn’t download the handwriting model. Check your network connection and free storage.';

  @override
  String get practiceFeedbackBackspace => 'Delete one character';

  @override
  String get practiceResultWords => 'Words';

  @override
  String practiceResultWordUnit(int p0) {
    String _temp0 = intl.Intl.pluralLogic(
      p0,
      locale: localeName,
      other: 'words',
      one: 'word',
    );
    return '$_temp0';
  }

  @override
  String get settingsPacksHeading => 'Official packs';

  @override
  String get settingsPacksDescription =>
      'Choose interests to add the lists of entry official packs to your word lists (the getting-started tour).';

  @override
  String get settingsPacksOpen => 'Add official packs by interest';

  @override
  String get settingsRomajiHeading => 'Japanese romaji input';

  @override
  String get settingsRomajiDescription =>
      'Words to be typed in kana can be typed in romaji with the Japanese input method turned off. Every common spelling counts, such as shi or si for し and sha or sya for しゃ. Kana committed through the Japanese input method count too. During practice an example in romaji appears under the field.';

  @override
  String get settingsRomajiKana => 'Kana';

  @override
  String get settingsRomajiKeys => 'Keys to type';

  @override
  String get settingsRomajiSyllabicN =>
      'ん: a single n is enough before a consonant other than n and y (かんじ → kanji).';

  @override
  String get settingsRomajiSmallTsu =>
      'っ: you can also double the consonant of the next kana (きって → kitte, まっちゃ → maccha).';

  @override
  String get wordListsRowOfficial => 'Official';

  @override
  String get wordListsRowPracticeThis => 'Practice this list';

  @override
  String get errorsSaveFailed => 'Failed to save. Please try again.';
}
