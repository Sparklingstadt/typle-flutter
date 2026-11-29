import 'package:flutter/material.dart';

import '../typle_colors.dart';
import 'badge.dart';

/// A page's heading and description, with a trailing widget (the storage badge
/// by default) on the right like the web pages.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.description,
    this.trailing = const StorageBadge(),
  });

  final String title;
  final String? description;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: c.foreground,
                ),
              ),
              if (description != null) ...[
                const SizedBox(height: 6),
                Text(
                  description!,
                  style: TextStyle(fontSize: 14, color: c.mutedForeground),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 16), trailing!],
      ],
    );
  }
}

/// A scrolling page: [PageHeader] and [children] in a centred column with the
/// web's max width and padding, on the page background.
class TyplePage extends StatelessWidget {
  const TyplePage({
    super.key,
    required this.title,
    this.description,
    this.trailing = const StorageBadge(),
    required this.children,
    this.maxWidth = 960,
  });

  final String title;
  final String? description;
  final Widget? trailing;
  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return ColoredBox(
      color: c.page,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 32, 32, 48),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PageHeader(
                  title: title,
                  description: description,
                  trailing: trailing,
                ),
                for (final child in children) ...[
                  const SizedBox(height: 24),
                  child,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
