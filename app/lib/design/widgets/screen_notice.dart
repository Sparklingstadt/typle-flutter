import 'package:flutter/material.dart';

import '../typle_colors.dart';

/// 画面の代わりに出す一言と、あれば戻るリンク（Swift 版の `ScreenNotice`）。
class ScreenNotice extends StatelessWidget {
  const ScreenNotice({super.key, required this.text, this.link, this.onLink});

  final String text;
  final String? link;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    final link = this.link;
    return Container(
      key: const Key('screen-notice'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(TypleRadius.lg),
        border: Border.all(color: c.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.error_outline, size: 14, color: c.foreground),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(text, style: const TextStyle(fontSize: 14)),
                if (link != null)
                  InkWell(
                    key: const Key('screen-notice-link'),
                    onTap: onLink,
                    child: Text(
                      link,
                      style: const TextStyle(
                        fontSize: 14,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
