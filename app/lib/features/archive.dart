import 'package:flutter/material.dart';

import '../domain/notebook.dart';
import '../domain/observation.dart';
import '../ui/appearance.dart';
import '../ui/paper.dart';
import 'confidence_badge.dart';
import 'journal.dart';
import 'save_dialog.dart';

TextStyle _pageTitle(BuildContext context) {
  final compact =
      MediaQuery.sizeOf(context).width < 480 &&
      MediaQuery.textScalerOf(context).scale(16) > 21;
  return compact ? section : heading;
}

class HistoryPage extends StatelessWidget {
  const HistoryPage({
    super.key,
    required this.journal,
    required this.onOpen,
    required this.onRepeat,
  });

  final Journal journal;
  final ValueChanged<Episode> onOpen;
  final void Function(BuildContext, Observation) onRepeat;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: journal,
    builder: (context, _) {
      final episodes = journal.book.episodes;
      return NotebookPage(
        bar: const Bar(title: 'История'),
        saving: journal.saving,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (episodes.isEmpty) ...[
              const SizedBox(height: 60),
              Icon(Icons.history_rounded, size: 54, color: context.accent),
              const SizedBox(height: 20),
              Text(
                'История пуста',
                style: _pageTitle(context),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              const Text(
                'Здесь появятся завершённые разборы.',
                style: body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('К наблюдениям'),
                ),
              ),
            ] else ...[
              Text('Сохранённые разборы', style: _pageTitle(context)),
              const SizedBox(height: 10),
              const Text(
                'Откройте запись, чтобы увидеть исходные оценки. «Повторить» создаст новый разбор с учётом отзывов.',
                style: body,
              ),
              const SizedBox(height: 24),
              for (final episode in episodes) _entry(context, episode),
            ],
          ],
        ),
      );
    },
  );

  Widget _entry(BuildContext context, Episode e) {
    final input = journal.editable(e);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        Semantics(
          button: true,
          child: InkWell(
            onTap: () => onOpen(e),
            child: Padding(
              padding: const EdgeInsets.only(top: 18, bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 12,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${e.catalog.label}  ·  ${timeLabel(e.date)}',
                              style: detail,
                            ),
                            ConfidenceBadge(e.result.primary!.confidence),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(e.result.primary!.rule.title, style: section),
                        const SizedBox(height: 6),
                        Text(
                          e.catalog.contexts[e.result.input.context]!,
                          style: body,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: input == null || journal.saving
                ? null
                : () => onRepeat(context, input),
            icon: const Icon(Icons.refresh_rounded, size: 20),
            label: const Text('Повторить'),
          ),
        ),
      ],
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.journal});

  final Journal journal;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: journal,
    builder: (context, _) {
      final book = journal.book;
      return NotebookPage(
        bar: const Bar(title: 'Настройки'),
        saving: journal.saving,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Оформление', style: _pageTitle(context)),
            const SizedBox(height: 10),
            const PaletteSelector(),
            const SizedBox(height: 26),
            const Text('Отзывы и поправки', style: section),
            const SizedBox(height: 12),
            const Text(
              '«Полезно» добавляет 2 балла, «Не подошло» вычитает 2. Повторная оценка заменяет предыдущую. Поправка от −6 до +6 влияет только на порядок версий для того же вида в той же ситуации.',
              style: body,
            ),
            const SizedBox(height: 24),
            const Text('Данные на устройстве', style: section),
            const SizedBox(height: 8),
            const Text(
              'Разборы и отзывы хранятся локально. Их можно удалить по отдельности.',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 10,
              children: [
                OutlinedButton(
                  onPressed: journal.saving || book.changes.isEmpty
                      ? null
                      : () => _confirm(context, history: false),
                  child: const Text('Сбросить поправки'),
                ),
                OutlinedButton(
                  onPressed: journal.saving || book.episodes.isEmpty
                      ? null
                      : () => _confirm(context, history: true),
                  child: const Text('Удалить историю'),
                ),
              ],
            ),
            const SizedBox(height: 32),
            const Text('Журнал поправок', style: section),
            const SizedBox(height: 12),
            if (book.changes.isEmpty)
              const Text(
                'Пока нет отзывов. Оцените любую версию в разборе.',
                style: body,
              ),
            for (final change in book.changes) _adjustment(context, change),
          ],
        ),
      );
    },
  );

  Widget _adjustment(BuildContext context, Adjustment change) {
    final why = ratingText(change.vote.rating);
    final old = change.previous;
    final reason = old == null
        ? '«$why»'
        : '«$why» вместо «${ratingText(old)}»';
    final animal = journal.catalogs[change.vote.key.species]!.label;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        const SizedBox(height: 16),
        Text('$animal  ·  ${timeLabel(change.date)}'),
        const SizedBox(height: 6),
        Text(change.ruleTitle, style: label),
        Text(change.contextLabel, style: body),
        const SizedBox(height: 6),
        Text(
          '$reason   ${signed(change.before)} → ${signed(change.after)}',
          style: label.copyWith(color: context.accent),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  Future<void> _confirm(BuildContext context, {required bool history}) async {
    final title = history ? 'Удалить историю' : 'Сбросить поправки';
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text('$title?'),
        content: Text(
          history
              ? 'Все сохранённые разборы будут удалены без возможности восстановления. Отзывы и поправки останутся.'
              : 'Отзывы и журнал поправок будут удалены. Новые разборы начнутся с нулевых поправок. Сохранённые разборы не изменятся.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(history ? 'Удалить' : 'Сбросить'),
          ),
        ],
      ),
    );
    if (yes == true && context.mounted) {
      final saved = await journal.saveWithRetry(
        context,
        history ? journal.book.clearHistory() : journal.book.reset(),
      );
      if (saved && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(history ? 'История удалена' : 'Поправки сброшены'),
          ),
        );
      }
    }
  }
}
