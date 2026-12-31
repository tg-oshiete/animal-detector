import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/adaptation.dart' show Tally;
import '../domain/analysis.dart';
import '../domain/catalog.dart';
import '../domain/notebook.dart';
import '../domain/observation.dart';
import '../ui/paper.dart';

class _Section extends StatelessWidget {
  const _Section(this.title, this.icon, this.children, {this.summary});

  final String? summary;

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const border = Border(bottom: BorderSide(color: rule));
    return ExpansionTile(
      shape: border,
      collapsedShape: border,
      tilePadding: EdgeInsets.zero,
      minTileHeight: 56,
      iconColor: context.accent,
      collapsedIconColor: context.accent,
      leading: Icon(icon, size: 20),
      title: Text(title, style: label),
      subtitle: summary == null ? null : Text(summary!, style: detail),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      childrenPadding: const EdgeInsets.only(bottom: 16),
      children: children,
    );
  }
}

class Evidence extends StatelessWidget {
  const Evidence({
    super.key,
    required this.episode,
    required this.hypothesis,
    this.currentTally,
    required this.openLink,
  });

  final Episode episode;
  final Hypothesis hypothesis;
  final Tally? currentTally;
  final Future<bool> Function(Uri) openLink;

  @override
  Widget build(BuildContext context) {
    final rule = hypothesis.rule;
    final facts = <Source, List<Fact>>{};
    for (final fact in rule.facts) {
      (facts[fact.source] ??= []).add(fact);
    }
    final author = facts.keys.first.author;
    final first = author.contains(', ') && !author.contains('et al.')
        ? '${author.split(', ').first.split(' ').last} и соавт.'
        : author;
    final byline = facts.length == 1
        ? first
        : '$first · ещё ${facts.length - 1}';
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(rule.scope, style: body),
          ),
        ),
        _Section('Почему', Icons.fact_check_outlined, [
          _Explanation(episode, hypothesis, currentTally),
        ]),
        _Section('Источники', Icons.menu_book_outlined, [
          for (final entry in facts.entries)
            _Citation(
              key: ValueKey(entry.key),
              source: entry.key,
              facts: entry.value,
              openLink: openLink,
            ),
        ], summary: byline),
      ],
    );
  }
}

class _Explanation extends StatelessWidget {
  const _Explanation(this.episode, this.hypothesis, this.currentTally);

  final Episode episode;
  final Hypothesis hypothesis;
  final Tally? currentTally;

  @override
  Widget build(BuildContext context) {
    final catalog = episode.catalog;
    final check = hypothesis.assessment;
    final tally = hypothesis.tally;
    final current = currentTally ?? tally;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Ситуация подходит', style: label),
        Text(catalog.contexts[hypothesis.key.context]!, style: body),
        for (final role in [Role.mandatory, Role.optional]) ...[
          const SizedBox(height: 16),
          Text(
            role == Role.mandatory
                ? 'Обязательные признаки'
                : 'Дополнительные признаки',
            style: label,
          ),
          for (final part in check.contributions.where((p) => p.role == role))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _Detail(
                      catalog.signals[part.id]!.label,
                      presenceLabel(part.value),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${part.earned} / ${part.weight}',
                    semanticsLabel: 'Вес ${part.earned} из ${part.weight}',
                    style: label.copyWith(color: context.accent),
                  ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 16),
        const Text('Как определена уверенность', style: label),
        Text(
          'Сумма весов совпавших признаков — ${check.matched} из ${check.total}. '
          'Получается ${check.matched} ÷ ${check.total} × 100 = ${points(hypothesis.score)}.',
          style: body,
        ),
        const SizedBox(height: 8),
        const Text(
          'Для показа версии нужно хотя бы $minimumScore баллов. '
          'До $highScore баллов уверенность средняя, начиная с $highScore — высокая. '
          'Это мера совпадения с правилом. Вероятность эмоции по ней определить нельзя.',
          style: detail,
        ),
        const SizedBox(height: 16),
        const Text('Как отзывы влияют на порядок', style: label),
        Text(
          'На момент разбора «Полезно» — ${tally.helpful}, «Не подошло» — ${tally.unhelpful}. '
          'Поправка ${signed(tally.adjustment)} даёт ${points(hypothesis.rankScore)} для сортировки. '
          'Без отзывов место № ${hypothesis.basePosition}.',
          style: body,
        ),
        if (current.helpful != tally.helpful ||
            current.unhelpful != tally.unhelpful) ...[
          const SizedBox(height: 8),
          Text(
            'Сейчас «Полезно» — ${current.helpful}, «Не подошло» — ${current.unhelpful}. '
            'При повторе для этой версии в той же ситуации поправка составит ${signed(current.adjustment)}.',
            style: body.copyWith(color: context.accent),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          'Веса заданы в приложении. Версия правила ${check.rule.version}, '
          'каталога ${episode.result.catalogVersion}.',
          style: detail,
        ),
      ],
    );
  }
}

class _Citation extends StatefulWidget {
  const _Citation({
    super.key,
    required this.source,
    required this.facts,
    required this.openLink,
  });

  final Source source;
  final List<Fact> facts;
  final Future<bool> Function(Uri) openLink;

  @override
  State<_Citation> createState() => _CitationState();
}

class _CitationState extends State<_Citation> {
  bool _openFailed = false;
  bool _copyFailed = false;

