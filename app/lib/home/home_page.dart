import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// ホーム（仮。Task 5 で作り込む）。
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      key: const Key('page-home'),
      child: Text(
        AppLocalizations.of(context).navLinksHome,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
    );
  }
}
