import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design/typle_colors.dart';
import '../design/widgets/badge.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../storage/settings_store.dart';
import '../state/save_setting.dart';

/// 上部バー（Swift 版の `TopBar`）：狭いときのメニュー、ブランド、保存先、ライト／ダークの切り替え。
class TopBar extends ConsumerWidget {
  const TopBar({
    super.key,
    required this.showsMenu,
    this.showsStorage = true,
    this.onMenu,
    this.onBrand,
  });

  final bool showsMenu;

  /// 保存先の表示。携帯の幅では入らないので、ドロワーの中だけに出す。
  final bool showsStorage;
  final VoidCallback? onMenu;
  final VoidCallback? onBrand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    // 上（ステータスバー）と横（切り欠き）の安全な範囲の内側に、高さ 56 のバーを置く。背景は端まで届かせる。
    return Container(
      decoration: BoxDecoration(
        color: c.background,
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                if (showsMenu)
                  Tooltip(
                    message: l.navOpenMenu,
                    child: TypleButton(
                      key: const Key('menu-button'),
                      variant: TypleButtonVariant.ghost,
                      size: TypleButtonSize.iconLg,
                      onPressed: onMenu,
                      child: const Icon(Icons.menu, size: 20),
                    ),
                  ),
                Brand(onTap: onBrand),
                const Spacer(),
                if (showsStorage) ...[
                  const StorageBadge(),
                  const SizedBox(width: 4),
                ],
                Tooltip(
                  message: dark ? l.navThemeToLight : l.navThemeToDark,
                  child: TypleButton(
                    key: const Key('theme-toggle'),
                    variant: TypleButtonVariant.ghost,
                    size: TypleButtonSize.iconLg,
                    onPressed: () => saveSetting(
                      ref,
                      l,
                      (s) => s.setAppearance(
                        dark ? Appearance.light : Appearance.dark,
                      ),
                    ),
                    child: Icon(
                      dark
                          ? Icons.dark_mode_outlined
                          : Icons.light_mode_outlined,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 黒いキーボードの印と「Typle」。
class Brand extends StatelessWidget {
  const Brand({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).navLinksHome,
      excludeSemantics: true,
      child: InkWell(
        key: const Key('brand'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(TypleRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: c.primary,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(
                  Icons.keyboard_outlined,
                  size: 16,
                  color: c.primaryForeground,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Typle',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: c.foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
