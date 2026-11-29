import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typle_core/typle_core.dart' show TypleError;

import '../design/widgets/toast.dart';
import '../l10n/app_localizations.dart';
import '../l10n/error_text.g.dart';
import 'providers.dart';

/// 設定を保存する。書けなければ理由をトーストで知らせ、false を返す（設定は変わらない）。
/// 押したボタンから呼ぶので、失敗を捕まえない非同期の例外にしない。
Future<bool> saveSetting(
  WidgetRef ref,
  AppLocalizations l,
  Future<void> Function(SettingsNotifier settings) save,
) async {
  final toast = ref.read(toastProvider.notifier);
  try {
    await save(ref.read(settingsProvider.notifier));
    return true;
  } on TypleError catch (e) {
    toast.show(errorText(l, e));
    return false;
  }
}
