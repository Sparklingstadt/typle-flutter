import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/typle_colors.dart';
import 'package:typle/l10n/app_localizations.dart';
import 'package:typle/platform/handwriting_recognizer.dart';
import 'package:typle/practice/widgets/writing_canvas.dart';

class Log {
  final starts = <InkPoint>[];
  final updates = <InkPoint>[];
  var ends = 0;
}

Widget host(
  Log log, {
  Widget Function(Widget canvas)? wrap,
  bool error = false,
}) {
  final canvas = SizedBox(
    width: 300,
    height: 100,
    child: WritingCanvas(
      strokes: const [],
      onStrokeStart: log.starts.add,
      onStrokeUpdate: log.updates.add,
      onStrokeEnd: () => log.ends++,
      error: error,
      clock: () => 1234,
    ),
  );
  return MaterialApp(
    locale: const Locale('ja'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: wrap == null ? Center(child: canvas) : wrap(canvas)),
  );
}

void main() {
  testWidgets('なぞると開始 1 回・更新は動いた回数・終了 1 回', (tester) async {
    final log = Log();
    await tester.pumpWidget(host(log));
    final origin = tester.getTopLeft(find.byType(WritingCanvas));
    final g = await tester.startGesture(origin + const Offset(10, 20));
    await g.moveBy(const Offset(5, 0));
    await g.moveBy(const Offset(5, 5));
    await g.up();
    expect(log.starts, hasLength(1));
    expect(log.starts.single.x, 10);
    expect(log.starts.single.y, 20);
    expect(log.starts.single.t, 1234);
    expect(log.updates, hasLength(2));
    expect(log.updates.last.x, 20);
    expect(log.updates.last.y, 25);
    expect(log.ends, 1);
  });

  testWidgets('触って離しただけでも開始と終了が呼ばれる', (tester) async {
    final log = Log();
    await tester.pumpWidget(host(log));
    await tester.tapAt(tester.getCenter(find.byType(WritingCanvas)));
    expect(log.starts, hasLength(1));
    expect(log.ends, 1);
  });

  testWidgets('2 本目の指は、描いている間は無視する', (tester) async {
    final log = Log();
    await tester.pumpWidget(host(log));
    final origin = tester.getTopLeft(find.byType(WritingCanvas));
    final a = await tester.startGesture(
      origin + const Offset(10, 10),
      pointer: 1,
    );
    final b = await tester.startGesture(
      origin + const Offset(100, 10),
      pointer: 2,
    );
    await b.moveBy(const Offset(5, 5));
    await b.up();
    expect(log.starts, hasLength(1));
    expect(log.updates, isEmpty);
    expect(log.ends, 0);
    await a.up();
    expect(log.ends, 1);
  });

  testWidgets('書いている途中で欄が消えたら、終了を知らせる', (tester) async {
    final log = Log();
    await tester.pumpWidget(host(log));
    final g = await tester.startGesture(
      tester.getCenter(find.byType(WritingCanvas)),
    );
    expect(log.starts, hasLength(1));
    await tester.pumpWidget(host(log, wrap: (_) => const SizedBox()));
    expect(log.ends, 1);
    await g.up();
    expect(log.ends, 1);
  });

  testWidgets('マウスは主ボタンだけで書く（右ボタンでは書かない）', (tester) async {
    final log = Log();
    await tester.pumpWidget(host(log));
    final center = tester.getCenter(find.byType(WritingCanvas));
    final right = await tester.startGesture(
      center,
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await right.moveBy(const Offset(10, 0));
    await right.up();
    expect(log.starts, isEmpty);
    expect(log.ends, 0);
    final left = await tester.startGesture(
      center,
      kind: PointerDeviceKind.mouse,
    );
    await left.moveBy(const Offset(10, 0));
    await left.up();
    expect(log.starts, hasLength(1));
    expect(log.ends, 1);
  });

  testWidgets('キャンセルは終了として扱う', (tester) async {
    final log = Log();
    await tester.pumpWidget(host(log));
    final g = await tester.startGesture(
      tester.getCenter(find.byType(WritingCanvas)),
    );
    await g.cancel();
    expect(log.starts, hasLength(1));
    expect(log.ends, 1);
  });

  testWidgets('Semantics のラベルは practice.writing.canvasLabel', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(host(Log()));
    expect(find.bySemanticsLabel('手書きの欄'), findsOneWidget);
    handle.dispose();
  });

  Border borderOf(WidgetTester tester) {
    final box = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(WritingCanvas),
            matching: find.byType(DecoratedBox),
          ),
        )
        .firstWhere((b) => (b.decoration as BoxDecoration).border != null);
    return (box.decoration as BoxDecoration).border! as Border;
  }

  testWidgets('枠は線の上に描く（線が 2px の枠にかからない）', (tester) async {
    await tester.pumpWidget(host(Log()));
    final box = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(WritingCanvas),
            matching: find.byType(DecoratedBox),
          ),
        )
        .firstWhere((b) => (b.decoration as BoxDecoration).border != null);
    expect(box.position, DecorationPosition.foreground);
  });

  testWidgets('枠は 2px。error のときだけ destructive、ふだんは input', (tester) async {
    await tester.pumpWidget(host(Log(), error: true));
    final ctx = tester.element(find.byType(WritingCanvas));
    final colors = TypleColors.of(ctx);
    expect(borderOf(tester).top.width, 2);
    expect(borderOf(tester).top.color, colors.destructive);
    await tester.pumpWidget(host(Log()));
    expect(borderOf(tester).top.color, colors.input);
  });

  testWidgets('ListView の中で縦にドラッグしても、描くだけでリストは動かない', (tester) async {
    final log = Log();
    final controller = ScrollController();
    await tester.pumpWidget(
      host(
        log,
        wrap: (canvas) => ListView(
          controller: controller,
          children: [canvas, const SizedBox(height: 2000)],
        ),
      ),
    );
    final center = tester.getCenter(find.byType(WritingCanvas));
    final g = await tester.startGesture(center, kind: PointerDeviceKind.touch);
    await g.moveBy(const Offset(0, -40));
    await g.moveBy(const Offset(0, -40));
    await g.up();
    await tester.pumpAndSettle();
    expect(log.updates, isNotEmpty);
    expect(controller.offset, 0);
  });
}
