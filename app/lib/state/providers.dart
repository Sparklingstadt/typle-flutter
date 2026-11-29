import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typle_core/typle_core.dart' as core;
import 'package:typle_core/typle_core.dart'
    show PracticeDevice, WorkspaceDocument;

import '../storage/settings_store.dart';
import '../storage/workspace_repository.dart';
import 'settings_notifier.dart';
import 'workspace_notifier.dart';

export '../storage/settings_store.dart' show WritingMethod;
export 'settings_notifier.dart';
export 'workspace_notifier.dart';

/// `main.dart` とテストで override する。
final workspaceRepositoryProvider = Provider<WorkspaceRepository>(
  (ref) => throw UnimplementedError(),
);

final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => throw UnimplementedError(),
);

/// 既定の端末の名前（文言 `format.defaultDevice`）。`main.dart` で現在の言語の文言を入れて override する。
final defaultDeviceNameProvider = Provider<String>(
  (ref) => throw UnimplementedError(),
);

/// 読めないファイルは待っても直らないので、Riverpod 3 の自動の再試行はしない（`reload()` で読み直す）。
final workspaceProvider =
    AsyncNotifierProvider<WorkspaceNotifier, WorkspaceDocument>(
      WorkspaceNotifier.new,
      retry: (_, _) => null,
    );

final settingsProvider = NotifierProvider<SettingsNotifier, Settings>(
  SettingsNotifier.new,
);

/// 入力の設定が練習のキーの判定に出す `TypingOptions`。練習は打つたびに読むので、切り替えは次の 1 キーから効く。
final typingOptionsProvider = Provider<core.TypingOptions>(
  (ref) => core.TypingOptions(
    ignoreAccents: ref.watch(
      settingsProvider.select((s) => s.simpleSpecialInput),
    ),
    ignoreCase: ref.watch(settingsProvider.select((s) => s.ignoreCase)),
  ),
);

/// 練習に使う端末。未選択（""）なら null。
final chosenDeviceProvider = Provider<PracticeDevice?>((ref) {
  final devices = ref.watch(workspaceProvider).value?.devices ?? const [];
  return core.chosenDevice(
    devices,
    id: ref.watch(settingsProvider.select((s) => s.deviceId)),
    defaultName: ref.watch(defaultDeviceNameProvider),
  );
});

/// 保存した回数。最初の保存まで 0、読む前は null。`workspaceProvider` が変わるたびに読み直す。
final workspaceRevisionProvider = Provider<int?>((ref) {
  ref.watch(workspaceProvider);
  return ref.read(workspaceRepositoryProvider).revision;
});

/// ツアーを見せるか（保存したことがなく、ツアーを閉じていない）。
final shouldWelcomeProvider = Provider<bool>(
  (ref) => core.shouldWelcome(
    revision: ref.watch(workspaceRevisionProvider),
    dismissed: ref.watch(settingsProvider.select((s) => s.welcomeDismissed)),
  ),
);

/// 今の時刻。ホームの集計が使う。テストで固定した時刻に差し替える。
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
