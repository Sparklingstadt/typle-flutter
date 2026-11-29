import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/state/providers.dart';
import 'package:typle_core/typle_core.dart';

import '../lists/harness.dart';

const _mac = PracticeDevice(id: 'd1', name: 'Mac', layout: 'JIS');
const _pad = PracticeDevice(id: 'd2', name: 'Pad', layout: '');

List<WordList> _usedLists() {
  final now = isoString(DateTime.now().toUtc());
  return [
    makeList(
      'a',
      'Alpha',
      ['one'],
      records: [
        StoredRecord(id: 'r1', time: 5, date: now, device: _mac),
        StoredRecord(id: 'r2', time: 6, date: now, device: _mac),
      ],
    ),
  ];
}

Future<void> _open(
  WidgetTester tester, {
  List<PracticeDevice> devices = const [_mac, _pad],
  List<WordList>? lists,
  Map<String, Object> prefs = const {'typle-r:language': 'ja'},
  Object? failNextWriteWith,
}) => pumpLists(
  tester,
  lists: lists ?? _usedLists(),
  devices: devices,
  prefs: prefs,
  failNextWriteWith: failNextWriteWith,
  path: '/devices',
);

Finder _inUse(String id) => find.descendant(
  of: find.byKey(Key('device-row-$id')),
  matching: find.text('使用中'),
);

String? get _deviceId => container.read(settingsProvider).deviceId;

