import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../typle_colors.dart';

/// A keyboard key, like the web's Kbd.
class Kbd extends StatelessWidget {
  const Kbd(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 20),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: c.muted,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: c.border),
      ),
      // alignment を指定した Container は親の幅いっぱいに広がるので、中身の大きさに縮めてから中央に置く。
      child: Align(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: c.mutedForeground,
          ),
        ),
      ),
    );
  }
}

/// A rounded-full chip with a hairline border: the storage badge and filters.
class Pill extends StatelessWidget {
  const Pill({super.key, required this.children, this.height = 28, this.fill});

  final List<Widget> children;
  final double height;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: fill ?? c.card,
        borderRadius: BorderRadius.circular(height),
        border: Border.all(color: c.border),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// shadcn's secondary Badge, such as the 3 / 100 next to a heading.
class CountBadge extends StatelessWidget {
  const CountBadge(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.muted,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: c.foreground,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Where the data is saved, beside page headings.
class StorageBadge extends StatelessWidget {
  const StorageBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Semantics(
      container: true,
      child: Pill(
        children: [
          Icon(Icons.storage_outlined, size: 12, color: c.mutedForeground),
          Text(
            AppLocalizations.of(context).storageLocal,
            style: TextStyle(color: c.foreground.withValues(alpha: 0.7)),
          ),
        ],
      ),
    );
  }
}

/// A round icon tile, like the icons on the devices and settings cards.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.size = 40});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.muted,
        borderRadius: BorderRadius.circular(TypleRadius.lg),
      ),
      child: Icon(
        icon,
        size: size * 0.42,
        color: c.foreground.withValues(alpha: 0.8),
      ),
    );
  }
}

/// The yellow rank circle of a best record.
class RankBadge extends StatelessWidget {
  const RankBadge(this.rank, {super.key});

  final int rank;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    final first = rank == 1;
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: first ? c.amberSoft : c.muted,
        shape: BoxShape.circle,
      ),
      child: Text(
        '$rank',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: first ? c.amber : c.mutedForeground,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// A number with its unit in a smaller, muted size: 「1.08 秒」.
class ValueWithUnit extends StatelessWidget {
  const ValueWithUnit({
    super.key,
    required this.value,
    required this.unit,
    this.size = 28,
    this.weight = FontWeight.w500,
  });

  final String value;
  final String unit;
  final double size;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: size,
            fontWeight: weight,
            color: c.foreground,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (unit.isNotEmpty) ...[
          const SizedBox(width: 2),
          Text(
            unit,
            style: TextStyle(
              fontSize: size * 0.5 < 12 ? 12 : size * 0.5,
              color: c.mutedForeground,
            ),
          ),
        ],
      ],
    );
  }
}
