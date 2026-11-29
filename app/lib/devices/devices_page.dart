import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/badge.dart';
import '../design/widgets/page_layout.dart';
import '../design/widgets/status_message.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../l10n/error_text.g.dart';
import '../l10n/format.dart';
import '../state/providers.dart';
import 'device_editor.dart';

/// 練習に使う端末（Swift 版の `DevicesView`）：使う端末を選び、登録した端末を追加・変更・削除する。
class DevicesPage extends ConsumerStatefulWidget {
  const DevicesPage({super.key});

  @override
  ConsumerState<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends ConsumerState<DevicesPage> {
  ({String text, bool failed})? _status;

  void _done(String text) =>
      setState(() => _status = (text: text, failed: false));

  Future<void> _add() async {
    final l = AppLocalizations.of(context);
    final name = await showDeviceEditor(context);
    if (name != null && mounted) {
      _done(l.devicesAdded(name));
    }
  }

  Future<void> _edit(PracticeDevice device) async {
    final l = AppLocalizations.of(context);
    final name = await showDeviceEditor(context, device: device);
    if (name != null && mounted) {
      _done(l.devicesSaved(name));
    }
  }

  Future<void> _delete(PracticeDevice device, int records) async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.devicesDeleteTitle(device.name)),
        content: Text(
          l.devicesDeleteRemoval(device.name) +
              (records > 0
                  ? l.devicesDeleteRecords(records)
                  : l.devicesDeleteNoRecords),
        ),
        actions: [
          TypleButton(
            variant: TypleButtonVariant.outline,
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.commonFormCancel),
          ),
          TypleButton(
            variant: TypleButtonVariant.destructive,
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.commonDeleteConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    String text;
    var failed = false;
    try {
      await ref.read(workspaceProvider.notifier).deleteDevice(device.id);
      text = l.devicesDeleted(device.name);
    } on TypleError catch (e) {
      text = errorText(l, e);
      failed = true;
    }
    if (mounted) {
      setState(() => _status = (text: text, failed: failed));
    }
  }

  void _choose(String id) =>
      ref.read(settingsProvider.notifier).setDeviceId(id);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final devices = ref.watch(workspaceProvider).value?.devices ?? const [];
    final lists = ref.watch(workspaceProvider).value?.lists ?? const [];
    final chosen = ref.watch(chosenDeviceProvider);
    final defaultName = ref.watch(defaultDeviceNameProvider);
    final usage = deviceUsage(lists);
    final builtIn = defaultDevice(name: defaultName);

    Widget row(PracticeDevice device, {required bool editable}) => _DeviceRow(
      device: device,
      title: device.id == defaultDeviceId ? defaultName : device.name,
      detail: editable ? device.layout : l.devicesDefaultDetail,
      usage: usage[device.id],
      chosen: chosen?.id == device.id,
      editable: editable,
      onChoose: () => _choose(device.id),
      onEdit: () => _edit(device),
      onDelete: () => _delete(device, usage[device.id]?.count ?? 0),
    );

    return TyplePage(
      key: const Key('page-devices'),
      title: l.devicesTitle,
      description: l.devicesDescription,
      maxWidth: 832,
      children: [
        if (_status case final status?)
          Align(
            alignment: Alignment.centerLeft,
            child: status.failed
                ? StatusMessage.error(status.text)
                : StatusMessage.success(status.text),
          ),
        _Current(
          chosen: chosen,
          choices: [builtIn, ...devices],
          onChoose: _choose,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    l.devicesListHeading,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (devices.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  CountBadge(l.devicesCount(devices.length)),
                ],
                const Spacer(),
                if (devices.isNotEmpty)
                  TypleButton(
                    key: const Key('device-add'),
                    size: TypleButtonSize.lg,
                    onPressed: devices.length >= maxDevices ? null : _add,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add, size: 16),
                        const SizedBox(width: 6),
                        Text(l.devicesAdd),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            row(builtIn, editable: false),
            for (final device in devices) ...[
              const SizedBox(height: 12),
              row(device, editable: true),
            ],
            if (devices.isEmpty) ...[
              const SizedBox(height: 12),
              _Empty(onAdd: _add),
            ],
          ],
        ),
      ],
    );
  }
}

BoxDecoration _cardDecoration(TypleColors c) => BoxDecoration(
  color: c.card,
  borderRadius: BorderRadius.circular(TypleRadius.xl),
  border: Border.all(color: c.border),
);

class _Current extends ConsumerWidget {
  const _Current({
    required this.chosen,
    required this.choices,
    required this.onChoose,
  });

  final PracticeDevice? chosen;
  final List<PracticeDevice> choices;
  final void Function(String id) onChoose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final name = chosen == null
        ? l.devicesChoiceNotSelected
        : formatDevice(l, chosen);

