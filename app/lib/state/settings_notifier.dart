import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typle_core/typle_core.dart' show TypleError;

import '../storage/settings_store.dart';
import 'providers.dart';

class Settings {
  final AppLanguage? language;
  final Appearance appearance;
  final bool liveStatsVisible;
  final bool welcomeDismissed;
  final bool writing;
  final WritingMethod writingMethod;

  /// 入力の設定。練習のキーの判定（`typingOptionsProvider`）に効く。
  final bool simpleSpecialInput;
  final bool ignoreCase;

  /// 思い出して打つ。
  final bool recall;

  /// 選んだ端末の id。null はまだ選んでいない、"" は未選択。
  final String? deviceId;

  const Settings({
    this.language,
    this.appearance = Appearance.system,
    this.liveStatsVisible = true,
    this.welcomeDismissed = false,
    this.writing = false,
    this.writingMethod = WritingMethod.canvas,
    this.simpleSpecialInput = false,
    this.ignoreCase = false,
    this.recall = false,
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
      welcomeDismissed: store.welcomeDismissed,
      writing: store.writing,
      writingMethod: store.writingMethod,
      simpleSpecialInput: store.simpleSpecialInput,
      ignoreCase: store.ignoreCase,
      recall: store.recall,
      deviceId: store.deviceId,
    );
  }

  Future<void> setLanguage(AppLanguage value) async {
    await _write(() => _store.setLanguage(value));
    state = _copy(language: value);
  }

  Future<void> setAppearance(Appearance value) async {
    await _write(() => _store.setAppearance(value));
    state = _copy(appearance: value);
  }

  Future<void> setLiveStatsVisible(bool value) async {
    await _write(() => _store.setLiveStatsVisible(value));
    state = _copy(liveStatsVisible: value);
  }

  Future<void> setWriting(bool value) async {
    await _write(() => _store.setWriting(value));
    state = _copy(writing: value);
  }

  Future<void> setWritingMethod(WritingMethod value) async {
    await _write(() => _store.setWritingMethod(value));
    state = _copy(writingMethod: value);
  }

  Future<void> setSimpleSpecialInput(bool value) async {
    await _write(() => _store.setSimpleSpecialInput(value));
    state = _copy(simpleSpecialInput: value);
  }

  Future<void> setIgnoreCase(bool value) async {
    await _write(() => _store.setIgnoreCase(value));
    state = _copy(ignoreCase: value);
  }

  Future<void> setRecall(bool value) async {
    await _write(() => _store.setRecall(value));
    state = _copy(recall: value);
  }

  Future<void> dismissWelcome() async {
    await _write(() => _store.dismissWelcome());
    state = _copy(welcomeDismissed: true);
  }

  Future<void> setDeviceId(String? id) async {
    await _write(() => _store.setDeviceId(id));
    state = Settings(
      language: state.language,
      appearance: state.appearance,
      liveStatsVisible: state.liveStatsVisible,
      welcomeDismissed: state.welcomeDismissed,
      writing: state.writing,
      writingMethod: state.writingMethod,
      simpleSpecialInput: state.simpleSpecialInput,
      ignoreCase: state.ignoreCase,
      recall: state.recall,
      deviceId: id,
    );
  }

  /// 端末に書けなかったときは、どの失敗も `localWriteFailed` にする。状態は書けたときだけ変える。
  Future<void> _write(Future<void> Function() write) async {
    try {
      await write();
    } on TypleError {
      rethrow;
    } catch (_) {
      throw const TypleError('localWriteFailed');
    }
  }

  Settings _copy({
    AppLanguage? language,
    Appearance? appearance,
    bool? liveStatsVisible,
    bool? welcomeDismissed,
    bool? writing,
    WritingMethod? writingMethod,
    bool? simpleSpecialInput,
    bool? ignoreCase,
    bool? recall,
  }) => Settings(
    language: language ?? state.language,
    appearance: appearance ?? state.appearance,
    liveStatsVisible: liveStatsVisible ?? state.liveStatsVisible,
    welcomeDismissed: welcomeDismissed ?? state.welcomeDismissed,
    writing: writing ?? state.writing,
    writingMethod: writingMethod ?? state.writingMethod,
    simpleSpecialInput: simpleSpecialInput ?? state.simpleSpecialInput,
    ignoreCase: ignoreCase ?? state.ignoreCase,
    recall: recall ?? state.recall,
    deviceId: state.deviceId,
  );
}
