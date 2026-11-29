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
}