    Widget check(bool selected) => SizedBox(
      width: 24,
      child: selected ? const Icon(Icons.check, size: 16) : null,
    );

    final change = Semantics(
      label: l.devicesCurrentChangeLabel(name),
      child: PopupMenuButton<String>(
        key: const Key('device-change'),
        tooltip: '',
        onSelected: onChoose,
        itemBuilder: (context) => [
          for (final device in choices)
            PopupMenuItem<String>(
              value: device.id,
              child: Row(
                children: [
                  check(device.id == chosen?.id),
                  Flexible(child: Text(formatDevice(l, device))),
                ],
              ),
            ),
          PopupMenuItem<String>(
            value: '',
            child: Row(
              children: [
                check(chosen == null),
                Flexible(child: Text(l.devicesNone)),
              ],
            ),
          ),
        ],
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(TypleRadius.md),
            border: Border.all(color: c.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l.devicesCurrentChange,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.expand_more, size: 16),
            ],
          ),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(c),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const IconTile(Icons.desktop_windows_outlined),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.devicesCurrentHeading,
                        style: TextStyle(
                          fontSize: 12,
                          color: c.mutedForeground,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              change,
              TypleButton(
                key: const Key('device-practice'),
                variant: TypleButtonVariant.outline,
                size: TypleButtonSize.lg,
                onPressed: () => context.go('/practice'),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.keyboard_outlined, size: 16),
                    const SizedBox(width: 6),
                    Text(l.devicesCurrentPractice),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(left: 56),
            child: Text(
              chosen == null
                  ? l.devicesCurrentNoteUnselected
                  : l.devicesCurrentNoteSelected,
              style: TextStyle(fontSize: 13, color: c.mutedForeground),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({
    required this.device,
    required this.title,
    required this.detail,
    required this.usage,
    required this.chosen,
    required this.editable,
    required this.onChoose,
    required this.onEdit,
    required this.onDelete,
  });

  final PracticeDevice device;
  final String title;
  final String detail;
  final DeviceUsage? usage;
  final bool chosen;
  final bool editable;
  final VoidCallback onChoose;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final last = usage == null ? null : parseDate(usage!.lastUsed);
    final usageText = usage == null
        ? l.devicesNeverUsed
        : l.devicesUsage(usage!.count, last == null ? '' : formatDay(l, last));

    return Semantics(
      selected: chosen,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('device-row-${device.id}'),
          borderRadius: BorderRadius.circular(TypleRadius.xl),
          onTap: onChoose,
          child: Ink(
            padding: const EdgeInsets.all(20),
            decoration: _cardDecoration(c),
            child: Row(
              children: [
                const IconTile(Icons.desktop_windows_outlined),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (chosen)
                            Pill(
                              height: 22,
                              fill: c.successSoft,
                              children: [
                                Icon(Icons.check, size: 11, color: c.success),
                                Text(
                                  l.devicesInUse,
                                  style: TextStyle(color: c.success),
                                ),
                              ],
                            ),
                        ],
                      ),
                      if (detail.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          detail,
                          style: TextStyle(
                            fontSize: 14,
                            color: c.mutedForeground,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(Icons.history, size: 13, color: c.mutedForeground),
                const SizedBox(width: 4),
                Text(
                  usageText,
                  style: TextStyle(fontSize: 13, color: c.mutedForeground),
                ),
                if (editable) ...[
                  const SizedBox(width: 8),
                  Semantics(
                    label: l.devicesEditLabel(device.name),
                    child: TypleButton(
                      key: Key('device-edit-${device.id}'),
                      variant: TypleButtonVariant.ghost,
                      size: TypleButtonSize.icon,
                      onPressed: onEdit,
                      child: const Icon(Icons.edit_outlined, size: 16),
                    ),
                  ),
                  Semantics(
                    label: l.devicesDeleteLabel(device.name),
                    child: TypleButton(
                      key: Key('device-delete-${device.id}'),
                      variant: TypleButtonVariant.ghost,
                      size: TypleButtonSize.icon,
                      onPressed: onDelete,
                      child: Icon(
                        Icons.delete_outline,
                        size: 16,
                        color: c.mutedForeground,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: _cardDecoration(c),
      child: Column(
        children: [
          const IconTile(Icons.desktop_windows_outlined, size: 48),
          const SizedBox(height: 12),
          Text(
            l.devicesEmptyTitle,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Text(
              l.devicesEmptyDescription,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: c.mutedForeground),
            ),
          ),
          const SizedBox(height: 12),
          TypleButton(
            key: const Key('device-add-empty'),
            size: TypleButtonSize.lg,
            onPressed: onAdd,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.add, size: 16),
                const SizedBox(width: 6),
                Text(l.devicesAdd),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l.devicesEmptyExample,
            style: TextStyle(fontSize: 12, color: c.mutedForeground),
          ),
        ],
      ),
    );
  }
}
