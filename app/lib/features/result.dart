import 'package:flutter/material.dart';

import '../domain/adaptation.dart';
import '../domain/analysis.dart';
import '../domain/notebook.dart';
import '../domain/observation.dart';
import '../ui/animal.dart';
import '../ui/paper.dart';
import 'evidence.dart';
import 'journal.dart';
import 'save_dialog.dart';
import 'suggestions.dart';

class ResultPage extends StatelessWidget {
  const ResultPage({
    super.key,
    required this.journal,
    required this.episode,
    required this.archived,
    required this.onEdit,
    required this.onRepeat,
    required this.onClarify,
  });
  final Journal journal;
  final Episode episode;
  final bool archived;
  final ValueChanged<Observation> onEdit, onRepeat;
  final ValueChanged<String?> onClarify;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: journal,
    builder: (context, _) {
      final split = wide(context);
      final result = episode.result;
      final primary = result.primary;
      final question = result.clarification;
      final input = journal.editable(episode);
      final subtitle = archived
          ? '${episode.catalog.label}  ·  ${timeLabel(episode.date)}'
          : episode.catalog.label;
      final actions = _actions(context, input, question);
      final overview = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (split || question != null) ...[
            Animal(result.input.species, height: split ? 202 : 135),
            const SizedBox(height: 24),
          ],
          Text(
            subtitle,
            style: detail.copyWith(
              color: context.accent,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          if (question != null) ...[
            _ObservationSummary(episode),
            Semantics(
              header: true,
              child: Text(
                question.question,
                style: heading.copyWith(fontSize: 26),
              ),
            ),
            const SizedBox(height: 14),
            if (input != null) ...[
              _QuickAnswers(
                episode: episode,
                input: input,
                onAnswer: journal.saving ? null : onRepeat,
              ),
              const SizedBox(height: 12),
            ],
            const Text(
              'Пока данных недостаточно. Этот разбор не добавлен в историю.',
              style: detail,
            ),
          ] else if (primary != null) ...[
            _Verdict(primary, main: true),
            if (result.ambiguous) ...[
              const SizedBox(height: 10),
              const Text(
                'Две версии близки по баллам. Учитывайте обе.',
                style: body,
              ),
            ],
            if (result.reordered) ...[
              const SizedBox(height: 10),
              const Text(
                'Отзывы изменили порядок версий. Степень совпадения осталась прежней.',
                style: label,
              ),
            ],
            const SizedBox(height: 12),
            const Text(
              'Баллы показывают совпадение с правилом. Они не определяют эмоцию и не гарантируют безопасность контакта.',
              style: detail,
            ),
          ],
          if (split) ...[const SizedBox(height: 22), actions],
        ],
      );
      final explanation = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (primary != null) ...[
            if (split)
              Text(
                'Основная версия',
                style: detail.copyWith(
                  color: context.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            _Reasons(episode, primary, journal),
            if (result.alternatives.isEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Другие версии из каталога не набрали достаточно совпадений или не подходят к ситуации.',
                style: detail,
              ),
            ],
            for (final alt in result.alternatives) ...[
              const SizedBox(height: 26),
              Text(
                'Другая версия',
                style: detail.copyWith(
                  color: context.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              _Verdict(alt),
              _Reasons(episode, alt, journal),
            ],
            const SizedBox(height: 20),
            const Divider(),
          ],
          ObservationDetails(episode: episode),
          Exclusions(episode: episode),
        ],
      );
      return NotebookPage(
        bar: Bar(
          title: question != null
              ? 'Нужно уточнение'
              : archived
              ? 'Сохранённый разбор'
              : 'Разбор',
        ),
        saving: journal.saving,
        maxWidth: split ? 1032 : 590,
        bottomAction: split ? null : actions,
        child: split
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 46, child: overview),
                  const SizedBox(width: 68),
                  Expanded(flex: 54, child: explanation),
                ],
              )
            : Column(
                children: [overview, const SizedBox(height: 12), explanation],
              ),
      );
    },
  );

  Widget _actions(
    BuildContext context,
    Observation? input,
    Clarification? hint,
  ) {
    if (input == null) {
      return const Text(
        'Каталог изменился. Для нового разбора заполните форму заново.',
      );
    }
    if (hint != null) {
      return ActionButton('Уточнить', () => onClarify(hint.signalId));
    }
    final narrow = MediaQuery.sizeOf(context).width < 380;
    final repeat = ActionButton(
      'Повторить',
      journal.saving ? null : () => onRepeat(input),
      icon: narrow ? null : Icons.refresh_rounded,
    );
    final edit = TextButton(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 10),
      ),
      onPressed: () => onEdit(input),
      child: const Text('Изменить ввод', textAlign: TextAlign.center),
    );
    if (MediaQuery.textScalerOf(context).scale(16) > (narrow ? 17 : 20)) {
      return Column(mainAxisSize: MainAxisSize.min, children: [edit, repeat]);
    }
    return Row(
      children: [
        Expanded(child: edit),
        const SizedBox(width: 8),
        Expanded(child: repeat),
      ],
    );
  }
}

