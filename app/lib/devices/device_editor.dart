import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../l10n/error_text.g.dart';
import '../state/providers.dart';

/// 端末を追加・編集するダイアログ（Swift 版の `DeviceEditor`）。保存した端末の名前を返す。
Future<String?> showDeviceEditor(
  BuildContext context, {
  PracticeDevice? device,
}) => showDialog<String>(
  context: context,
  builder: (context) => DeviceEditor(device: device),
);

class DeviceEditor extends ConsumerStatefulWidget {
  const DeviceEditor({super.key, this.device});

  /// 編集する端末。null なら追加。
  final PracticeDevice? device;

  @override
  ConsumerState<DeviceEditor> createState() => _DeviceEditorState();
}

class _DeviceEditorState extends ConsumerState<DeviceEditor> {
  late final _name = TextEditingController(text: widget.device?.name ?? '');
  late final _layout = TextEditingController(text: widget.device?.layout ?? '');
  var _use = true;
  var _saving = false;
  DeviceProblem? _problem;
  String? _formError;

  bool get _editing => widget.device != null;

  @override
  void dispose() {
    _name.dispose();
    _layout.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final edited = PracticeDevice(
      id: widget.device?.id ?? randomId(),
      name: _name.text,
      layout: _layout.text,
    );
    final devices = ref.read(workspaceProvider).value?.devices ?? const [];
    final defaultName = ref.read(defaultDeviceNameProvider);
    final problem = deviceProblem(
      devices,
      edited,
      editing: _editing,
      defaultName: defaultName,
    );
    setState(() {
      _problem = problem;
      _formError = problem?.field == DeviceField.form
          ? errorText(l, problem!.error)
          : null;
    });
    if (problem != null || _saving) {
      return;
    }
    _saving = true;
    try {
      await ref
          .read(workspaceProvider.notifier)
          .saveDevice(edited, editing: _editing, defaultName: defaultName);
      if (!_editing && _use) {
        await ref.read(settingsProvider.notifier).setDeviceId(edited.id);
      }
      if (mounted) {
        Navigator.pop(context, edited.name.trim());
      }
    } on TypleError catch (e) {
      if (mounted) {
        setState(() => _formError = errorText(l, e));
      }
    } finally {
      _saving = false;
    }
  }

  Widget _field({
    required Key key,
    required TextEditingController controller,
    required String label,
    required bool optional,
    required String placeholder,
    required String help,
    required String? error,
  }) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(TypleRadius.md),
      borderSide: BorderSide(color: error == null ? c.input : c.destructive),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            children: [
              if (optional)
                TextSpan(
                  text: l.devicesDialogOptional,
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    color: c.mutedForeground,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          key: key,
          controller: controller,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: placeholder,
            isDense: true,
            filled: true,
            fillColor: c.card,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            border: border,
            enabledBorder: border,
            focusedBorder: border,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          error ?? help,
          style: TextStyle(
            fontSize: 12,
            color: error == null ? c.mutedForeground : c.destructive,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    String? fieldError(DeviceField field) =>
        _problem?.field == field ? errorText(l, _problem!.error) : null;
    return Dialog(
      backgroundColor: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TypleRadius.xl),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _editing ? l.devicesDialogEditTitle : l.devicesDialogAddTitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _editing
                    ? l.devicesDialogEditDescription
                    : l.devicesDialogAddDescription,
                style: TextStyle(fontSize: 14, color: c.mutedForeground),
              ),
              const SizedBox(height: 20),
              _field(
                key: const Key('device-name'),
                controller: _name,
                label: l.devicesDialogName,
                optional: false,
                placeholder: l.devicesDialogNamePlaceholder,
                help: l.devicesDialogNameHelp,
                error: fieldError(DeviceField.name),
              ),
              const SizedBox(height: 20),
              _field(
                key: const Key('device-layout'),
                controller: _layout,
                label: l.devicesDialogLayout,
                optional: true,
                placeholder: l.devicesDialogLayoutPlaceholder,
                help: l.devicesDialogLayoutHelp,
                error: fieldError(DeviceField.layout),
              ),
              if (!_editing) ...[
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.devicesDialogUse,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l.devicesDialogUseHelp,
                            style: TextStyle(
                              fontSize: 12,
                              color: c.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      key: const Key('device-use'),
                      value: _use,
                      onChanged: (v) => setState(() => _use = v),
                    ),
                  ],
                ),
              ],
              if (_formError != null) ...[
                const SizedBox(height: 16),
                Text(
                  _formError!,
                  key: const Key('device-form-error'),
                  style: TextStyle(fontSize: 13, color: c.destructive),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TypleButton(
                    variant: TypleButtonVariant.outline,
                    size: TypleButtonSize.lg,
                    onPressed: () => Navigator.pop(context),
                    child: Text(l.commonFormCancel),
                  ),
                  const SizedBox(width: 8),
                  TypleButton(
                    key: const Key('device-save'),
                    size: TypleButtonSize.lg,
                    onPressed: _save,
                    child: Text(_editing ? l.commonFormSave : l.commonFormAdd),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
