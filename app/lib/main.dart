import 'package:flutter/material.dart';
import 'package:typle_core/typle_core.dart';

import 'practice/practice_field.dart';
import 'practice/practice_keyboard.dart';

void main() {
  runApp(const CheckApp());
}

/// 練習欄の確かめのための最小の画面。計画2で作り直す。
class CheckApp extends StatelessWidget {
  const CheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: CheckScreen());
  }
}

const _lists = <String, List<Word>>{
  '英語': [
    Word(display: 'apple', input: 'apple'),
    Word(display: 'banana', input: 'banana'),
    Word(display: 'cherry', input: 'cherry'),
  ],
  '日本語（日本語入力）': [
    Word(display: '漢字', input: '漢字'),
    Word(display: '日本語', input: '日本語'),
    Word(display: '練習', input: '練習'),
  ],
  'かな（ローマ字）': [
    Word(display: 'しんかんせん', input: 'しんかんせん'),
    Word(display: 'ちゃわん', input: 'ちゃわん'),
    Word(display: 'がっこう', input: 'がっこう'),
  ],
};

class CheckScreen extends StatefulWidget {
  const CheckScreen({super.key});

  @override
  State<CheckScreen> createState() => _CheckScreenState();
}

class _CheckScreenState extends State<CheckScreen> {
  String _listName = _lists.keys.first;
  TypingSession _session = const TypingSession();
  bool _composing = false;
  final _focus = FocusNode();

  List<Word> get _words => _lists[_listName]!;

  double get _now => DateTime.now().millisecondsSinceEpoch.toDouble();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _restart() {
    setState(() => _session = const TypingSession());
    _focus.requestFocus();
  }

  String _commit(String value) {
    setState(() => _session = typeInput(_session, _words, value, _now));
    return _session.input;
  }

  @override
  Widget build(BuildContext context) {
    final finished = _session.finishedAt != null;
    final word = finished ? null : _words[_session.index];
    final guide = word == null
        ? null
        : romajiGuide(
            word.input,
            position: _session.input.runes.length,
            typed: _session.romajiTyped,
            pending: _session.pendingKana,
          );
    return Scaffold(
      appBar: AppBar(title: const Text('練習欄の確かめ')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<String>(
              segments: [
                for (final name in _lists.keys)
                  ButtonSegment(value: name, label: Text(name)),
              ],
              selected: {_listName},
              onSelectionChanged: (selection) {
                setState(() {
                  _listName = selection.first;
                  _session = const TypingSession();
                });
                _focus.requestFocus();
              },
            ),
            const SizedBox(height: 24),
            Text(
              finished ? '終わり' : word!.display,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displaySmall,
            ),
            if (guide != null)
              Text(
                '${guide.typed} | ${guide.rest}',
                textAlign: TextAlign.center,
                key: const Key('guide'),
              ),
            const SizedBox(height: 16),
            PracticeField(
              judged: _session.input,
              focusNode: _focus,
              allowInputMethod: needsInputMethod(_words),
              onCommit: _commit,
              onEscape: _restart,
              onComposingChange: (composing) =>
                  setState(() => _composing = composing),
            ),
            const SizedBox(height: 16),
            Text(
              'index ${_session.index} / mistakes ${_session.mistakes} / '
              'attempts ${_session.attempts} / input "${_session.input}" / '
              'pending "${_session.pendingKana}"'
              '${_composing ? ' / 変換中' : ''}',
              key: const Key('status'),
            ),
            const SizedBox(height: 8),
            const Text('Esc でやり直し'),
          ],
        ),
      ),
    );
  }
}
