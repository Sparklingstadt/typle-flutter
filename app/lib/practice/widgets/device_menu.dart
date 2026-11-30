import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart';

import '../../design/typle_colors.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/format.dart';
import '../../state/providers.dart';
import '../../state/save_setting.dart';

/// 記録に付ける端末（Web 版の DeviceMenu）。練習中は変えられない。
class DeviceMenu extends ConsumerWidget {
  const DeviceMenu({super.key, required this.current, required this.locked});

  final PracticeDevice? current;
  final bool locked;

  static const _manage = '\u0000manage';
  static const _none = '';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final devices = ref.watch(workspaceProvider).value?.devices ?? const [];
    final defaultName = ref.watch(defaultDeviceNameProvider);
    final all = [defaultDevice(name: defaultName), ...devices];
    final name = formatDevice(l, current);
    final foreground = locked ? c.mutedForeground : c.foreground;

    PopupMenuItem<String> item(String value, String text, bool selected) =>
        PopupMenuItem<String>(
          value: value,
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: selected ? const Icon(Icons.check, size: 16) : null,
              ),
              Flexible(child: Text(text, overflow: TextOverflow.ellipsis)),
            ],
          ),
        );

    return Semantics(
      label: l.practiceDeviceLabel(name),
      child: PopupMenuButton<String>(
        enabled: !locked,
        tooltip: '',
        onSelected: (value) {
          if (value == _manage) {
            context.go('/devices');
          } else {
            saveSetting(ref, l, (s) => s.setDeviceId(value));
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem<String>(
            enabled: false,
            child: Text(l.practiceDeviceHeading),
          ),
          for (final device in all)
            item(device.id, formatDevice(l, device), device.id == current?.id),
          item(_none, l.devicesNone, current == null),
          const PopupMenuDivider(),
          PopupMenuItem<String>(
            value: _manage,
            child: Row(
              children: [
                const SizedBox(
                  width: 24,
                  child: Icon(Icons.desktop_windows_outlined, size: 16),
                ),
                Flexible(child: Text(l.practiceDeviceManage)),
              ],
            ),
          ),
        ],
        child: Container(
          height: 32,
          constraints: const BoxConstraints(maxWidth: 220),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: c.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.keyboard_outlined, size: 14, color: foreground),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: foreground,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                locked ? Icons.lock_outline : Icons.expand_more,
                size: 12,
                color: foreground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
