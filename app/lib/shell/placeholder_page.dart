import 'package:flutter/material.dart';

import '../design/typle_colors.dart';

/// まだ画面がない道筋の仮の画面（計画7の後のタスクで本物に置き換える）。
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({
    super.key,
    required this.pageKey,
    required this.title,
  });

  /// テストが見分けるための目印。
  final Key pageKey;
  final String title;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return ColoredBox(
      key: pageKey,
      color: c.page,
      child: Center(
        child: Text(title, style: TextStyle(color: c.mutedForeground)),
      ),
    );
  }
}
