import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/settings_store.dart';
import 'providers.dart';

class Settings {
  final AppLanguage? language;
  final Appearance appearance;
  final bool liveStatsVisible;

  /// 選んだ端末の id。null はまだ選んでいない、"" は未選択。
  final String? deviceId;

  const Settings({
    this.language,
    this.appearance = Appearance.system,
    this.liveStatsVisible = true,
    this.deviceId,
  });
}

class SettingsNotifier extends Notifier<Settings> {
  SettingsStore get _store => ref.read(settingsStoreProvider);

  @override
  Settings build() {
    final store = ref.watch(settingsStoreProvider);
    return Settings(
      language: store.language,
      appearance: store.appearance,
      liveStatsVisible: store.liveStatsVisible,
      deviceId: store.deviceId,
    );
  }

  Future<void> setLanguage(AppLanguage value) async {
    await _store.setLanguage(value);
    state = _copy(language: value);
  }

  Future<void> setAppearance(Appearance value) async {
    await _store.setAppearance(value);
    state = _copy(appearance: value);
  }

  Future<void> setLiveStatsVisible(bool value) async {
    await _store.setLiveStatsVisible(value);
    state = _copy(liveStatsVisible: value);
  }

  Future<void> setDeviceId(String? id) async {
    await _store.setDeviceId(id);
    state = Settings(
      language: state.language,
      appearance: state.appearance,
      liveStatsVisible: state.liveStatsVisible,
      deviceId: id,
    );
  }

  Settings _copy({
    AppLanguage? language,
    Appearance? appearance,
    bool? liveStatsVisible,
  }) => Settings(
    language: language ?? state.language,
    appearance: appearance ?? state.appearance,
    liveStatsVisible: liveStatsVisible ?? state.liveStatsVisible,
    deviceId: state.deviceId,
  );
}
