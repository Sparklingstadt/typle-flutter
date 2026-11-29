import 'package:flutter/material.dart';

import '../typle_colors.dart';

/// A status message under a page's heading: green with a check, or red with a
/// warning. The text is already localized by the caller.
class StatusMessage extends StatelessWidget {
  const StatusMessage.success(this.text, {super.key, this.size = 14})
    : failed = false;
  const StatusMessage.error(this.text, {super.key, this.size = 14})
    : failed = true;

  final String text;
  final bool failed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = TypleColors.of(context);
    final color = failed ? c.destructive : c.success;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(
            failed ? Icons.warning_amber_outlined : Icons.check_circle_outline,
            size: size,
            color: color,
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: TextStyle(fontSize: size, color: color),
          ),
        ),
      ],
    );
  }
}