  Future<void> _open() async {
    bool opened;
    try {
      opened = await widget.openLink(widget.source.url);
    } catch (_) {
      opened = false;
    }
    if (mounted) setState(() => _openFailed = !opened);
  }

  Future<void> _copy() async {
    try {
      await Clipboard.setData(
        ClipboardData(text: widget.source.url.toString()),
      );
    } catch (_) {
      if (mounted) setState(() => _copyFailed = true);
      return;
    }
    if (!mounted) return;
    setState(() => _copyFailed = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Ссылка скопирована')));
  }

  @override
  Widget build(BuildContext context) {
    final source = widget.source;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Text(source.author, style: label),
        Row(
          children: [
            Expanded(
              child: Semantics(
                link: true,
                child: InkWell(
                  onTap: _open,
                  child: Container(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Text(
                      source.title,
                      style: body.copyWith(
                        color: context.accent,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Some browsers hide a blocked popup from the calling page.
            IconButton(
              tooltip: 'Скопировать ссылку',
              onPressed: _copy,
              color: context.accent,
              icon: const Icon(Icons.copy_outlined, size: 20),
            ),
          ],
        ),
        if (_openFailed || _copyFailed) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              _copyFailed
                  ? 'Не удалось скопировать ссылку. Выделите адрес вручную.'
                  : 'Ссылка не открылась. Скопируйте адрес или попробуйте ещё раз.',
              style: body,
            ),
          ),
          SelectableText(source.url.toString(), style: detail),
          if (_openFailed)
            TextButton(onPressed: _open, child: const Text('Повторить')),
        ],
        Text(
          'Версия ${source.version} · Дата обращения ${source.accessed}',
          style: detail,
        ),
        for (final fact in widget.facts) ...[
          const SizedBox(height: 12),
          Text(fact.section, style: detail),
          Text(fact.summary, style: body),
        ],
      ],
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.label, this.description);

  final String label;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: body),
        Text(description, style: detail),
      ],
    );
  }
}

class ObservationDetails extends StatelessWidget {
  const ObservationDetails({super.key, required this.episode});

  final Episode episode;

  String _origin(SignalValue value) {
    final source = switch (value.origin) {
      Origin.manual => 'Вручную',
      Origin.example => 'Пример',
      Origin.pose => 'Поза',
    };
    final original = presenceLabel(value.original);
    return value.correction == null
        ? '$source · $original'
        : '$source · $original → ${presenceLabel(value.effective)} (ваша правка)';
  }

  @override
  Widget build(BuildContext context) {
    final input = episode.result.input;
    final catalog = episode.catalog;
    return _Section('Ваши наблюдения', Icons.edit_note_outlined, [
      Text(catalog.label, style: label),
      Text(
        catalog.contexts[input.context] ?? 'Ситуация не выбрана',
        style: body,
      ),
      for (final entry in input.signals.entries)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: _Detail(
            catalog.signals[entry.key]!.label,
            _origin(entry.value),
          ),
        ),
      if (input.signals.length < catalog.signals.length) ...[
        const SizedBox(height: 12),
        const Text('Для остальных признаков принято «Не видно».'),
      ],
    ]);
  }
}

class Exclusions extends StatelessWidget {
  const Exclusions({super.key, required this.episode});

  final Episode episode;

  Widget _entry(Assessment check) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 4),
    child: _Detail(check.rule.title, _reason(check)),
  );

  String _reason(Assessment check) {
    final catalog = episode.catalog;
    String label(String id) => '«${catalog.signals[id]!.label}»';
    return switch (check.decision) {
      Decision.contextMissing => 'Ситуация не выбрана.',
      Decision.otherContext =>
        'Другая ситуация. Правило применимо при условии ${check.rule.contexts.map((id) => '«${catalog.contexts[id]}»').join(' или ')}.',
      Decision.contradiction =>
        check.conflicts
            .map(
              (p) => p.role == Role.exclusion
                  ? 'Противоречит наблюдению ${label(p.id)}.'
                  : 'Отсутствует обязательный признак ${label(p.id)}.',
            )
            .join(' '),
      Decision.incomplete =>
        'Не видно обязательных признаков — ${check.missing.where((p) => p.role == Role.mandatory).map((p) => label(p.id)).join(', ')}.',
      Decision.belowThreshold =>
        'Совпадение ${points(check.score!)} ниже порога $minimumScore.',
      Decision.admitted => throw StateError('Версия допущена'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final excluded =
        episode.result.assessments
            .where((a) => a.decision != Decision.admitted)
            .toList()
          ..sort((a, b) {
            // Put near matches first and keep all other checks available below.
            final byMatch = (b.matched * a.total).compareTo(
              a.matched * b.total,
            );
            return byMatch != 0 ? byMatch : a.rule.id.compareTo(b.rule.id);
          });
    if (excluded.isEmpty) return const SizedBox.shrink();
    return _Section(
      'Почему не подошли другие версии',
      Icons.filter_alt_outlined,
      [
        for (final check in excluded.take(5)) _entry(check),
        if (excluded.length > 5)
          _Section(
            'Остальные версии (${excluded.length - 5})',
            Icons.list_alt_rounded,
            [for (final check in excluded.skip(5)) _entry(check)],
          ),
      ],
    );
  }
}
