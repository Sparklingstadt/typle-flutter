import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/providers.dart';

/// `shouldWelcomeProvider` の値を、`GoRouter.refreshListenable` につなげる [ValueListenable] にする。
class WelcomeGate extends ValueNotifier<bool> {
  WelcomeGate(ProviderContainer container)
    : super(container.read(shouldWelcomeProvider)) {
    _subscription = container.listen<bool>(
      shouldWelcomeProvider,
      (_, next) => value = next,
    );
  }

  late final ProviderSubscription<bool> _subscription;

  @override
  void dispose() {
    _subscription.close();
    super.dispose();
  }
}
