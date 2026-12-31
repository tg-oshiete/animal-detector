import 'package:flutter/material.dart';

import '../domain/analysis.dart';
import '../ui/paper.dart';

/// Use the same colours across themes. The icon and label also convey the
/// level when the user cannot distinguish the two colours.
class ConfidenceBadge extends StatelessWidget {
  const ConfidenceBadge(this.level, {super.key});

  final Confidence level;

  @override
  Widget build(BuildContext context) {
    final (title, icon, foreground, background) = switch (level) {
      Confidence.high => (
        'Высокая уверенность',
        Icons.circle_rounded,
        const Color(0xff075b50),
        const Color(0xffd5f3e8),
      ),
      Confidence.medium => (
        'Средняя уверенность',
        Icons.contrast_rounded,
        const Color(0xff7c4509),
        const Color(0xffffebc7),
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: foreground),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                title,
                style: detail.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
