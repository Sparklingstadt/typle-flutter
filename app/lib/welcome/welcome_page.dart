import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../state/providers.dart';

/// はじめての人のツアー（仮。Task 6 で作り込む）。
class WelcomePage extends ConsumerWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      key: const Key('page-welcome'),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l.homeWelcomeTitle,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            TypleButton(
              key: const Key('welcome-later'),
              variant: TypleButtonVariant.outline,
              onPressed: () async {
                await ref.read(settingsProvider.notifier).dismissWelcome();
                if (context.mounted) {
                  context.go('/home');
                }
              },
              child: Text(l.tourLater),
            ),
          ],
        ),
      ),
    );
  }
}
