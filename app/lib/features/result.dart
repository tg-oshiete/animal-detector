import 'package:flutter/material.dart';

import '../domain/adaptation.dart';
import '../domain/analysis.dart';
import '../domain/notebook.dart';
import '../domain/observation.dart';
import '../ui/animal.dart';
import '../ui/paper.dart';
import 'confidence_badge.dart';
import 'evidence.dart';
import 'journal.dart';
import 'save_dialog.dart';
import 'signal_guide.dart';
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
      final compact =
          MediaQuery.sizeOf(context).width < 480 &&
          MediaQuery.textScalerOf(context).scale(16) > 21;
      final result = episode.result;
      final primary = result.primary;
      final question = result.clarification;
      final input = journal.editable(episode);
      final subtitle = archived
          ? '${episode.catalog.label}  ·  ${timeLabel(episode.date)}'
          : episode.catalog.label;
      final contexts = question != null && question.signalId == null
          ? suggestedContexts(episode.catalog, result)
          : const <String>[];
      final noMatch =
          question != null &&
          question.signalId == null &&
          result.input.context != null &&
          contexts.isEmpty;
      final actions = _actions(context, input, question, noMatch: noMatch);
      final alternativeStart = GlobalKey();
      void compare() {
        final anchor = alternativeStart.currentContext;
        if (anchor == null) return;
        Scrollable.ensureVisible(
          anchor,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }

      final overview = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (split) ...[
            Animal(result.input.species, height: 172),
            const SizedBox(height: 18),
          ],
          Text(
            subtitle,
            style: detail.copyWith(
              color: context.accent,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          if (question != null) _ObservationSummary(episode),
          if (question != null && split) ObservationDetails(episode: episode),
          if (primary != null) ...[
            _Verdict(
              primary,
              titleStyle: compact ? section : heading,
              onCompare: !split && result.alternatives.isNotEmpty
                  ? compare
                  : null,
              otherCount: result.ranked.length - 1,
            ),
            SizedBox(height: split ? 12 : 4),
            _ObservationSummary(episode),
            if (split) ...[actions, const SizedBox(height: 16)],
            if (result.ambiguous) ...[
              const Text(
                'Несколько версий подходят почти одинаково. Посмотрите, что говорит в пользу каждой.',
                style: body,
              ),
            ],
            if (result.reordered) ...[
              const SizedBox(height: 10),
              const Text(
                'Ваши отзывы изменили порядок версий. Уверенность осталась прежней.',
                style: label,
              ),
            ],
            if (result.ambiguous || result.reordered) const SizedBox(height: 8),
            const Text(
              'Чем лучше ваши наблюдения согласуются с версией, тем выше уверенность. Точно узнать, что чувствует животное, по этим признакам нельзя.',
              style: detail,
            ),
            if (split) ObservationDetails(episode: episode),
          ],
        ],
      );
      final explanation = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (question != null) ...[
            Semantics(
              header: true,
              child: Text(
                question.question,
                style: compact ? section : heading.copyWith(fontSize: 26),
              ),
            ),
            const SizedBox(height: 14),
            if (input != null && !noMatch) ...[
              if (question.signalId case final id?
                  when result.assessments.isNotEmpty)
                SignalGuide(id: id),
              _QuickAnswers(
                episode: episode,
                input: input,
                contexts: contexts,
                onEdit: () => onEdit(input),
                onAnswer: journal.saving ? null : onRepeat,
              ),
              const SizedBox(height: 12),
            ],
            Text(
              noMatch ? 'В истории это наблюдение не сохранится.' : 'Пока данных мало. Разбор появится в истории, когда найдётся подходящее объяснение.',
              style: detail,
            ),
            if (split) ...[const SizedBox(height: 22), actions],
          ],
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
                'Пока это единственное объяснение, которое подходит к вашим наблюдениям.',
                style: detail,
              ),
            ],
            if (result.alternatives.isNotEmpty)
              SizedBox(key: alternativeStart, height: 12),
            for (final alt in result.alternatives) ...[
              const SizedBox(height: 14),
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
          if (!split) ObservationDetails(episode: episode),
          if (primary != null) Exclusions(episode: episode),
        ],
      );
      return NotebookPage(
        bar: Bar(
          title: noMatch
              ? 'Мало данных'
              : question != null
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
    Clarification? hint, {
    required bool noMatch,
  }) {
    if (input == null) {
      return const Text(
        'Каталог изменился. Для нового разбора заполните форму заново.',
      );
    }
    if (noMatch) {
      return ActionButton(
        'Изменить ввод',
        () => onEdit(input),
        icon: Icons.edit_outlined,
      );
    }
    if (hint != null) {
      final group = episode.catalog.signals[hint.signalId]?.group;
      return ActionButton(
        group == null ? 'Выбрать ситуацию' : 'Открыть раздел «$group»',
        () => onClarify(hint.signalId),
      );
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
    final count = wide(context) ? 5 : 2;
    final cue = seen.take(count).join(' · ');
    final extra = seen.length > count ? ' · ещё ${seen.length - count}' : '';
    Widget line(IconData icon, String name, String text) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: context.accent, semanticLabel: name),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: detail.copyWith(color: ink)),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (situation != null)
            line(Icons.place_outlined, 'Ситуация', situation),
          if (situation != null && seen.isNotEmpty) const SizedBox(height: 6),
          if (seen.isNotEmpty)
            line(Icons.visibility_outlined, 'Замечено', '$cue$extra'),
        ],
      ),
    );
  }
}

class _QuickAnswers extends StatelessWidget {
  const _QuickAnswers({
    required this.episode,
    required this.input,
    required this.onAnswer,
    required this.contexts,
    required this.onEdit,
  });
  final List<String> contexts;
  final VoidCallback onEdit;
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
          for (final key in contexts.take(4))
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
        TextButton(
          onPressed: answer == null ? null : onEdit,
          child: const Text('Не знаю'),
        ),
      ],
    );
  }
}

class _Verdict extends StatelessWidget {
  const _Verdict(
    this.item, {
    this.titleStyle = section,
    this.onCompare,
    this.otherCount = 0,
  });
  final VoidCallback? onCompare;
  final int otherCount;
  final Hypothesis item;
  final TextStyle titleStyle;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(item.rule.title, style: titleStyle),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConfidenceBadge(item.confidence),
            if (onCompare != null)
              TextButton.icon(
                key: const ValueKey('compare'),
                icon: const Icon(Icons.arrow_downward_rounded, size: 17),
                label: Text(otherCount == 1 ? 'Ещё версия' : 'Ещё $otherCount'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  textStyle: label.copyWith(fontSize: 14),
                ),
                onPressed: onCompare,
              ),
          ],
        ),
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
              'Спасибо! При следующем разборе похожей ситуации мы учтём ваш отзыв. Уверенность от этого не изменится.',
              style: detail.copyWith(color: context.accent),
            ),
          ),
        ],
      ],
    );
  }
}
