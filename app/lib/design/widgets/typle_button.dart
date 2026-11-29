import 'package:flutter/material.dart';

import '../typle_colors.dart';

enum TypleButtonVariant { primary, outline, ghost, secondary, destructive }

enum TypleButtonSize { sm, regular, lg, icon, iconLg }

/// shadcn's Button variants and sizes. A null [onPressed] disables it.
class TypleButton extends StatelessWidget {
  const TypleButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.variant = TypleButtonVariant.primary,
    this.size = TypleButtonSize.regular,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final TypleButtonVariant variant;
  final TypleButtonSize size;

  bool get _isIcon =>
      size == TypleButtonSize.icon || size == TypleButtonSize.iconLg;

  double get _height => switch (size) {
    TypleButtonSize.sm => 32,
    TypleButtonSize.regular || TypleButtonSize.icon => 36,
    TypleButtonSize.lg || TypleButtonSize.iconLg => 40,
  };

  double get _horizontalPadding => _isIcon
      ? 0
      : switch (size) {
          TypleButtonSize.sm => 10,
          TypleButtonSize.lg => 16,
          _ => 12,
        };

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    final foreground = switch (variant) {
      TypleButtonVariant.primary => c.primaryForeground,
      TypleButtonVariant.destructive => Colors.white,
      _ => c.foreground,
    };
    Color background(bool pressed) => switch (variant) {
      TypleButtonVariant.primary =>
        pressed ? c.primary.withValues(alpha: 0.85) : c.primary,
      TypleButtonVariant.destructive =>
        pressed ? c.destructive.withValues(alpha: 0.85) : c.destructive,
      TypleButtonVariant.secondary => c.muted,
      TypleButtonVariant.outline => pressed ? c.accent : c.card,
      TypleButtonVariant.ghost => pressed ? c.accent : Colors.transparent,
    };
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(TypleRadius.md),
      side: variant == TypleButtonVariant.outline
          ? BorderSide(color: c.border)
          : BorderSide.none,
    );
    return TextButton(
      onPressed: onPressed,
      style: ButtonStyle(
        minimumSize: WidgetStatePropertyAll(
          Size(_isIcon ? _height : 0, _height),
        ),
        maximumSize: WidgetStatePropertyAll(Size(double.infinity, _height)),
        padding: WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: _horizontalPadding),
        ),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: WidgetStatePropertyAll(shape),
        foregroundColor: WidgetStatePropertyAll(foreground),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => background(states.contains(WidgetState.pressed)),
        ),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        textStyle: WidgetStatePropertyAll(
          TextStyle(
            fontSize: size == TypleButtonSize.sm ? 13 : 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      child: Opacity(opacity: onPressed == null ? 0.5 : 1, child: child),
    );
  }
}