class _ObservationSummary extends StatelessWidget {
  const _ObservationSummary(this.episode);

  final Episode episode;

  @override
  Widget build(BuildContext context) {
    final input = episode.result.input;
    final situation = episode.catalog.contexts[input.context];
    final seen = [
      for (final id in input.signals.keys)
        if (input.presence(id) == Presence.seen)
          episode.catalog.signals[id]!.label,
    ];
    if (situation == null && seen.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Text([?situation, ...seen].join(' · '), style: body),
    );
  }
}

class _QuickAnswers extends StatelessWidget {
  const _QuickAnswers({
    required this.episode,
    required this.input,
    required this.onAnswer,
  });
  final Episode episode;
  final Observation input;
  final ValueChanged<Observation>? onAnswer;

  @override
  Widget build(BuildContext context) {
    final id = episode.result.clarification!.signalId;
    final answer = onAnswer;
    if (id == null) {
      return Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final key in suggestedContexts(
            episode.catalog,
            episode.result,
          ).take(4))
            SuggestionButton(
              label: episode.catalog.contexts[key]!,
              onTap: answer == null
                  ? null
                  : () => answer(input.withContext(key)),
            ),
        ],
      );
    }
    // Never auto-correct an explicit observation or a contradictory pair.
    if (input.presence(id) != Presence.unknown) return const SizedBox.shrink();
    return Wrap(
      spacing: 10,
      runSpacing: 6,
      children: [
        for (final (title, value) in [
          ('Да', Presence.seen),
          ('Нет', Presence.absent),
        ])
          OutlinedButton(
            onPressed: answer == null
                ? null
                : () => answer(input.answer(id, value)),
            child: Text(title),
          ),
      ],
    );
  }
}

class _Verdict extends StatelessWidget {
  const _Verdict(this.item, {this.main = false});
  final Hypothesis item;
  final bool main;
  @override
  Widget build(BuildContext context) {
    final confidence = item.confidence == Confidence.high
        ? 'Высокое'
        : 'Среднее';
    final shift = item.tally.adjustment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(item.rule.title, style: main ? heading : section),
        ),
        const SizedBox(height: 10),
        Text(
          '$confidence соответствие  ·  ${points(item.score)}\u00a0из\u00a0100',
          style: label.copyWith(
            color: context.accent,
            fontSize: MediaQuery.sizeOf(context).width < 370 ? 14 : 16,
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            width: double.infinity,
            child: ColoredBox(
              color: context.tint,
              child: FractionallySizedBox(
                widthFactor: item.score / 100,
                alignment: Alignment.centerLeft,
                child: Container(height: 7, color: context.accent),
              ),
            ),
          ),
        ),
        if (shift != 0) ...[
          const SizedBox(height: 6),
          Text(
            'Для сортировки с поправкой ${signed(shift)} — ${points(item.rankScore)}. '
            'Без отзывов место\u00a0№\u00a0${item.basePosition}.',
            style: detail,
          ),
        ],
      ],
    );
  }
}

class _Reasons extends StatelessWidget {
  const _Reasons(this.episode, this.item, this.journal);
  final Episode episode;
  final Hypothesis item;
  final Journal journal;
  @override
  Widget build(BuildContext context) {
    final current = journal.book.adaptation;
    final choice = current.ratingFor(episode.id, item.key);
    final adjustment = current.tally(item.key).adjustment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Evidence(
          episode: episode,
          hypothesis: item,
          openLink: journal.openLink,
        ),
        const SizedBox(height: 14),
        const Text('Подошла эта трактовка?', style: detail),
        const SizedBox(height: 6),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            for (final rating in Rating.values)
              Semantics(
                selected: choice == rating,
                child: OutlinedButton.icon(
                  onPressed: journal.saving
                      ? null
                      : () => journal.saveWithRetry(
                          context,
                          journal.book.rate(episode, item, rating),
                        ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: choice == rating ? context.tint : null,
                  ),
                  icon: Icon(
                    choice == rating
                        ? Icons.check_rounded
                        : rating == Rating.helpful
                        ? Icons.thumb_up_outlined
                        : Icons.thumb_down_outlined,
                    size: 18,
                  ),
                  label: Text(ratingText(rating)),
                ),
              ),
          ],
        ),
        if (choice != null) ...[
          const SizedBox(height: 10),
          Semantics(
            liveRegion: true,
            child: Text(
              'Отзыв сохранён. В той же ситуации поправка для этой версии составит ${signed(adjustment)}. '
              'При повторе для сортировки — ${points(item.score + adjustment)}, совпадение — ${points(item.score)}.',
              style: detail.copyWith(color: context.accent),
            ),
          ),
        ],
      ],
    );
  }
}
