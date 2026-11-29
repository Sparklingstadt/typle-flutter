import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/theme.dart';
import 'package:typle/design/widgets/trend_chart.dart';
import 'package:typle_core/typle_core.dart';

const _scale = Scale(domain: (0.0, 10.0), ticks: [0.0, 5.0, 10.0], decimals: 1);

Widget _app(List<TrendPoint> points) => MaterialApp(
  theme: typleTheme(Brightness.light),
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: 320,
        child: TrendChart(
          points: points,
          scale: _scale,
          format: (v) => '<${v.toStringAsFixed(1)}>',
        ),
      ),
    ),
  ),
);

List<TrendPoint> _points(int n) => [
  for (var i = 0; i < n; i++)
    TrendPoint(
      date: '2026-11-${(i + 1).toString().padLeft(2, '0')}',
      value: i % 10 + 0.5,
    ),
];

void main() {
  for (final n in [0, 1, 20]) {
    testWidgets('点が $n 個でも例外にならない', (tester) async {
      await tester.pumpWidget(_app(_points(n)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(TrendChart), findsOneWidget);
    });
  }

  testWidgets('目盛りの文字が format で出る', (tester) async {
    await tester.pumpWidget(_app(_points(5)));
    await tester.pumpAndSettle();
    expect(find.text('<0.0>'), findsOneWidget);
    expect(find.text('<5.0>'), findsOneWidget);
    expect(find.text('<10.0>'), findsOneWidget);
  });

  testWidgets('最初と最後の日付を月/日で出す', (tester) async {
    await tester.pumpWidget(_app(_points(5)));
    await tester.pumpAndSettle();
    expect(find.text('11/1'), findsOneWidget);
    expect(find.text('11/5'), findsOneWidget);
  });

  testWidgets('...Z の時刻は端末のタイムゾーンの日、スラッシュ形式も読む', (tester) async {
    await tester.pumpWidget(
      _app(const [
        TrendPoint(date: '2026-11-29T20:00:00.000Z', value: 1),
        TrendPoint(date: '2026/11/3', value: 2),
      ]),
    );
    await tester.pumpAndSettle();
    final local = DateTime.parse('2026-11-29T20:00:00.000Z').toLocal();
    expect(find.text('${local.month}/${local.day}'), findsOneWidget);
    expect(find.text('11/3'), findsOneWidget);
  });
}
