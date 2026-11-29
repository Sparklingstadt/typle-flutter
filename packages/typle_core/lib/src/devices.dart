import 'dates.dart';
import 'models.dart';
import 'support.dart';

// src/lib/devices.ts

const maxDevices = 100;
const maxDeviceName = 100;
const maxDeviceLayout = 200;

/// どのアカウントにも組み込みのデフォルト端末があり、別の端末を選ぶまでそれで練習する。
/// 登録した端末とは別に持ち、名前は読み手の言語でこの id から見せる。
const defaultDeviceId = 'default';

PracticeDevice defaultDevice({required String name}) =>
    PracticeDevice(id: defaultDeviceId, name: name, layout: '');

/// 保存された選択が指す端末：未選択（""）なら null、まだ選んでいない（null）か選んだ端末が消えていれば組み込みの端末。
PracticeDevice? chosenDevice(
  List<PracticeDevice> devices, {
  required String? id,
  required String defaultName,
}) {
  if (id == '') {
    return null;
  }
  for (final d in devices) {
    if (d.id == id) {
      return d;
    }
  }
  return defaultDevice(name: defaultName);
}

/// この端末 id の記録に、練習できる端末がまだあるか（消した端末でなく）。
bool deviceExists(List<PracticeDevice> devices, {required String id}) =>
    id == defaultDeviceId || devices.any((d) => d.id == id);

bool isDevice(PracticeDevice device) =>
    device.id.isNotEmpty &&
    device.id.length <= 100 &&
    jsTrim(device.name).isNotEmpty &&
    device.name.length <= maxDeviceName &&
    device.layout.length <= maxDeviceLayout;

List<PracticeDevice> decodeDevices(List<PracticeDevice> devices) {
  if (devices.length > maxDevices ||
      !devices.every(isDevice) ||
      devices.any((d) => d.id == defaultDeviceId) ||
      {for (final d in devices) d.id}.length != devices.length) {
    throw const TypleError('deviceDataInvalid');
  }
  return [
    for (final d in devices)
      PracticeDevice(id: d.id, name: jsTrim(d.name), layout: jsTrim(d.layout)),
  ];
}

enum DeviceField { name, layout, form }

class DeviceProblem {
  final DeviceField field;
  final TypleError error;

  const DeviceProblem({required this.field, required this.error});

  @override
  bool operator ==(Object other) =>
      other is DeviceProblem && other.field == field && other.error == error;

  @override
  int get hashCode => Object.hash(field, error);
}

/// 端末を保存できない理由を、直すべき項目で説明する。[defaultName] は読み手の言語での組み込み端末の名前で、
/// 登録する端末は使えない。
DeviceProblem? deviceProblem(
  List<PracticeDevice> devices,
  PracticeDevice device, {
  required bool editing,
  String defaultName = '',
}) {
  final name = jsTrim(device.name);
  if (name.isEmpty) {
    return const DeviceProblem(
      field: DeviceField.name,
      error: TypleError('deviceNameRequired'),
    );
  }
  if (device.name.length > maxDeviceName) {
    return DeviceProblem(
      field: DeviceField.name,
      error: TypleError('deviceNameTooLong', {'max': '$maxDeviceName'}),
    );
  }
  if (device.layout.length > maxDeviceLayout) {
    return DeviceProblem(
      field: DeviceField.layout,
      error: TypleError('deviceLayoutTooLong', {'max': '$maxDeviceLayout'}),
    );
  }
  if (editing && !devices.any((d) => d.id == device.id)) {
    return const DeviceProblem(
      field: DeviceField.form,
      error: TypleError('deviceDeleted'),
    );
  }
  for (final d in devices) {
    if (d.id != device.id && d.name.toLowerCase() == name.toLowerCase()) {
      return DeviceProblem(
        field: DeviceField.name,
        error: TypleError('deviceNameDuplicate', {'name': d.name}),
      );
    }
  }
  if (defaultName.isNotEmpty &&
      name.toLowerCase() == defaultName.toLowerCase()) {
    return DeviceProblem(
      field: DeviceField.name,
      error: TypleError('deviceNameDuplicate', {'name': defaultName}),
    );
  }
  if (!editing && devices.length >= maxDevices) {
    return DeviceProblem(
      field: DeviceField.form,
      error: TypleError('deviceLimit', {'max': '$maxDevices'}),
    );
  }
  return null;
}

List<PracticeDevice> saveDevice(
  List<PracticeDevice> devices,
  PracticeDevice device, {
  required bool editing,
  String defaultName = '',
}) {
  final problem = deviceProblem(
    devices,
    device,
    editing: editing,
    defaultName: defaultName,
  );
  if (problem != null) {
    throw problem.error;
  }
  final normalized = decodeDevices([device])[0];
  return decodeDevices(
    editing
        ? [for (final d in devices) d.id == device.id ? normalized : d]
        : [...devices, normalized],
  );
}

class DeviceUsage {
  final int count;
  final String lastUsed;

  const DeviceUsage({required this.count, required this.lastUsed});

  @override
  bool operator ==(Object other) =>
      other is DeviceUsage &&
      other.count == count &&
      other.lastUsed == lastUsed;

  @override
  int get hashCode => Object.hash(count, lastUsed);
}

/// 記録は端末の写しを持つので、名前を変えても id で結びつく。
Map<String, DeviceUsage> deviceUsage(List<WordList> lists) {
  final usage = <String, DeviceUsage>{};
  for (final list in lists) {
    for (final record in list.records) {
      final device = record.device;
      if (device == null) {
        continue;
      }
      final current = usage[device.id];
      usage[device.id] = current == null
          ? DeviceUsage(count: 1, lastUsed: record.date)
          : DeviceUsage(
              count: current.count + 1,
              lastUsed: timeOf(record.date) > timeOf(current.lastUsed)
                  ? record.date
                  : current.lastUsed,
            );
    }
  }
  return usage;
}
