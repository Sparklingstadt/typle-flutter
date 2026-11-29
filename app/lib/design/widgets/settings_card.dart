import 'package:flutter/material.dart';

import '../typle_colors.dart';
import 'badge.dart';

/// 設定のカード（Swift 版の `SettingsCard`）：アイコンの枠・見出し・説明と、そのカードの中身。
/// [icon] がなければ枠は出さない。
class SettingsCard extends StatelessWidget {
  const SettingsCard({
    super.key,
    this.icon,
    required this.title,
    required this.description,
    this.children = const [],
  });

  final IconData? icon;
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
          if (icon != null) ...[IconTile(icon!), const SizedBox(width: 16)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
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
