import 'package:flutter/material.dart';

import 'typle_colors.dart';

export 'typle_colors.dart';

ThemeData typleTheme(Brightness brightness) {
  final c = brightness == Brightness.dark
      ? TypleColors.dark
      : TypleColors.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.primary,
    onPrimary: c.primaryForeground,
    secondary: c.muted,
    onSecondary: c.foreground,
    error: c.destructive,
    onError: Colors.white,
    surface: c.card,
    onSurface: c.foreground,
    outline: c.border,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.page,
    canvasColor: c.background,
    dividerColor: c.border,
    dividerTheme: DividerThemeData(color: c.border, space: 1, thickness: 1),
    focusColor: c.ring,
    extensions: [c],
  );
}
