import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:typle/storage/settings_store.dart';

void main() {
  test('値がないときの既定', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsStore(await SharedPreferences.getInstance());
    expect(s.language, isNull);
    expect(s.appearance, Appearance.system);
    expect(s.liveStatsVisible, isTrue);
    expect(s.deviceId, isNull);
  });

  test('保存して読み直すと同じ値、キーは Swift 版と同じ', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsStore(prefs);
    await s.setLanguage(AppLanguage.en);
    await s.setAppearance(Appearance.dark);
    await s.setLiveStatsVisible(false);
    await s.setDeviceId('d1');
    final again = SettingsStore(prefs);
    expect(again.language, AppLanguage.en);
    expect(again.appearance, Appearance.dark);
    expect(again.liveStatsVisible, isFalse);
    expect(again.deviceId, 'd1');
    expect(prefs.getString('typle-r:language'), 'en');
    expect(prefs.getString('typle-r:theme'), 'dark');
    expect(prefs.getBool('typle-r:live-stats-hidden'), isTrue);
    expect(prefs.getString('typle-r:device:flutter:local'), 'd1');
    await s.setDeviceId(null);
    expect(s.deviceId, isNull);
  });

  test('Handwriting の選び: 既定はタイピングと canvas', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsStore(await SharedPreferences.getInstance());
    expect(s.writing, isFalse);
    expect(s.writingMethod, WritingMethod.canvas);
  });

  test('writing は "writing" だけを書き、戻したらキーを消す', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsStore(prefs);
    await s.setWriting(true);
    expect(prefs.getString('writingMode'), 'writing');
    expect(SettingsStore(prefs).writing, isTrue);
    await s.setWriting(false);
    expect(prefs.containsKey('writingMode'), isFalse);
    expect(s.writing, isFalse);
  });

  test('知らない writingMode の値は Handwriting にしない', () async {
    SharedPreferences.setMockInitialValues({'writingMode': 'pen'});
    final s = SettingsStore(await SharedPreferences.getInstance());
    expect(s.writing, isFalse);
  });

  test('writingMethod は名前を保存し、知らない値は canvas', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsStore(prefs);
    await s.setWritingMethod(WritingMethod.system);
    expect(prefs.getString('writingMethod'), 'system');
    expect(s.writingMethod, WritingMethod.system);
    await prefs.setString('writingMethod', 'pen');
    expect(s.writingMethod, WritingMethod.canvas);
  });

  test('入力の設定と思い出して打つのキーと値は Web 版・Swift 版と同じ', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsStore(prefs);
    expect(s.simpleSpecialInput, isFalse);
    expect(s.ignoreCase, isFalse);
    expect(s.recall, isFalse);
    await s.setSimpleSpecialInput(true);
    await s.setIgnoreCase(true);
    await s.setRecall(true);
    expect(prefs.getBool('typle-r:simple-special-input'), isTrue);
    expect(prefs.getBool('typle-r:ignore-case'), isTrue);
    expect(prefs.getString('typle-r:practice-mode'), 'recall');
    final again = SettingsStore(prefs);
    expect(again.simpleSpecialInput, isTrue);
    expect(again.ignoreCase, isTrue);
    expect(again.recall, isTrue);
    await s.setSimpleSpecialInput(false);
    await s.setRecall(false);
    expect(prefs.getBool('typle-r:simple-special-input'), isFalse);
    expect(prefs.containsKey('typle-r:practice-mode'), isFalse);
    expect(SettingsStore(prefs).recall, isFalse);
  });
}
