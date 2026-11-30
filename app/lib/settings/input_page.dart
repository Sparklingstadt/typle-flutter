import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/key_cap.dart';
import '../design/widgets/page_layout.dart';
import '../design/widgets/settings_card.dart';
import '../l10n/app_localizations.dart';
import '../state/providers.dart';
import '../state/save_setting.dart';

/// 入力（Swift 版の `InputSettingsView`）：練習が打った文字をどう照らすかの 2 つのスイッチと、簡易入力・ローマ字入力の対応表。
/// スイッチは練習中でも次の 1 キーから効く（`typingOptionsProvider`）。
class InputPage extends ConsumerWidget {
  const InputPage({super.key});

  /// 記号付きのラテン文字（パックが扱う言語の分）。基底のない ł・ø・đ と、基底が自分自身の ı は入れない。
  static const _markedLetters =
      'àáâãäåāăąǎçćĉċčďèéêëēĕėęěĝğġģĥìíîïĩīĭįıĵķĺļľńņňñòóôõöōŏőǒŕŗřśŝşšșţťțùúûüũūŭůűųǔŵýÿŷźżž';

  /// `cyrillicLatin` の順（Web 版の Object.entries）。
  static const _cyrillicOrder = 'абвгдеёжзийклмнопрстуфхцчшщъыьэюя';

  /// 基底ごとにまとめた記号付きの文字。基底の順に並べる。
  static List<({String base, List<String> letters})> _markedGroups() {
    final groups = <String, List<String>>{};
    for (final char in codePoints(_markedLetters)) {
      final base = latinBase(char);
      if (base == null || base == char) {
        continue;
      }
      groups.putIfAbsent(base, () => []).add(char);
    }
    final bases = groups.keys.toList()..sort();
    return [for (final b in bases) (base: b, letters: groups[b]!)];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    void save(Future<void> Function(SettingsNotifier s) change) =>
        saveSetting(ref, l, change);
    return TyplePage(
      key: const Key('page-input'),
      title: l.inputTitle,
      description: l.inputDescription,
      trailing: null,
      maxWidth: 832,
      children: [
        _Setting(
          icon: Icons.text_fields,
          heading: l.inputSimpleSpecialHeading,
          description: l.inputSimpleSpecialDescription,
          switchKey: const Key('input-simple-special'),
          label: l.inputSimpleSpecialLabel,
          hint: l.inputSimpleSpecialHint,
          note: l.inputNote,
          value: settings.simpleSpecialInput,
          onChanged: (v) => save((s) => s.setSimpleSpecialInput(v)),
        ),
        _Setting(
          icon: Icons.abc,
          heading: l.inputIgnoreCaseHeading,
          description: l.inputIgnoreCaseDescription,
          switchKey: const Key('input-ignore-case'),
          label: l.inputIgnoreCaseLabel,
          hint: l.inputIgnoreCaseHint,
          note: l.inputNote,
          value: settings.ignoreCase,
          onChanged: (v) => save((s) => s.setIgnoreCase(v)),
        ),
        _SimpleTable(groups: _markedGroups()),
        _RomajiTable(),
      ],
    );
  }
}

