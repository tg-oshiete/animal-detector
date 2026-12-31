import 'package:flutter/material.dart';

import '../data/notebook.dart';
import '../domain/adaptation.dart';
import '../domain/observation.dart';
import '../ui/paper.dart';
import 'journal.dart';

class ArchivePage extends StatelessWidget {
  const ArchivePage({
    super.key,
    required this.journal,
    required this.settings,
    required this.onOpen,
    required this.onRepeat,
  });
  final Journal journal;
  final bool settings;
  final ValueChanged<Episode> onOpen;
  final void Function(BuildContext, Observation) onRepeat;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: journal,
    builder: (context, _) {
      final book = journal.book;
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Bar(title: settings ? 'Настройки' : 'История'),
              if (journal.saving)
                const LinearProgressIndicator(semanticsLabel: 'Сохранение'),
              Expanded(
                child: PageBody(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: settings
                        ? [
                            const Text('Отзывы и поправки', style: heading),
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
                                  onPressed:
                                      journal.saving || book.changes.isEmpty
                                      ? null
                                      : () => _confirm(context, history: false),
                                  child: const Text('Сбросить поправки'),
                                ),
                                OutlinedButton(
                                  onPressed:
                                      journal.saving || book.episodes.isEmpty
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
                            for (final change in book.changes)
                              _adjustment(change),
                          ]
                        : [
                            if (book.episodes.isEmpty) ...[
                              const SizedBox(height: 60),
                              const Icon(
                                Icons.history_rounded,
                                size: 54,
                                color: pine,
                              ),
                              const SizedBox(height: 20),
                              const Text(
                                'История пуста',
                                style: heading,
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
                              const Text('Сохранённые разборы', style: heading),
                              const SizedBox(height: 10),
                              const Text(
                                'Откройте запись, чтобы увидеть исходные оценки. «Повторить» создаст новый разбор с учётом отзывов.',
                                style: body,
                              ),
                              const SizedBox(height: 24),
                              for (final e in book.episodes) _entry(context, e),
                            ],
                          ],
                  ),
                ),
              ),
            ],
          ),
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
                        Text(
                          '${e.catalog.label}  ·  ${timeLabel(e.date)}',
                          style: detail,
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

  Widget _adjustment(Adjustment change) {
    final why = ratingText(change.vote.rating == Rating.helpful);
    final old = change.previous;
    final reason = old == null
        ? '«$why»'
        : '«$why» вместо «${ratingText(old == Rating.helpful)}»';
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
          style: label.copyWith(color: pine),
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
      final saved = await journal.save(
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