void main() {
  testWidgets('既定の端末と登録した端末が使用回数つきで並ぶ', (tester) async {
    await _open(tester);
    expect(find.byKey(const Key('page-devices')), findsOneWidget);
    expect(find.text('登録済みの端末'), findsOneWidget);
    expect(find.text('2台'), findsOneWidget);
    expect(find.text('デフォルト'), findsWidgets);
    expect(find.text('Mac'), findsOneWidget);
    expect(find.text('JIS'), findsOneWidget);
    expect(find.text('練習 2回 · 最終 今日'), findsOneWidget);
    expect(find.text('まだ練習していません'), findsNWidgets(2));
  });

  testWidgets('端末を選ぶと設定が変わり、使用中の印が付く', (tester) async {
    await _open(tester);
    // まだ選んでいないときは既定の端末を使う。
    expect(_inUse('default'), findsOneWidget);
    await tester.tap(find.byKey(const Key('device-row-d1')));
    await tester.pumpAndSettle();
    expect(_deviceId, 'd1');
    expect(container.read(chosenDeviceProvider)?.id, 'd1');
    expect(find.text('使用中'), findsOneWidget);
    expect(_inUse('d1'), findsOneWidget);
  });

  testWidgets('「変更」のメニューから端末を選べ、未選択にもできる', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('device-change')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pad').last);
    await tester.pumpAndSettle();
    expect(_deviceId, 'd2');
    await tester.tap(find.byKey(const Key('device-change')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('未選択（端末を記録しない）'));
    await tester.pumpAndSettle();
    expect(_deviceId, '');
    expect(container.read(chosenDeviceProvider), isNull);
  });

  testWidgets('端末を追加すると、使うにしておけばその端末に切り替わる', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('device-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('device-name')), '  HHKB ');
    await tester.enterText(find.byKey(const Key('device-layout')), 'US');
    await tester.tap(find.byKey(const Key('device-save')));
    await tester.pumpAndSettle();
    final saved = container.read(workspaceProvider).value!.devices;
    expect(saved.map((d) => d.name), contains('HHKB'));
    expect(saved.last.layout, 'US');
    expect(_deviceId, saved.last.id);
    expect(find.text('端末「HHKB」を追加しました。'), findsOneWidget);
    expect(find.byKey(const Key('device-name')), findsNothing);
  });

  testWidgets('使うを外して追加すると、選んでいる端末は変わらない', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('device-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('device-name')), 'HHKB');
    await tester.tap(find.byKey(const Key('device-use')));
    await tester.tap(find.byKey(const Key('device-save')));
    await tester.pumpAndSettle();
    expect(_deviceId, isNull);
    expect(container.read(workspaceProvider).value!.devices, hasLength(3));
  });

  testWidgets('名前が空なら保存できず、理由が出る', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('device-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('device-save')));
    await tester.pumpAndSettle();
    expect(find.text('端末名を入力してください。'), findsOneWidget);
    expect(find.byKey(const Key('device-name')), findsOneWidget);
    expect(container.read(workspaceProvider).value!.devices, hasLength(2));
  });

  testWidgets('同じ名前は保存できない', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('device-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('device-name')), 'Mac');
    await tester.tap(find.byKey(const Key('device-save')));
    await tester.pumpAndSettle();
    expect(find.textContaining('すでに登録されています'), findsOneWidget);
  });

  testWidgets('編集では名前と配列が入っていて、保存すると変わる', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('device-edit-d1')));
    await tester.pumpAndSettle();
    expect(find.text('端末を編集'), findsOneWidget);
    expect(find.byKey(const Key('device-use')), findsNothing);
    final name = tester.widget<TextField>(find.byKey(const Key('device-name')));
    expect(name.controller!.text, 'Mac');
    await tester.enterText(find.byKey(const Key('device-name')), 'Mac mini');
    await tester.tap(find.byKey(const Key('device-save')));
    await tester.pumpAndSettle();
    final saved = container.read(workspaceProvider).value!.devices;
    expect(saved.first.name, 'Mac mini');
    expect(saved.first.id, 'd1');
    expect(find.text('端末「Mac mini」を保存しました。'), findsOneWidget);
  });

  testWidgets('保存に失敗すると、ダイアログに理由が出て閉じない', (tester) async {
    await _open(
      tester,
      failNextWriteWith: const TypleError('localWriteFailed'),
    );
    await tester.tap(find.byKey(const Key('device-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('device-name')), 'HHKB');
    await tester.tap(find.byKey(const Key('device-save')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('device-name')), findsOneWidget);
    expect(find.byKey(const Key('device-form-error')), findsOneWidget);
    expect(container.read(workspaceProvider).value!.devices, hasLength(2));
  });

  testWidgets('削除は確認してから。記録が残る回数も伝える', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('device-delete-d1')));
    await tester.pumpAndSettle();
    expect(find.text('端末「Mac」を削除しますか？'), findsOneWidget);
    expect(find.textContaining('2回分の記録は削除されず'), findsOneWidget);
    await tester.tap(find.text('キャンセル'));
    await tester.pumpAndSettle();
    expect(container.read(workspaceProvider).value!.devices, hasLength(2));

    await tester.tap(find.byKey(const Key('device-delete-d2')));
    await tester.pumpAndSettle();
    expect(find.textContaining('この端末で練習した記録はありません。'), findsOneWidget);
    await tester.tap(find.text('削除する'));
    await tester.pumpAndSettle();
    expect(container.read(workspaceProvider).value!.devices.map((d) => d.id), [
      'd1',
    ]);
    expect(find.text('端末「Pad」を削除しました。'), findsOneWidget);
  });

  testWidgets('登録した端末がないと、案内と追加の入口が出る', (tester) async {
    await _open(tester, devices: const [], lists: const []);
    expect(find.text('端末はまだ登録されていません'), findsOneWidget);
    await tester.tap(find.byKey(const Key('device-add-empty')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('device-name')), findsOneWidget);
  });

  testWidgets('「練習する」で練習の画面へ行く', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('device-practice')));
    await tester.pumpAndSettle();
    expect(location, '/practice');
  });

  testWidgets('選んでいた端末が消えても、設定はそのまま既定に戻る', (tester) async {
    await _open(
      tester,
      prefs: {'typle-r:language': 'ja', 'typle-r:device:flutter:local': 'd2'},
    );
    expect(_inUse('d2'), findsOneWidget);
    await tester.tap(find.byKey(const Key('device-delete-d2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('削除する'));
    await tester.pumpAndSettle();
    expect(_deviceId, 'd2');
    expect(container.read(chosenDeviceProvider)?.id, defaultDeviceId);
  });
}
