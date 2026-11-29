import 'package:test/test.dart';
import 'package:typle_core/typle_core.dart';

void main() {
  test('testDeviceProblems', () {
    const devices = [PracticeDevice(id: 'a', name: 'HHKB')];
    expect(
      deviceProblem(
        devices,
        const PracticeDevice(id: 'b', name: ' '),
        editing: false,
      )?.error.key,
      'deviceNameRequired',
    );
    expect(
      deviceProblem(
        devices,
        const PracticeDevice(id: 'b', name: 'hhkb'),
        editing: false,
      )?.error,
      const TypleError('deviceNameDuplicate', {'name': 'HHKB'}),
    );
    expect(
      deviceProblem(
        devices,
        const PracticeDevice(id: 'b', name: 'デフォルト'),
        editing: false,
        defaultName: 'デフォルト',
      )?.field,
      DeviceField.name,
    );
    expect(
      deviceProblem(
        devices,
        const PracticeDevice(id: 'z', name: 'X'),
        editing: true,
      )?.error.key,
      'deviceDeleted',
    );
    expect(
      saveDevice(
        devices,
        const PracticeDevice(id: 'b', name: ' iPad ', layout: ' JIS '),
        editing: false,
      ).last,
      const PracticeDevice(id: 'b', name: 'iPad', layout: 'JIS'),
    );
    expect(chosenDevice(devices, id: '', defaultName: 'D'), isNull);
    expect(
      chosenDevice(devices, id: null, defaultName: 'D')?.id,
      defaultDeviceId,
    );
    expect(
      chosenDevice(devices, id: 'gone', defaultName: 'D')?.id,
      defaultDeviceId,
    );
    expect(chosenDevice(devices, id: 'a', defaultName: 'D')?.name, 'HHKB');
  });

  test('長さ・上限・保存のエラー', () {
    const devices = [PracticeDevice(id: 'a', name: 'HHKB')];
    expect(
      deviceProblem(
        devices,
        PracticeDevice(id: 'b', name: 'x' * 101),
        editing: false,
      )?.error,
      const TypleError('deviceNameTooLong', {'max': '100'}),
    );
    expect(
      deviceProblem(
        devices,
        PracticeDevice(id: 'b', name: 'x', layout: 'y' * 201),
        editing: false,
      )?.field,
      DeviceField.layout,
    );
    final full = [
      for (var i = 0; i < 100; i++) PracticeDevice(id: 'd$i', name: 'n$i'),
    ];
    expect(
      deviceProblem(
        full,
        const PracticeDevice(id: 'new', name: 'z'),
        editing: false,
      )?.error,
      const TypleError('deviceLimit', {'max': '100'}),
    );
    expect(
      () => saveDevice(
        devices,
        const PracticeDevice(id: 'b', name: ' '),
        editing: false,
      ),
      throwsA(isA<TypleError>()),
    );
    expect(
      () => decodeDevices(const [PracticeDevice(id: 'default', name: 'x')]),
      throwsA(const TypleError('deviceDataInvalid')),
    );
    expect(
      () => decodeDevices(const [
        PracticeDevice(id: 'a', name: 'x'),
        PracticeDevice(id: 'a', name: 'y'),
      ]),
      throwsA(const TypleError('deviceDataInvalid')),
    );
    expect(
      saveDevice(
        devices,
        const PracticeDevice(id: 'a', name: ' Renamed '),
        editing: true,
      ),
      [const PracticeDevice(id: 'a', name: 'Renamed')],
    );
    expect(deviceExists(devices, id: 'a'), isTrue);
    expect(deviceExists(devices, id: defaultDeviceId), isTrue);
    expect(deviceExists(devices, id: 'gone'), isFalse);
  });

  test('deviceUsage は id ごとに数え、いちばん新しい日付を持つ', () {
    const d = PracticeDevice(id: 'd', name: 'iPad');
    const list = WordList(
      id: 'l',
      name: 'L',
      words: [Word(display: 'a', input: 'a')],
      createdAt: 'x',
      records: [
        StoredRecord(time: 1, date: '2026-01-02T00:00:00.000Z', device: d),
        StoredRecord(time: 1, date: '2026-01-05T00:00:00.000Z', device: d),
        StoredRecord(time: 1, date: '2026-01-03T00:00:00.000Z', device: d),
        StoredRecord(time: 1, date: '2026-01-09T00:00:00.000Z'),
      ],
    );
    expect(deviceUsage([list]), {
      'd': const DeviceUsage(count: 3, lastUsed: '2026-01-05T00:00:00.000Z'),
    });
  });
}
