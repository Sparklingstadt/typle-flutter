import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../design/theme.dart';
import '../l10n/app_localizations.dart';
import '../state/providers.dart';
import '../storage/settings_store.dart';

class TypleApp extends ConsumerWidget {
  const TypleApp({super.key, required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp.router(
      routerConfig: router,
      onGenerateTitle: (context) => 'Typle',
      theme: typleTheme(Brightness.light),
      darkTheme: typleTheme(Brightness.dark),
      themeMode: switch (settings.appearance) {
        Appearance.system => ThemeMode.system,
        Appearance.light => ThemeMode.light,
        Appearance.dark => ThemeMode.dark,
      },
      locale: settings.language == null
          ? null
          : Locale(settings.language!.name),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
