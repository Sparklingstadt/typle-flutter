import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:typle/state/providers.dart';
import 'package:typle/storage/settings_store.dart';
import 'package:typle_core/typle_core.dart';

Future<(ProviderContainer, SettingsStore)> make([
  Map<String, Object> initial = const {},
  List<PracticeDevice> devices = const [],
]) async {
  SharedPreferences.setMockInitialValues(initial);
  final store = SettingsStore(await SharedPreferences.getInstance());
  final container = ProviderContainer.test(
    overrides: [
      settingsStoreProvider.overrideWithValue(store),
      defaultDeviceNameProvider.overrideWithValue('デフォルト'),
    ],
  );
  return (container, store);
}

void main() {
  test('読み込み時に保存された設定を返す', () async {
    final (c, _) = await make({
      'typle-r:language': 'en',
      'typle-r:theme': 'dark',
      'typle-r:live-stats-hidden': true,
      'typle-r:device:flutter:local': 'd1',
    });
    final s = c.read(settingsProvider);
    expect(s.language, AppLanguage.en);
    expect(s.appearance, Appearance.dark);
    expect(s.liveStatsVisible, false);
    expect(s.deviceId, 'd1');
  });

  test('各 setter は SettingsStore に書いて state を変える', () async {
    final (c, store) = await make();
    final n = c.read(settingsProvider.notifier);
    await n.setLanguage(AppLanguage.ja);
    await n.setAppearance(Appearance.light);
    await n.setLiveStatsVisible(false);
    await n.setDeviceId('x');
    expect(store.language, AppLanguage.ja);
    expect(store.appearance, Appearance.light);
    expect(store.liveStatsVisible, false);
    expect(store.deviceId, 'x');
    final s = c.read(settingsProvider);
    expect(s.language, AppLanguage.ja);
    expect(s.appearance, Appearance.light);
    expect(s.liveStatsVisible, false);
    expect(s.deviceId, 'x');
    await n.setDeviceId(null);
    expect(store.deviceId, isNull);
    expect(c.read(settingsProvider).deviceId, isNull);
  });
}
