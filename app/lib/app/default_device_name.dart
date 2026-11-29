import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../state/providers.dart';

/// 既定の端末の名前（`format.defaultDevice`）を、表示言語で返す。表示言語を選んでいなければ端末の言語（ja か en）。
/// `defaultDeviceNameProvider.overrideWith(localizedDefaultDeviceName)` で使う。言語を変えると作り直される。
String localizedDefaultDeviceName(Ref ref) {
  final language = ref.watch(settingsProvider.select((s) => s.language));
  final code =
      language?.name ??
      (PlatformDispatcher.instance.locale.languageCode == 'ja' ? 'ja' : 'en');
  return lookupAppLocalizations(Locale(code)).formatDefaultDevice;
}
