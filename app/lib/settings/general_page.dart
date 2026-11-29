import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:typle_core/typle_core.dart';

import '../design/typle_colors.dart';
import '../design/widgets/badge.dart';
import '../design/widgets/page_layout.dart';
import '../design/widgets/typle_button.dart';
import '../l10n/app_localizations.dart';
import '../state/providers.dart';
import '../storage/settings_store.dart';

/// 一般（Swift 版の `GeneralSettingsView`）：表示言語・外観・公式パックの追加（はじめにのツアーへ）・ローマ字入力の対応表。
class GeneralPage extends ConsumerWidget {
  const GeneralPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    // 保存した言語がないときは、表示している言語が使われている。
    final language = settings.language?.name ?? l.localeName;

    return TyplePage(
      key: const Key('page-general'),
      title: l.settingsTitle,
      description: l.settingsDescription,
      maxWidth: 832,
      children: [
        _SettingsCard(
          icon: Icons.translate,
          title: l.settingsLanguageHeading,
          description: l.settingsLanguageDescription,
          children: [
            _Choices(
              children: [
                _Choice(
                  key: const Key('language-ja'),
                  selected: language == 'ja',
                  title: l.settingsLanguageNamesJa,
                  subtitle: l.settingsLanguagesJa,
                  currentLabel: l.settingsLanguageCurrent,
                  onTap: () => notifier.setLanguage(AppLanguage.ja),
                ),
                _Choice(
                  key: const Key('language-en'),
                  selected: language == 'en',
                  title: l.settingsLanguageNamesEn,
                  subtitle: l.settingsLanguagesEn,
                  currentLabel: l.settingsLanguageCurrent,
                  onTap: () => notifier.setLanguage(AppLanguage.en),
                ),
              ],
            ),
            _Note(l.settingsLanguageNote),
          ],
        ),
        _SettingsCard(
          icon: Icons.brightness_6_outlined,
          title: l.settingsAppearanceHeading,
          description: l.settingsAppearanceDescription,
          children: [
            _Choices(
              children: [
                for (final (value, label) in [
                  (Appearance.system, l.settingsAppearanceSystem),
                  (Appearance.light, l.settingsAppearanceLight),
                  (Appearance.dark, l.settingsAppearanceDark),
                ])
                  _Choice(
                    key: Key('appearance-${value.name}'),
                    selected: settings.appearance == value,
                    title: label,
                    currentLabel: l.settingsAppearanceCurrent,
                    onTap: () => notifier.setAppearance(value),
                  ),
              ],
            ),
          ],
        ),
        _SettingsCard(
          icon: Icons.inventory_2_outlined,
          title: l.settingsPacksHeading,
          description: l.settingsPacksDescription,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: TypleButton(
                key: const Key('settings-packs-open'),
                variant: TypleButtonVariant.outline,
                onPressed: () => context.push('/welcome'),
                child: Text(l.settingsPacksOpen),
              ),
            ),
          ],
        ),
        const _RomajiCard(),
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.children,
  });

  final IconData icon;
  final String title;
  final String description;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(TypleRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(icon),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(fontSize: 14, color: c.mutedForeground),
                ),
                for (final child in children) ...[
                  const SizedBox(height: 12),
                  child,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 12,
      color: TypleColors.of(context).mutedForeground,
    ),
  );
}

/// 選択肢のカードを 2 列に並べる。
class _Choices extends StatelessWidget {
  const _Choices({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - 8) / 2;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

/// Web 版の言語の選択肢のように、選んでいると印と「使用中」が付き、選んでいないと空の丸が付く。
class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.selected,
    required this.title,
    this.subtitle,
    required this.currentLabel,
    required this.onTap,
  });

  final bool selected;
  final String title;
  final String? subtitle;
  final String currentLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(TypleRadius.md),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? c.muted : c.card,
            borderRadius: BorderRadius.circular(TypleRadius.md),
            border: Border.all(color: selected ? c.foreground : c.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 12,
                          color: c.mutedForeground,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (selected)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check, size: 12),
                    const SizedBox(width: 4),
                    Text(
                      currentLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                )
              else
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: c.ring, width: 1.5),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// かなの綴り。ん と っ は単独の綴りを出す。
List<String> _spellings(String kana) {
  if (kana == romajiSyllabicN.kana) {
    return romajiSyllabicN.romaji;
  }
  if (kana == romajiSmallTsu.kana) {
    return romajiSmallTsu.romaji;
  }
  return romajiSpellings(kana);
}

/// ローマ字入力の対応表（Web 版の RomajiInputTable）：綴りが 2 通り以上あるかなと、ん・っ の打ち方。
class _RomajiCard extends StatelessWidget {
  const _RomajiCard();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = TypleColors.of(context);
    final kana = [...romajiExamples, romajiSyllabicN.kana, romajiSmallTsu.kana];
    const pad = EdgeInsets.symmetric(horizontal: 12, vertical: 8);
    return _SettingsCard(
      icon: Icons.keyboard_alt_outlined,
      title: l.settingsRomajiHeading,
      description: l.settingsRomajiDescription,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(TypleRadius.md),
            border: Border.all(color: c.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Padding(
                padding: pad,
                child: Row(
                  children: [
                    SizedBox(
                      width: 80,
                      child: Text(
                        l.settingsRomajiKana,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: c.mutedForeground,
                        ),
                      ),
                    ),
                    Text(
                      l.settingsRomajiKeys,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: c.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              for (final k in kana) ...[
                Divider(height: 1, color: c.border),
                Padding(
                  key: Key('romaji-$k'),
                  padding: pad,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 80,
                        child: Text(k, style: const TextStyle(fontSize: 15)),
                      ),
                      Expanded(
                        child: Text(
                          _spellings(k).join(' · '),
                          style: const TextStyle(
                            fontSize: 14,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        _Note(l.settingsRomajiSyllabicN),
        _Note(l.settingsRomajiSmallTsu),
      ],
    );
  }
}
