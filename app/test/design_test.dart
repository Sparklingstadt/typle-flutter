import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/theme.dart';
import 'package:typle/l10n/app_localizations.dart';
import 'package:typle/design/widgets/badge.dart';
import 'package:typle/design/widgets/callout.dart';
import 'package:typle/design/widgets/page_layout.dart';
import 'package:typle/design/widgets/status_message.dart';
import 'package:typle/design/widgets/typle_button.dart';

Widget _app(Widget child, {Brightness brightness = Brightness.light}) =>
    MaterialApp(
      theme: typleTheme(brightness),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    );

void main() {
  test('色はライトとダークで Swift の Palette と同じ', () {
    expect(TypleColors.light.background, const Color(0xFFFFFFFF));
    expect(TypleColors.dark.background, const Color(0xFF0A0A0A));
    expect(TypleColors.light.page, const Color(0xFFFAFAFA));
    expect(TypleColors.dark.card, const Color(0xFF171717));
    expect(
      TypleColors.dark.border,
      const Color(0xFFFFFFFF).withValues(alpha: 0.1),
    );
    expect(
      TypleColors.dark.input,
      const Color(0xFFFFFFFF).withValues(alpha: 0.15),
    );
    expect(TypleColors.light.border, const Color(0xFFE5E5E5));
    expect(TypleColors.light.destructive, const Color(0xFFE7000B));
    expect(TypleColors.dark.destructive, const Color(0xFFFF6467));
    expect(TypleColors.light.trend, const Color(0xFF2A78D6));
    expect(TypleColors.dark.amberBorder, const Color(0xFF7B3306));
  });

  test('角丸は Swift の Radius と同じ', () {
    expect(TypleRadius.sm, 6);
    expect(TypleRadius.md, 8);
    expect(TypleRadius.lg, 10);
    expect(TypleRadius.xl, 14);
  });

  testWidgets('TypleColors.of はテーマの明暗に従う', (tester) async {
    late TypleColors light;
    late TypleColors dark;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (c) {
            light = TypleColors.of(c);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (c) {
            dark = TypleColors.of(c);
            return const SizedBox();
          },
        ),
        brightness: Brightness.dark,
      ),
    );
    await tester.pumpAndSettle();
    expect(light.background, const Color(0xFFFFFFFF));
    expect(dark.background, const Color(0xFF0A0A0A));
  });

  testWidgets('StatusMessage の error はエラーの色で文言を出す', (tester) async {
    await tester.pumpWidget(_app(const StatusMessage.error('保存できません')));
    final text = tester.widget<Text>(find.text('保存できません'));
    expect(text.style?.color, TypleColors.light.destructive);
    expect(find.byIcon(Icons.warning_amber_outlined), findsOneWidget);
  });

  testWidgets('StatusMessage の success は成功の色', (tester) async {
    await tester.pumpWidget(
      _app(const StatusMessage.success('削除しました'), brightness: Brightness.dark),
    );
    final text = tester.widget<Text>(find.text('削除しました'));
    expect(text.style?.color, TypleColors.dark.success);
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
  });

  testWidgets('TypleButton は押せて、無効だと押せない', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(TypleButton(onPressed: () => taps++, child: const Text('追加'))),
    );
    await tester.tap(find.text('追加'));
    expect(taps, 1);
    await tester.pumpWidget(
      _app(const TypleButton(onPressed: null, child: Text('追加'))),
    );
    await tester.tap(find.text('追加'), warnIfMissed: false);
    expect(taps, 1);
  });

  testWidgets('TypleButton の高さは sm 32・regular 36・lg 40', (tester) async {
    for (final (size, h) in [
      (TypleButtonSize.sm, 32.0),
      (TypleButtonSize.regular, 36.0),
      (TypleButtonSize.lg, 40.0),
    ]) {
      await tester.pumpWidget(
        _app(
          Center(
            child: TypleButton(
              size: size,
              onPressed: () {},
              child: const Text('x'),
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(TypleButton)).height, h);
    }
  });

  testWidgets('TyplePage は見出し・説明・本文を出す', (tester) async {
    await tester.pumpWidget(
      _app(
        const TyplePage(
          title: '単語リスト',
          description: '一覧',
          children: [Text('本文')],
        ),
      ),
    );
    expect(find.text('単語リスト'), findsOneWidget);
    expect(find.text('一覧'), findsOneWidget);
    expect(find.text('本文'), findsOneWidget);
  });

  testWidgets('部品の表示: CountBadge・RankBadge・Callout', (tester) async {
    await tester.pumpWidget(
      _app(
        const Column(
          children: [
            CountBadge('3 / 100'),
            RankBadge(1),
            Callout(tone: CalloutTone.warning, child: Text('注意')),
          ],
        ),
      ),
    );
    expect(find.text('3 / 100'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('注意'), findsOneWidget);
  });

  testWidgets('Kbd は中身の幅に縮み、Wrap や Column の中でも親の幅に広がらない', (tester) async {
    await tester.pumpWidget(
      _app(
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(children: [Kbd('Tab', key: Key('in-wrap'))]),
            Kbd('⌘/Ctrl+Enter', key: Key('in-column')),
            Row(children: [Kbd('Esc', key: Key('in-row'))]),
          ],
        ),
      ),
    );
    final parent = tester.getSize(find.byType(Scaffold)).width;
    for (final k in ['in-wrap', 'in-column', 'in-row']) {
      final size = tester.getSize(find.byKey(Key(k)));
      expect(size.width, lessThan(parent / 4), reason: k);
      expect(size.height, greaterThanOrEqualTo(20), reason: k);
    }
    expect(
      tester.getSize(find.byKey(const Key('in-column'))).width,
      greaterThan(tester.getSize(find.byKey(const Key('in-wrap'))).width),
    );
  });
}
