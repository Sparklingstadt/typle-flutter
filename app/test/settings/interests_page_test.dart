import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typle/design/widgets/dashed_box.dart';
import 'package:typle/design/widgets/toast.dart';
import 'package:typle/design/widgets/typle_button.dart';
import 'package:typle/state/providers.dart';
import 'package:typle_core/typle_core.dart';

import '../lists/harness.dart';

const _vim = 'pack-vim';
const _vim2 = 'pack-vim-beginner';
const _vimInterests = ['programming', 'programming/vim'];

Library _following(List<String> catalogIds) {
  var library = Library.empty;
  for (final id in catalogIds) {
    library = followPack(library, catalogId: id, newId: () => 'followed-$id');
  }
  return library;
}

Future<void> _open(
  WidgetTester tester, {
  Library? library,
  List<String>? interests,
  double width = 1400,
  double height = 1200,
  Object? failNextWriteWith,
}) => pumpLists(
  tester,
  library: library ?? Library.empty,
  interests: interests,
  path: '/interests',
  width: width,
  height: height,
  failNextWriteWith: failNextWriteWith,
);

Future<void> _tap(WidgetTester tester, String key) async {
  final f = find.byKey(Key(key));
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

List<String> get _interests =>
    container.read(workspaceProvider).value!.interests;

bool _isFollowed(String catalogId) => container
    .read(workspaceProvider)
    .value!
    .packs
    .any((p) => p.isFollowed && p.origin?.catalogId == catalogId);

bool _switchOn(WidgetTester tester, String catalogId) => tester
    .widget<Switch>(find.byKey(Key('interests-pack-switch-$catalogId')))
    .value;

VoidCallback? _pressed(WidgetTester tester, String key) =>
    tester.widget<TypleButton>(find.byKey(Key(key))).onPressed;

Future<void> _confirm(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(
      of: find.byKey(const Key('delete-confirm')),
      matching: find.text(label),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('関心', () {
    testWidgets('仮の画面ではなく、関心の画面が開く', (tester) async {
      await _open(tester, interests: const []);
      expect(find.byKey(const Key('page-interests')), findsOneWidget);
      expect(find.text('関心'), findsWidgets);
      expect(find.byKey(const Key('interest-chip-language')), findsOneWidget);
      expect(
        find.byKey(const Key('interest-chip-programming')),
        findsOneWidget,
      );
    });

    testWidgets('押すとすぐ保存する', (tester) async {
      await _open(tester, interests: const []);
      await _tap(tester, 'interest-chip-language');
      expect(_interests, ['language']);
      await _tap(tester, 'interest-chip-language/en');
      expect(_interests, ['language', 'language/en']);
      await _tap(tester, 'interest-chip-language/en');
      expect(_interests, ['language']);
    });

    testWidgets('子は親を選んでいるときだけ出る（選べる）', (tester) async {
      await _open(tester, interests: const []);
      expect(find.byKey(const Key('interest-chip-language/en')), findsNothing);
      await _tap(tester, 'interest-chip-language');
      expect(
        find.byKey(const Key('interest-chip-language/en')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('語学の関心'), findsOneWidget);
      expect(
        find.byKey(const Key('interest-chip-programming/vim')),
        findsNothing,
      );
    });

    testWidgets('親を外すと子も外れる', (tester) async {
      await _open(
        tester,
        interests: const ['language', 'language/en', 'programming'],
      );
      await _tap(tester, 'interest-chip-language');
      expect(_interests, ['programming']);
      expect(find.byKey(const Key('interest-chip-language/en')), findsNothing);
    });

    testWidgets('保存に失敗したら、前の関心のまま理由を出す', (tester) async {
      await _open(
        tester,
        interests: const [],
        failNextWriteWith: const TypleError('localWriteFailed'),
      );
      await _tap(tester, 'interest-chip-language');
      expect(_interests, isEmpty);
      expect(find.byKey(const Key('interests-error')), findsOneWidget);
      await _tap(tester, 'interest-chip-language');
      expect(_interests, ['language']);
      expect(find.byKey(const Key('interests-error')), findsNothing);
    });
  });

  group('合う公式パック', () {
    testWidgets('関心が空なら案内だけで、下のバーは出ない', (tester) async {
      await _open(tester, interests: const []);
      expect(find.text('関心を選ぶと、合う公式パックがここに並びます。'), findsOneWidget);
      expect(find.byKey(const Key('interests-add')), findsNothing);
    });

    testWidgets('合うパックがなければ案内を出す', (tester) async {
      await _open(tester, interests: const ['unknown-interest']);
      expect(find.text('選んだ関心に合う公式パックはありません。'), findsOneWidget);
    });

    testWidgets('合うパックだけに、フォローしているかのスイッチが付く', (tester) async {
      await _open(
        tester,
        library: _following([_vim]),
        interests: _vimInterests,
      );
      expect(find.byKey(const Key('interests-pack-$_vim')), findsOneWidget);
      expect(find.byKey(const Key('interests-pack-$_vim2')), findsOneWidget);
      expect(
        find.byKey(const Key('interests-pack-pack-go-syntax-beginner')),
        findsNothing,
      );
      expect(_switchOn(tester, _vim), isTrue);
      expect(_switchOn(tester, _vim2), isFalse);
      // 何も動かしていなければ「追加」は押せない。
      expect(_pressed(tester, 'interests-add'), isNull);
    });

    testWidgets('スイッチを入れて「追加」でフォローする（確かめなし）', (tester) async {
      await _open(tester, interests: _vimInterests);
      await _tap(tester, 'interests-pack-switch-$_vim2');
      expect(_switchOn(tester, _vim2), isTrue);
      expect(_isFollowed(_vim2), isFalse);
      await _tap(tester, 'interests-add');
      expect(find.byKey(const Key('delete-confirm')), findsNothing);
      expect(_isFollowed(_vim2), isTrue);
      expect(_isFollowed(_vim), isFalse);
      expect(container.read(toastProvider)?.text, '1個のパックをフォローしました。');
      expect(_switchOn(tester, _vim2), isTrue);
      expect(_pressed(tester, 'interests-add'), isNull);
      await tester.pump(ToastNotifier.duration);
    });

    testWidgets('スイッチを切って「追加」は、確かめてからフォローを解除する', (tester) async {
      await _open(
        tester,
        library: _following([_vim]),
        interests: _vimInterests,
      );
      await _tap(tester, 'interests-pack-switch-$_vim');
      await _tap(tester, 'interests-add');
      expect(find.byKey(const Key('delete-confirm')), findsOneWidget);
      expect(find.text('フォローの解除を含みます'), findsOneWidget);
      expect(find.textContaining('「Vimコマンド」のフォローを解除します。'), findsOneWidget);
      // 取り消せば、そのまま。
      await tester.tap(find.text('キャンセル'));
      await tester.pumpAndSettle();
      expect(_isFollowed(_vim), isTrue);

      await _tap(tester, 'interests-add');
      await _confirm(tester, '追加');
      expect(_isFollowed(_vim), isFalse);
      expect(container.read(toastProvider)?.text, '1個のパックのフォローを解除しました。');
      expect(_switchOn(tester, _vim), isFalse);
      await tester.pump(ToastNotifier.duration);
    });

    testWidgets('すべて選択して「まとめてフォロー」「まとめて解除」', (tester) async {
      await _open(tester, interests: _vimInterests);
      expect(find.text('0個を選択中'), findsOneWidget);
      expect(_pressed(tester, 'interests-follow-selected'), isNull);
      expect(_pressed(tester, 'interests-unfollow-selected'), isNull);

      await _tap(tester, 'interests-select-all');
      expect(find.text('2個を選択中'), findsOneWidget);
      expect(_pressed(tester, 'interests-unfollow-selected'), isNull);
      await _tap(tester, 'interests-follow-selected');
      expect(find.byKey(const Key('delete-confirm')), findsNothing);
      expect(_isFollowed(_vim), isTrue);
      expect(_isFollowed(_vim2), isTrue);
      expect(container.read(toastProvider)?.text, '2個のパックをフォローしました。');
      // 行ったパックは選択から外れる。
      expect(find.text('0個を選択中'), findsOneWidget);

      await _tap(tester, 'interests-pack-check-$_vim');
      expect(find.text('1個を選択中'), findsOneWidget);
      expect(_pressed(tester, 'interests-follow-selected'), isNull);
      await _tap(tester, 'interests-unfollow-selected');
      expect(find.byKey(const Key('delete-confirm')), findsOneWidget);
      await _confirm(tester, 'まとめて解除');
      expect(_isFollowed(_vim), isFalse);
      expect(_isFollowed(_vim2), isTrue);
      await tester.pump(ToastNotifier.duration);
    });

    testWidgets('すべて選択をもう一度押すと、選択を外す', (tester) async {
      await _open(tester, interests: _vimInterests);
      await _tap(tester, 'interests-pack-check-$_vim');
      expect(find.text('1個を選択中'), findsOneWidget);
      // 一部だけのときは全部を選ぶ。
      await _tap(tester, 'interests-select-all');
      expect(find.text('2個を選択中'), findsOneWidget);
      await _tap(tester, 'interests-select-all');
      expect(find.text('0個を選択中'), findsOneWidget);
    });

    testWidgets('幅 375 でもはみ出さない', (tester) async {
      await _open(
        tester,
        library: _following([_vim]),
        interests: const [
          'language',
          'language/en',
          'programming',
          'programming/vim',
        ],
        width: 375,
        height: 812,
      );
      expect(tester.takeException(), isNull);
      await _tap(tester, 'interests-select-all');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('関心を保存していない（既定＝すべて）なら、すべての親が選ばれて子の欄が出て、下のバーも出る', (tester) async {
    await _open(tester);
    for (final option in interestOptions) {
      expect(
        find.byKey(Key('interest-children-${option.id}'), skipOffstage: false),
        findsOneWidget,
        reason: option.id,
      );
    }
    expect(find.byKey(const Key('interests-add')), findsOneWidget);
  });

  testWidgets('空の案内は破線の枠（Swift の dash: [4, 3]）', (tester) async {
    await _open(tester, interests: const []);
    final note = find.byKey(const Key('interests-note'));
    expect(tester.widget(note), isA<DashedBox>());
  });

  testWidgets('選ぶ欄とパックの欄のあいだは 32（Swift の VStack(spacing: 32)）', (tester) async {
    await _open(tester, interests: const ['unknown-interest']);
    final choose = tester.getBottomLeft(
      find.byKey(const Key('interests-choose')),
    );
    final packs = tester.getTopLeft(find.byKey(const Key('interests-packs')));
    expect(packs.dy - choose.dy, 32);
  });
}
