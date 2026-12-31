import 'package:flutter/material.dart';

import '../domain/catalog.dart';
import '../domain/observation.dart';
import '../ui/paper.dart';

/// The row explains a lock. It has no action that records an observation.
class LockedSignal extends StatelessWidget {
  const LockedSignal({
    super.key,
    required this.id,
    required this.title,
    required this.selected,
    required this.onExplain,
  });
  final String id;
  final String title;
  final Presence selected;
  final VoidCallback onExplain;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Material(
      color: const Color(0xfff1f3f5),
      borderRadius: BorderRadius.circular(12),
      child: Semantics(
        button: true,
        child: InkWell(
          key: ValueKey('locked.$id'),
          onTap: onExplain,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                const Icon(Icons.lock_outline_rounded, color: muted, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: label.copyWith(color: muted)),
                      Text(
                        selected == Presence.absent
                            ? 'Выбрано «Нет» · Почему недоступно?'
                            : 'Почему недоступно?',
                        style: detail.copyWith(color: context.accent),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: context.accent),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Highlight the original answer in its own group or bring it into view
/// inline when the lock comes from a different group or a search.
class ConflictCard extends StatelessWidget {
  const ConflictCard({
    super.key,
    required this.id,
    required this.signal,
    required this.requested,
    required this.onClear,
  });

  final String id;
  final Signal signal;
  final String requested;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Semantics(
    key: ValueKey('conflict.$id'),
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.accent, width: 1.5),
        color: context.tint,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(signal.group, style: detail),
          Text(signal.label, style: label.copyWith(color: context.accent)),
          const SizedBox(height: 4),
          Text(
            'Чтобы выбрать «$requested», сначала снимите эту отметку.',
            style: body,
          ),
          TextButton.icon(
            key: ValueKey('unlock.$id'),
            onPressed: onClear,
            icon: const Icon(Icons.remove_circle_outline, size: 18),
            label: const Text('Снять отметку'),
          ),
        ],
      ),
    ),
  );
}
