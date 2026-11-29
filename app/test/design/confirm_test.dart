import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/widgets/confirm.dart';
import 'package:typle/l10n/app_localizations.dart';

// 計画7 最終レビュー（rest）M2：onConfirm がどんな失敗を投げても、確かめは止まらず、閉じられる。
void main() {
  testWidgets('onConfirm が TypleError でない例外を投げても、理由を出してボタンを戻す', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ja'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDeleteConfirm(
              context,
              title: 'T',
              description: 'D',
              confirmLabel: 'OK',
              onConfirm: () async => throw StateError('broken'),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('保存に失敗しました。もう一度お試しください。'), findsOneWidget);
    await tester.tap(find.text('キャンセル'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('delete-confirm')), findsNothing);
  });
}
