import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/theme.dart';
import 'package:typle/design/widgets/segmented.dart';

enum _Size { small, large }

Widget _app(_Size selected, ValueChanged<_Size> onChanged) => MaterialApp(
  theme: typleTheme(Brightness.light),
  home: Scaffold(
    body: Segmented<_Size>(
      values: _Size.values,
      selected: selected,
      onChanged: onChanged,
      label: (v) => v == _Size.small ? '小' : '大',
      semanticLabel: 'サイズ',
    ),
  ),
);

void main() {
  testWidgets('label の文字を出し、押すと onChanged に値が渡る', (tester) async {
    _Size? picked;
    await tester.pumpWidget(_app(_Size.large, (v) => picked = v));
    expect(find.text('小'), findsOneWidget);
    expect(find.text('大'), findsOneWidget);
    await tester.tap(find.text('小'));
    expect(picked, _Size.small);
  });

  testWidgets('選ばれた項目だけ Semantics の selected が true', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(_Size.large, (_) {}));
    expect(
      tester.getSemantics(find.text('大')),
      isSemantics(label: '大', isSelected: true),
    );
    expect(
      tester.getSemantics(find.text('小')),
      isSemantics(label: '小', isSelected: false),
    );
    handle.dispose();
  });
}
