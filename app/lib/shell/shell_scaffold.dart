import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/badge.dart';
import '../design/widgets/skeleton.dart';
import '../design/widgets/status_message.dart';
import '../design/widgets/toast.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../l10n/error_text.g.dart';
import '../lists/editor_guard.dart';
import '../state/providers.dart';
import 'nav_list.dart';
import 'top_bar.dart';

/// Swift 版・Web 版と同じ。この幅以上ならサイドバー、未満なら上部バーのメニューで開くドロワー。
const sidebarBreakpoint = 1280.0;

const _sidebarWidth = 240.0;
const _drawerWidth = 288.0;
const _compactWidth = 600.0;

/// 画面の枠：上部バーと、その下のサイドバー（広いとき）と画面（Swift 版の `RootView`）。
class ShellScaffold extends ConsumerStatefulWidget {
  const ShellScaffold({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<ShellScaffold> createState() => _ShellScaffoldState();
}

class _ShellScaffoldState extends ConsumerState<ShellScaffold> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  /// 移動の途中（確認や畳む待ち）に、もう一度押されても無視する。
  bool _selecting = false;

  Future<void> _select(NavDestination item) async {
    if (_selecting) {
      return;
    }
    _selecting = true;
    try {
      final shell = widget.shell;
      if (shell.currentIndex == NavDestination.createPack.branch) {
        // パックの作成で保存していない変更があるうちは確認する。離れる（または開き直す）なら下書きを捨てる。
        if (ref.read(editorGuardProvider).dirty &&
            (!await confirmDiscard(context) || !mounted)) {
          return;
        }
        ref.read(editorGuardProvider).dirty = false;
        ref.read(packCreateGenerationProvider.notifier).next();
        if (item.branch == NavDestination.createPack.branch) {
          return;
        }
      }
      if (shell.currentIndex == NavDestination.packs.branch) {
        // 単語リストの編集で保存していない変更があるうちは、移り先が一覧自身でも確認する。
        if (ref.read(editorGuardProvider).dirty &&
            (!await confirmDiscard(context) || !mounted)) {
          return;
        }
        // 編集の画面を畳んで、リストの枝が一覧に戻った状態にする（残った編集画面を、あとで開き直さない）。
        final router = GoRouter.of(context);
        if (router.routerDelegate.currentConfiguration.uri.path != '/edit') {
          router.go('/edit');
          await WidgetsBinding.instance.endOfFrame;
          if (!mounted) {
            return;
          }
        }
        if (item.branch == NavDestination.packs.branch) {
          return;
        }
      }
      if (item.branch == NavDestination.packs.branch) {
        // 単語パックはいつも一覧から開く（Swift のサイドバーの .edit）。ページの中のリンク（公式パック →
        // 関心など）で枝を離れて、子の画面が残っていても開き直さない。残った編集に変更があれば確かめる。
        if (ref.read(editorGuardProvider).dirty &&
            (!await confirmDiscard(context) || !mounted)) {
          return;
        }
        ref.read(editorGuardProvider).dirty = false;
        shell.goBranch(item.branch, initialLocation: true);
        return;
      }
      shell.goBranch(
        item.branch,
        initialLocation: item.branch == shell.currentIndex,
      );
    } finally {
      _selecting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= sidebarBreakpoint;
        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: c.background,
          drawer: wide ? null : _buildDrawer(context),
          drawerEnableOpenDragGesture: false,
          body: Column(
            children: [
              TopBar(
                showsMenu: !wide,
                showsStorage: constraints.maxWidth >= _compactWidth,
                onMenu: () => _scaffoldKey.currentState?.openDrawer(),
                onBrand: () => _select(NavDestination.home),
              ),
              Expanded(
                child: SafeArea(
                  top: false,
                  // トーストはサイドバーも含めた画面の下の中央に出す（Swift 版の AppModel.toast）。
                  child: ToastHost(
                    child: Row(
                      children: [
                        if (wide)
                          Container(
                            key: const Key('sidebar'),
                            width: _sidebarWidth,
                            decoration: BoxDecoration(
                              color: c.background,
                              border: Border(
                                right: BorderSide(color: c.border),
                              ),
                            ),
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(12),
                              child: NavList(
                                currentBranch: widget.shell.currentIndex,
                                onSelect: _select,
                                onNavigate: () {},
                              ),
                            ),
                          ),
                        Expanded(child: _Body(shell: widget.shell)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDrawer(BuildContext context) {
    final c = TypleColors.of(context);
    final l = AppLocalizations.of(context);
    return Drawer(
      width: _drawerWidth,
      backgroundColor: c.background,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Brand(
                    onTap: () {
                      _select(NavDestination.home);
                      _scaffoldKey.currentState?.closeDrawer();
                    },
                  ),
                  const Spacer(),
                  Tooltip(
                    message: l.navCloseMenu,
                    child: TypleButton(
                      key: const Key('drawer-close'),
                      variant: TypleButtonVariant.ghost,
                      size: TypleButtonSize.icon,
                      onPressed: () => _scaffoldKey.currentState?.closeDrawer(),
                      child: const Icon(Icons.close, size: 18),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const StorageBadge(),
              Expanded(
                child: SingleChildScrollView(
                  child: NavList(
                    currentBranch: widget.shell.currentIndex,
                    onSelect: _select,
                    onNavigate: () => _scaffoldKey.currentState?.closeDrawer(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 画面の本体。データを読めていないあいだは読み込み中か失敗の表示にする。一般だけは、保存先を変えられるように
/// 読めなくても開く（Swift 版と同じ）。
class _Body extends ConsumerWidget {
  const _Body({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(workspaceProvider);
    // 一般と入力は、保存先を変えたり設定を見たりできるように、読めなくても開く。
    final inSettings =
        shell.currentIndex == NavDestination.general.branch ||
        shell.currentIndex == NavDestination.input.branch;
    if (inSettings || workspace.hasValue) {
      return shell;
    }
    final c = TypleColors.of(context);
    final l = AppLocalizations.of(context);
    final error = workspace.error;
    if (error == null) {
      final path = GoRouter.of(context)
          .routerDelegate
          .currentConfiguration
          .uri
          .path;
      return LoadingPage(kind: SkeletonKind.forPath(path));
    }
    final message = error is TypleError
        ? errorText(l, error)
        : l.errorsLoadFailed;
    return ColoredBox(
      color: c.page,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Container(
              key: const Key('load-error'),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(TypleRadius.xl),
                border: Border.all(color: c.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  StatusMessage.error(l.errorsLoadFailed, size: 16),
                  const SizedBox(height: 12),
                  Text(message, style: const TextStyle(fontSize: 14)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      TypleButton(
                        onPressed: () =>
                            ref.read(workspaceProvider.notifier).reload(),
                        child: Text(l.commonRetry),
                      ),
                      TypleButton(
                        variant: TypleButtonVariant.outline,
                        onPressed: () =>
                            shell.goBranch(NavDestination.general.branch),
                        child: Text(l.navLinksGeneral),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
