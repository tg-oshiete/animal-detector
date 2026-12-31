import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    required this.openLink,
  });

  final Episode episode;
  final Hypothesis hypothesis;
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
          _Explanation(episode, hypothesis),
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
  const _Explanation(this.episode, this.hypothesis);

  final Episode episode;
  final Hypothesis hypothesis;

  String? _feedback() {
    final result = episode.result;
    if (!result.reordered) return null;
    final place = hypothesis.basePosition;
    if (result.ranked[place - 1] == hypothesis) return null;
    final original = 'Без отзывов эта версия была бы на $place-м месте.';
    final votes = hypothesis.tally;
    if (votes.adjustment == 0) {
      return '$original На порядок повлияли ваши отзывы о других версиях.';
    }

    String times(int n) {
      final few = n % 10 >= 2 && n % 10 <= 4 && (n % 100 < 12 || n % 100 > 14);
      return few ? '$n раза' : '$n раз';
    }

    final choices = [
      if (votes.helpful > 0) '«Полезно» ${times(votes.helpful)}',
      if (votes.unhelpful > 0) '«Не подошло» ${times(votes.unhelpful)}',
    ];
    return '$original В прошлых разборах этой ситуации вы выбрали для неё ${choices.join(' и ')}.';
  }

  String _confidence(int seen, bool complete) {
    if (hypothesis.confidence == Confidence.high) {
      return complete
          ? 'Вы заметили все характерные признаки. Даже в этом случае у поведения могут быть разные причины.'
          : 'Вы заметили главные признаки. Даже без остальных деталей эта версия хорошо объясняет поведение.';
    }
    return seen == 1
        ? 'Пока в пользу этой версии говорит один признак. У него могут быть разные причины.'
        : 'Несколько признаков подходят. Другие детали помогли бы отличить эту версию от похожих объяснений.';
  }

  @override
  Widget build(BuildContext context) {
    final catalog = episode.catalog;
    final check = hypothesis.assessment;
    final seen = [
      for (final part in check.contributions)
        if (part.role != Role.exclusion && part.value == Presence.seen)
          catalog.signals[part.id]!.label,
    ];
    final differences = [
      for (final part in check.absent)
        'Вы ответили «Нет» на вопрос «${catalog.signals[part.id]!.question}»',
    ];
    final unknown = <String>[];
    for (final part in check.missing) {
      final signal = catalog.signals[part.id]!;
      final other = blockers(
        catalog,
        episode.result.input,
        part.id,
      ).firstOrNull;
      if (other == null) {
        unknown.add(signal.question);
      } else {
        // Never suggest a cue that conflicts with the user's own observation.
        differences.add(
          'Вы отметили «${catalog.signals[other]!.label}». Это исключает «${signal.label}» в тот же момент.',
        );
      }
    }
    final high = hypothesis.confidence == Confidence.high;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Что говорит в пользу этой версии', style: label),
        const SizedBox(height: 6),
        Text(catalog.contexts[hypothesis.key.context]!, style: detail),
        for (final signal in seen) _Cue(Icons.check_rounded, signal),
        const SizedBox(height: 16),
        Text(
          high ? 'Почему уверенность высокая' : 'Почему уверенность средняя',
          style: label,
        ),
        const SizedBox(height: 6),
        Text(
          _confidence(seen.length, differences.isEmpty && unknown.isEmpty),
          style: body,
        ),
        if (_feedback() case final explanation?)
          _Cue(Icons.history_rounded, explanation),
        for (final difference in differences)
          _Cue(Icons.remove_rounded, difference),
        if (unknown.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('На что ещё обратить внимание', style: label),
          for (final question in unknown)
            _Cue(Icons.help_outline_rounded, question),
        ],
      ],
    );
  }
}

class _Cue extends StatelessWidget {
  const _Cue(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2, right: 8),
          child: Icon(icon, size: 18, color: context.accent),
        ),
        Expanded(child: Text(text, style: body)),
      ],
    ),
  );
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
        Text('Дата обращения ${source.accessed}', style: detail),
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
        const Text('Остальные признаки вы не отмечали.'),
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
        'Эта версия подходит для другой ситуации — ${check.rule.contexts.map((id) => '«${catalog.contexts[id]}»').join(' или ')}.',
      Decision.contradiction =>
        check.conflicts
            .map(
              (p) => p.role == Role.exclusion
                  ? 'С этой версией не согласуется ваш ответ ${label(p.id)}.'
                  : 'Вы отметили, что этого не было — ${label(p.id)}.',
            )
            .join(' '),
      Decision.incomplete =>
        'Пока неизвестно, было ли такое поведение — ${check.missing.where((p) => p.role == Role.mandatory).map((p) => label(p.id)).join(', ')}.',
      Decision.belowThreshold => 'Для этой версии не хватает наблюдений.',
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
