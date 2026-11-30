import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// 読み上げ（VoiceOver・TalkBack）のダブルタップと同じく、[finder] の読み上げのノードにタップの動作を送る。
/// ノードがタップの動作を持たなければ失敗する。`tester.ensureSemantics()` のあいだに呼ぶ。
Future<void> semanticTap(WidgetTester tester, Finder finder) async {
  final node = tester.getSemantics(finder);
  expect(
    node.getSemanticsData().hasAction(SemanticsAction.tap),
    isTrue,
    reason: '読み上げのノード「${node.label}」にタップの動作がない',
  );
  node.owner!.performAction(node.id, SemanticsAction.tap);
  await tester.pump();
}
