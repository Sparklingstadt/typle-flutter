import 'package:flutter/material.dart';

/// The web app's design tokens (shadcn's neutral theme), as colours that follow
/// light and dark. Same names and values as Swift's `Palette`.
@immutable
class TypleColors extends ThemeExtension<TypleColors> {
  const TypleColors({
    required this.background,
    required this.page,
    required this.card,
    required this.foreground,
    required this.primary,
    required this.primaryForeground,
    required this.muted,
    required this.mutedForeground,
    required this.accent,
    required this.border,
    required this.input,
    required this.ring,
    required this.destructive,
    required this.destructiveSoft,
    required this.success,
    required this.successSoft,
    required this.amberSoft,
    required this.amber,
    required this.amberBorder,
    required this.trend,
    required this.pending,
  });

  /// The top bar and the sidebar.
  final Color background;

  /// Behind the cards of a page.
  final Color page;
  final Color card;
  final Color foreground;
  final Color primary;
  final Color primaryForeground;
  final Color muted;
  final Color mutedForeground;
  final Color accent;
  final Color border;
  final Color input;
  final Color ring;
  final Color destructive;
  final Color destructiveSoft;

  /// Tailwind's green-700 / green-400, for good news.
  final Color success;
  final Color successSoft;

  /// Tailwind's amber-100 / amber-950 behind a best record.
  final Color amberSoft;

  /// amber-800 / amber-300 text on [amberSoft].
  final Color amber;
  final Color amberBorder;
  final Color trend;
  final Color pending;

  static const light = TypleColors(
    background: Color(0xFFFFFFFF),
    page: Color(0xFFFAFAFA),
    card: Color(0xFFFFFFFF),
    foreground: Color(0xFF0A0A0A),
    primary: Color(0xFF171717),
    primaryForeground: Color(0xFFFAFAFA),
    muted: Color(0xFFF5F5F5),
    mutedForeground: Color(0xFF737373),
    accent: Color(0xFFF5F5F5),
    border: Color(0xFFE5E5E5),
    input: Color(0xFFE5E5E5),
    ring: Color(0xFFA1A1A1),
    destructive: Color(0xFFE7000B),
    destructiveSoft: Color(0xFFFEE2E2),
    success: Color(0xFF008236),
    successSoft: Color(0xFFDCFCE7),
    amberSoft: Color(0xFFFEF3C6),
    amber: Color(0xFF973C00),
    amberBorder: Color(0xFFFEE685),
    trend: Color(0xFF2A78D6),
    pending: Color(0xFFA1A1A1),
  );

  static final dark = TypleColors(
    background: const Color(0xFF0A0A0A),
    page: const Color(0xFF1A1A1A),
    card: const Color(0xFF171717),
    foreground: const Color(0xFFFAFAFA),
    primary: const Color(0xFFE5E5E5),
    primaryForeground: const Color(0xFF171717),
    muted: const Color(0xFF262626),
    mutedForeground: const Color(0xFFA1A1A1),
    accent: const Color(0xFF262626),
    border: const Color(0xFFFFFFFF).withValues(alpha: 0.1),
    input: const Color(0xFFFFFFFF).withValues(alpha: 0.15),
    ring: const Color(0xFF737373),
    destructive: const Color(0xFFFF6467),
    destructiveSoft: const Color(0xFF460809),
    success: const Color(0xFF05DF72),
    successSoft: const Color(0xFF032E15),
    amberSoft: const Color(0xFF461901),
    amber: const Color(0xFFFFD230),
    amberBorder: const Color(0xFF7B3306),
    trend: const Color(0xFF3987E5),
    pending: const Color(0xFF737373),
  );

  static TypleColors of(BuildContext context) {
    final extension = Theme.of(context).extension<TypleColors>();
    if (extension != null) {
      return extension;
    }
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  TypleColors copyWith({
    Color? background,
    Color? page,
    Color? card,
    Color? foreground,
    Color? primary,
    Color? primaryForeground,
    Color? muted,
    Color? mutedForeground,
    Color? accent,
    Color? border,
    Color? input,
    Color? ring,
    Color? destructive,
    Color? destructiveSoft,
    Color? success,
    Color? successSoft,
    Color? amberSoft,
    Color? amber,
    Color? amberBorder,
    Color? trend,
    Color? pending,
  }) {
    return TypleColors(
      background: background ?? this.background,
      page: page ?? this.page,
      card: card ?? this.card,
      foreground: foreground ?? this.foreground,
      primary: primary ?? this.primary,
      primaryForeground: primaryForeground ?? this.primaryForeground,
      muted: muted ?? this.muted,
      mutedForeground: mutedForeground ?? this.mutedForeground,
      accent: accent ?? this.accent,
      border: border ?? this.border,
      input: input ?? this.input,
      ring: ring ?? this.ring,
      destructive: destructive ?? this.destructive,
      destructiveSoft: destructiveSoft ?? this.destructiveSoft,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      amberSoft: amberSoft ?? this.amberSoft,
      amber: amber ?? this.amber,
      amberBorder: amberBorder ?? this.amberBorder,
      trend: trend ?? this.trend,
      pending: pending ?? this.pending,
    );
  }

  @override
  TypleColors lerp(TypleColors? other, double t) {
    if (other == null) {
      return this;
    }
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return TypleColors(
      background: l(background, other.background),
      page: l(page, other.page),
      card: l(card, other.card),
      foreground: l(foreground, other.foreground),
      primary: l(primary, other.primary),
      primaryForeground: l(primaryForeground, other.primaryForeground),
      muted: l(muted, other.muted),
      mutedForeground: l(mutedForeground, other.mutedForeground),
      accent: l(accent, other.accent),
      border: l(border, other.border),
      input: l(input, other.input),
      ring: l(ring, other.ring),
      destructive: l(destructive, other.destructive),
      destructiveSoft: l(destructiveSoft, other.destructiveSoft),
      success: l(success, other.success),
      successSoft: l(successSoft, other.successSoft),
      amberSoft: l(amberSoft, other.amberSoft),
      amber: l(amber, other.amber),
      amberBorder: l(amberBorder, other.amberBorder),
      trend: l(trend, other.trend),
      pending: l(pending, other.pending),
    );
  }
}

/// Corner radii of `--radius` (10px) and its steps.
abstract final class TypleRadius {
  static const double sm = 6;
  static const double md = 8;
  static const double lg = 10;
  static const double xl = 14;
}