/// スイッチのカード（Web 版の InputSettings）。
class _Setting extends StatelessWidget {
  const _Setting({
    required this.icon,
    required this.heading,
    required this.description,
    required this.switchKey,
    required this.label,
    required this.hint,
    required this.note,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String heading;
  final String description;
  final Key switchKey;
  final String label;
  final String hint;
  final String note;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return SettingsCard(
      icon: icon,
      title: heading,
      description: description,
      children: [
        Semantics(
          container: true,
          excludeSemantics: true,
          toggled: value,
          label: label,
          hint: hint,
          onTap: () => onChanged(!value),
          child: InkWell(
            key: switchKey,
            borderRadius: BorderRadius.circular(TypleRadius.lg),
            onTap: () => onChanged(!value),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(TypleRadius.lg),
                border: Border.all(color: c.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hint,
                          style: TextStyle(
                            fontSize: 12,
                            color: c.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ExcludeSemantics(
                    child: IgnorePointer(
                      child: Switch(value: value, onChanged: onChanged),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Text(note, style: TextStyle(fontSize: 13, color: c.mutedForeground)),
      ],
    );
  }
}

class _Row {
  const _Row({
    required this.key,
    required this.letter,
    required this.keys,
    this.note,
  });

  final Key key;
  final String letter;
  final List<String> keys;
  final String? note;
}

/// 簡易入力の対応表：記号付きのラテン文字、そのほかの記号（ß・¿）、キリル文字。広ければ 2 列にする。
class _SimpleTable extends StatelessWidget {
  const _SimpleTable({required this.groups});

  final List<({String base, List<String> letters})> groups;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final latin = _Table(
      caption: l.inputSimpleTableLatin,
      head: (l.inputSimpleTableLetter, l.inputSimpleTableKey),
      rows: [
        for (final g in groups)
          _Row(
            key: Key('simple-latin-${g.base}'),
            letter: g.letters.join(' '),
            keys: [g.base],
          ),
      ],
      letterWidth: 200,
    );
    final other = _Table(
      caption: l.inputSimpleTableOther,
      head: (l.inputSimpleTableLetter, l.inputSimpleTableKey),
      rows: const [
        _Row(key: Key('simple-other-ß'), letter: 'ß', keys: ['ss']),
        _Row(key: Key('simple-other-¿'), letter: '¿', keys: ['?']),
      ],
      letterWidth: 200,
    );
    final cyrillic = _Table(
      caption: l.inputSimpleTableCyrillic,
      head: (l.inputSimpleTableLetter, l.inputSimpleTableKey),
      rows: [
        for (final ch in codePoints(InputPage._cyrillicOrder))
          _Row(
            key: Key('simple-cyrillic-$ch'),
            letter: ch,
            keys: [cyrillicLatin[ch] ?? ''],
          ),
      ],
    );
    return SettingsCard(
      title: l.inputSimpleTableHeading,
      description: l.inputSimpleTableDescription,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            // Web 版の lg:grid-cols-2：2 列に 300 ずつ取れるときだけ並べる。
            if (constraints.maxWidth >= 616) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      children: [latin, const SizedBox(height: 16), other],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(child: cyrillic),
                ],
              );
            }
            return Column(
              children: [
                latin,
                const SizedBox(height: 16),
                other,
                const SizedBox(height: 16),
                cyrillic,
              ],
            );
          },
        ),
        Text(
          l.inputSimpleTableCapitals,
          style: TextStyle(fontSize: 13, color: c.mutedForeground),
        ),
      ],
    );
  }
}

/// かなのローマ字の対応表：綴りが 2 通り以上あるかなと、ん・っ の打ち方。
class _RomajiTable extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SettingsCard(
      title: l.inputRomajiHeading,
      description: l.inputRomajiDescription,
      children: [
        _Table(
          head: (l.inputRomajiKana, l.inputRomajiKeys),
          rows: [
            for (final k in romajiExamples)
              _Row(key: Key('romaji-$k'), letter: k, keys: romajiSpellings(k)),
            _Row(
              key: Key('romaji-${romajiSyllabicN.kana}'),
              letter: romajiSyllabicN.kana,
              keys: romajiSyllabicN.romaji,
              note: l.inputRomajiSyllabicN,
            ),
            _Row(
              key: Key('romaji-${romajiSmallTsu.kana}'),
              letter: romajiSmallTsu.kana,
              keys: romajiSmallTsu.romaji,
              note: l.inputRomajiSmallTsu,
            ),
          ],
        ),
      ],
    );
  }
}

/// 文字とキーの表。見出しの行、1 行ずつの文字・キー（[KeyCap]）・注。
class _Table extends StatelessWidget {
  const _Table({
    this.caption,
    required this.head,
    required this.rows,
    this.letterWidth = 120,
  });

  final String? caption;
  final (String, String) head;
  final List<_Row> rows;
  final double letterWidth;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        // 狭い幅では文字の列を表の 4 割までにする。
        final width = math.min(letterWidth, constraints.maxWidth * 0.4);
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(TypleRadius.lg),
            border: Border.all(color: c.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (caption != null) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Semantics(
                    header: true,
                    child: Text(
                      caption!,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                Divider(height: 1, color: c.border),
              ],
              ExcludeSemantics(
                child: Container(
                  color: c.muted.withValues(alpha: 0.5),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      SizedBox(width: width, child: Text(head.$1)),
                      const SizedBox(width: 16),
                      Expanded(child: Text(head.$2)),
                    ],
                  ),
                ),
              ),
              for (final row in rows) ...[
                Divider(height: 1, color: c.border),
                Padding(
                  key: row.key,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Semantics(
                    container: true,
                    label:
                        '${row.letter}, ${row.keys.join(', ')}'
                        '${row.note == null ? '' : '. ${row.note}'}',
                    excludeSemantics: true,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: width,
                          child: Text(
                            row.letter,
                            style: const TextStyle(
                              fontSize: 16,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [for (final k in row.keys) KeyCap(k)],
                              ),
                              if (row.note != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  row.note!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.mutedForeground,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
