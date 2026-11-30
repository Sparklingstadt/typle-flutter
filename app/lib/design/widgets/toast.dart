import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../typle_colors.dart';

/// 画面の下に出す一言。[id] は出すたびに変わる（同じ文でも新しいトーストとして扱う）。
class ToastMessage {
  const ToastMessage(this.id, this.text);

  final int id;
  final String text;
}

/// 保存したことを画面の下に 4 秒出す（Swift 版の `AppModel.toast`・`notify`）。
/// 新しく出すと古いものを置き換え、時間も数え直す。
class ToastNotifier extends Notifier<ToastMessage?> {
  static const duration = Duration(seconds: 4);

  Timer? _timer;
  int _lastId = 0;

  @override
  ToastMessage? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  void show(String text) {
    _timer?.cancel();
    final toast = ToastMessage(++_lastId, text);
    state = toast;
    _timer = Timer(duration, () => dismiss(toast));
  }

  /// [toast] がまだ出ているときだけ消す（置き換えられたあとの古い呼び出しを無視する）。
  void dismiss(ToastMessage toast) {
    if (state?.id == toast.id) {
      _timer?.cancel();
      state = null;
    }
  }
}

final toastProvider = NotifierProvider<ToastNotifier, ToastMessage?>(
  ToastNotifier.new,
);

/// [child] の上、下端にトーストを重ねる。出たときに読み上げる。
class ToastHost extends ConsumerWidget {
  const ToastHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(toastProvider, (previous, next) {
      if (next != null && next.id != previous?.id) {
        SemanticsService.sendAnnouncement(
          View.of(context),
          next.text,
          Directionality.of(context),
          assertiveness: Assertiveness.assertive,
        );
      }
    });
    final toast = ref.watch(toastProvider);
    return Stack(
      children: [
        Positioned.fill(child: child),
        Positioned(
          left: 24,
          right: 24,
          bottom: 24,
          child: IgnorePointer(
            ignoring: toast == null,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                switchOutCurve: Curves.easeOut,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0, 0.4),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: toast == null
                    ? const SizedBox.shrink(key: Key('toast-none'))
                    : _ToastCard(
                        key: ValueKey(toast.id),
                        toast: toast,
                        onTap: () =>
                            ref.read(toastProvider.notifier).dismiss(toast),
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ToastCard extends StatelessWidget {
  const _ToastCard({super.key, required this.toast, required this.onTap});

  final ToastMessage toast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return GestureDetector(
      key: const Key('toast'),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(TypleRadius.lg),
          border: Border.all(color: c.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, size: 18, color: c.primary),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                toast.text,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: c.foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
