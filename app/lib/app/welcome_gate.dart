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

/// 最初の画面を出す前に、保存したデータを一度読んでおく。読む前は `shouldWelcome` が false なので、
/// そのまま描くとホームが一瞬見えてからツアーへ移ってしまう。読めなかったときの失敗は
/// `workspaceProvider` の状態に残り（ここでは投げない）、画面が理由を出す。
Future<void> preloadWorkspace(ProviderContainer container) async {
  try {
    await container.read(workspaceProvider.future);
  } on Object {
    // 読めなかった。理由は workspaceProvider の AsyncError に残る。
  }
}
