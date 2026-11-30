import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/widgets/toast.dart';
import 'package:typle/l10n/app_localizations.dart';

late ProviderContainer container;
final announced = <String>[];

Future<void> pumpHost(WidgetTester tester) async {
  announced.clear();
  tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
    SystemChannels.accessibility,
    (message) async {
      if (message is Map && message['type'] == 'announce') {
        announced.add((message['data'] as Map)['message'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger
        .setMockDecodedMessageHandler<dynamic>(
          SystemChannels.accessibility,
          null,
        ),
  );
  container = ProviderContainer();
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ToastHost(child: SizedBox.expand())),
      ),
    ),
  );
}

void main() {
  testWidgets('出して 4 秒で消える', (tester) async {
    await pumpHost(tester);
    expect(find.byKey(const Key('toast')), findsNothing);
    container.read(toastProvider.notifier).show('保存しました');
    await tester.pump();
    expect(find.text('保存しました'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 3900));
    expect(find.text('保存しました'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('保存しました'), findsNothing);
    expect(container.read(toastProvider), isNull);
  });

  testWidgets('出たときに読み上げる', (tester) async {
    await pumpHost(tester);
    container.read(toastProvider.notifier).show('保存しました');
    await tester.pump();
    await tester.pump();
    expect(announced, ['保存しました']);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('新しいトーストは古いものを置き換え、時間も数え直す', (tester) async {
    await pumpHost(tester);
    final notifier = container.read(toastProvider.notifier);
    notifier.show('一つ目');
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    notifier.show('二つ目');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('一つ目'), findsNothing);
    expect(find.text('二つ目'), findsOneWidget);
    // 一つ目の 4 秒（出してから 1 秒後）を過ぎても、二つ目は残る。
    await tester.pump(const Duration(seconds: 1, milliseconds: 600));
    expect(find.text('二つ目'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2, milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('二つ目'), findsNothing);
    expect(announced, ['一つ目', '二つ目']);
  });

  testWidgets('押すと消える', (tester) async {
    await pumpHost(tester);
    container.read(toastProvider.notifier).show('保存しました');
    await tester.pump();
    await tester.tap(find.byKey(const Key('toast')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('保存しました'), findsNothing);
  });

  test('置き換えられたあとの古いトーストの dismiss は無視する', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final notifier = c.read(toastProvider.notifier);
    notifier.show('一つ目');
    final first = c.read(toastProvider)!;
    notifier.show('二つ目');
    notifier.dismiss(first);
    expect(c.read(toastProvider)?.text, '二つ目');
  });

  testWidgets('捨てると時計も止まる（Timer を残さない）', (tester) async {
    final c = ProviderContainer();
    c.read(toastProvider.notifier).show('保存しました');
    c.dispose();
    // ここで Timer が残っていれば、テストの終わりに「Timer is still pending」で落ちる。
  });
}
