import 'package:flutter/material.dart';

import '../domain/analysis.dart';
import '../domain/catalog.dart';
import '../domain/observation.dart';
import '../ui/paper.dart';

/// Suggestions are explicit choices. They never prefill observations.
class Suggestions extends StatelessWidget {
  const Suggestions({
    super.key,
    required this.catalog,
    required this.analysis,
    required this.onChange,
  });

  final Catalog catalog;
  final Analysis analysis;
  final ValueChanged<Observation> onChange;

  @override
  Widget build(BuildContext context) {
    final input = analysis.input;
    final observed = input.signals.values.any(
      (s) => s.effective == Presence.seen,
    );
    final contexts = suggestedContexts(catalog, analysis);
    final clue = analysis.clarification;
    final askContext =
        observed &&
        contexts.isNotEmpty &&
        clue != null &&
        clue.signalId == null;
    final suggestions = askContext
        ? contexts
        : suggestedSignals(catalog, analysis);
    final conflict = analysis.assessments.isEmpty;
    if (suggestions.isEmpty && !conflict && clue != null) {
      return Text(clue.question, style: detail);
    }
    final title = switch ((askContext, conflict)) {
      (true, _) =>
        input.context == null
            ? 'Какая ситуация подходит?'
            : 'Проверьте ситуацию. Выберите только то, что было.',
      (_, true) => clue!.question,
      _ => observed ? 'Что ещё вы заметили?' : 'Можно начать с одного признака',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              conflict ? Icons.info_outline : Icons.tips_and_updates_outlined,
              size: 19,
              color: context.accent,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: detail.copyWith(
                  fontWeight: FontWeight.w600,
                  color: context.accent,
                ),
              ),
            ),
          ],
        ),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 2,
            children: [
              for (final id in suggestions.take(3))
                SuggestionButton(
                  key: ValueKey('suggest.$id'),
                  label: askContext
                      ? catalog.contexts[id]!
                      : catalog.signals[id]!.label,
                  onTap: () => onChange(
                    askContext
                        ? input.withContext(id)
                        : input.answer(id, Presence.seen),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class SuggestionButton extends StatelessWidget {
  const SuggestionButton({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    style: TextButton.styleFrom(
      backgroundColor: context.tint,
      textStyle: detail.copyWith(fontWeight: FontWeight.w500),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      minimumSize: const Size(48, 36),
    ),
    icon: const Icon(Icons.add_rounded, size: 17),
    label: Text(label),
    onPressed: onTap,
  );
}
