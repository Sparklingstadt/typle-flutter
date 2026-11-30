import 'package:shared_preferences/shared_preferences.dart';

import 'workspace_repository.dart' show localAccountId;

enum Appearance { system, light, dark }

enum AppLanguage { ja, en }

/// Handwriting の書き方。名前がそのまま保存の文字列（`writingMethod`）。
enum WritingMethod { canvas, system }

/// 設定の保存。キーは Swift 版・Web 版と同じ。
class SettingsStore {
  final SharedPreferences _prefs;

  SettingsStore(this._prefs);

  static const _languageKey = 'typle-r:language';
  static const _themeKey = 'typle-r:theme';
  static const _liveStatsHiddenKey = 'typle-r:live-stats-hidden';
  static const _welcomeDismissedKey = 'typle-r:welcome-dismissed';
  static const _writingModeKey = 'writingMode';
  static const _writingMethodKey = 'writingMethod';
  static const _simpleSpecialInputKey = 'typle-r:simple-special-input';
  static const _ignoreCaseKey = 'typle-r:ignore-case';
  static const _practiceModeKey = 'typle-r:practice-mode';
  static const _deviceKey = 'typle-r:device:flutter:local';

  /// ないときは null（呼ぶ側が端末の言語にする）。
  AppLanguage? get language {
    final value = _prefs.getString(_languageKey);
    for (final l in AppLanguage.values) {
      if (l.name == value) {
        return l;
      }
    }
    return null;
  }

  Future<void> setLanguage(AppLanguage value) =>
      _prefs.setString(_languageKey, value.name);

  Appearance get appearance {
    final value = _prefs.getString(_themeKey);
    for (final a in Appearance.values) {
      if (a.name == value) {
        return a;
      }
    }
    return Appearance.system;
  }

  Future<void> setAppearance(Appearance value) =>
      _prefs.setString(_themeKey, value.name);

  bool get liveStatsVisible => !(_prefs.getBool(_liveStatsHiddenKey) ?? false);

  Future<void> setLiveStatsVisible(bool visible) =>
      _prefs.setBool(_liveStatsHiddenKey, !visible);

  /// Handwriting を選んでいるか。`"writing"` のときだけ書き、タイピングに戻したら消す（Web 版・Swift 版と同じ）。
  bool get writing => _prefs.getString(_writingModeKey) == 'writing';

  Future<void> setWriting(bool value) async {
    if (value) {
      await _prefs.setString(_writingModeKey, 'writing');
    } else {
      await _prefs.remove(_writingModeKey);
    }
  }

  /// 知らない値は canvas。
  WritingMethod get writingMethod {
    final value = _prefs.getString(_writingMethodKey);
    for (final m in WritingMethod.values) {
      if (m.name == value) {
        return m;
      }
    }
    return WritingMethod.canvas;
  }

  Future<void> setWritingMethod(WritingMethod value) =>
      _prefs.setString(_writingMethodKey, value.name);

  /// 特殊文字の簡易入力（入力の設定）。
  bool get simpleSpecialInput =>
      _prefs.getBool(_simpleSpecialInputKey) ?? false;

  Future<void> setSimpleSpecialInput(bool value) =>
      _prefs.setBool(_simpleSpecialInputKey, value);

  /// 大文字・小文字を区別しない（入力の設定）。
  bool get ignoreCase => _prefs.getBool(_ignoreCaseKey) ?? false;

  Future<void> setIgnoreCase(bool value) =>
      _prefs.setBool(_ignoreCaseKey, value);

  /// 思い出して打つ。`"recall"` のときだけ書き、オフにしたら消す（Web 版・Swift 版と同じ）。
  bool get recall => _prefs.getString(_practiceModeKey) == 'recall';

  Future<void> setRecall(bool value) async {
    if (value) {
      await _prefs.setString(_practiceModeKey, 'recall');
    } else {
      await _prefs.remove(_practiceModeKey);
    }
  }

  String? get deviceId => _prefs.getString(_deviceKey);

  Future<void> setDeviceId(String? id) async {
    if (id == null) {
      await _prefs.remove(_deviceKey);
    } else {
      await _prefs.setString(_deviceKey, id);
    }
  }

  /// ツアーを閉じた印（アカウントの id の配列。Web 版・Swift 版と同じ）。
  bool get welcomeDismissed =>
      (_prefs.getStringList(_welcomeDismissedKey) ?? const []).contains(
        localAccountId,
      );

  Future<void> dismissWelcome() async {
    final marks = _prefs.getStringList(_welcomeDismissedKey) ?? [];
    if (marks.contains(localAccountId)) {
      return;
    }
    await _prefs.setStringList(_welcomeDismissedKey, [
      ...marks,
      localAccountId,
    ]);
  }
}
