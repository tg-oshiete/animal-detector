part of 'notebook.dart';

typedef _Row = Map<String, Object?>;

// Archive a catalog once per distinct revision, not once per episode. Keeping
// the asset format lets us reuse the same validation, including HTTPS checks.
String _catalog(Catalog catalog) {
  final sources = catalog.facts.values.map((fact) => fact.source).toSet();
  return jsonEncode({
    'species': catalog.species.name,
    'version': catalog.version,
    'label': catalog.label,
    if (catalog.exclusive.isNotEmpty) 'exclusive': catalog.exclusive,
    'signals': [
      for (final signal in catalog.signals.entries)
        {
          'id': signal.key,
          'label': signal.value.label,
          'group': signal.value.group,
          'question': signal.value.question,
        },
    ],
    'contexts': [
      for (final entry in catalog.contexts.entries)
        {'id': entry.key, 'label': entry.value},
    ],
    'sources': [
      for (final source in sources)
        {
          'id': source.id,
          'author': source.author,
          'title': source.title,
          'url': source.url.toString(),
          'accessed': source.accessed,
          'version': source.version,
          'facts': [
            for (final fact in catalog.facts.values)
              if (fact.source == source)
                {
                  'id': fact.id,
                  'section': fact.section,
                  'summary': fact.summary,
                },
          ],
        },
    ],
    'rules': [
      for (final rule in catalog.rules)
        {
          'id': rule.id,
          'version': rule.version,
          'title': rule.title,
          'scope': rule.scope,
          'facts': [for (final fact in rule.facts) fact.id],
          'contexts': rule.contexts.toList(),
          'required': rule.requiredSignals,
          'optional': rule.optionalSignals,
          'excludes': rule.excludes.toList(),
        },
    ],
    'examples': [
      for (final entry in catalog.examples.entries)
        {
          'id': entry.key,
          'title': entry.value.title,
          'context': entry.value.input.context,
          'signals': entry.value.input.signals.map(
            (id, value) => MapEntry(id, value.effective.name),
          ),
        },
    ],
  });
}

_Row _episode(Episode episode, int catalog) {
  final result = episode.result;
  final input = result.input;
  return {
    'id': episode.id,
    'date': episode.date.toUtc().toIso8601String(),
    'catalog': catalog,
    'context': input.context,
    'profile': input.profile,
    'signals': {
      for (final entry in input.signals.entries)
        entry.key: {
          'original': entry.value.original.name,
          'origin': entry.value.origin.name,
          'correction': entry.value.correction?.name,
        },
    },
    'assessments': [
      for (final item in result.assessments)
        {
          'rule': item.rule.id,
          'decision': item.decision.name,
          'matched': item.matched,
          'total': item.total,
          'score': item.score,
        },
    ],
    'ambiguous': result.ambiguous,
    'ranked': [
      for (final item in result.ranked)
        {
          'rule': item.rule.id,
          'basePosition': item.basePosition,
          'confidence': item.confidence.name,
          'helpful': item.tally.helpful,
          'unhelpful': item.tally.unhelpful,
          'adjustment': item.tally.adjustment,
          'rankScore': item.rankScore,
        },
    ],
  };
}

_Row _change(Adjustment change) => {
  'date': change.date.toUtc().toIso8601String(),
  'episode': change.vote.episode,
  'species': change.vote.key.species.name,
  'profile': change.vote.key.profile,
  'context': change.vote.key.context,
  'rule': change.vote.key.ruleId,
  'rating': change.vote.rating.name,
  'previous': change.previous?.name,
  'before': change.before,
  'after': change.after,
  'ruleTitle': change.ruleTitle,
  'contextLabel': change.contextLabel,
};

String _encode(Notebook value) {
  final catalogs = <String, int>{};
  final indexes = <Catalog, int>{};
  for (final catalog in value.episodes.map((e) => e.catalog).toSet()) {
    indexes[catalog] = catalogs.putIfAbsent(
      _catalog(catalog),
      () => catalogs.length,
    );
  }
  return jsonEncode({
    'schema': 1,
    'catalogs': catalogs.keys.toList(),
    'episodes': [
      for (final e in value.episodes) _episode(e, indexes[e.catalog]!),
    ],
    'changes': value.changes.map(_change).toList(),
  });
}

void _check(bool valid) {
  if (!valid) throw const FormatException('Повреждены данные истории');
}

String _text(Object? value) {
  _check(value is String && value.trim().isNotEmpty);
  return value as String;
}

Iterable<_Row> _rows(Object? value) => (value as List).cast<_Row>();

SignalValue _readValue(_Row row) => SignalValue(
  Presence.values.byName(_text(row['original'])),
  origin: Origin.values.byName(_text(row['origin'])),
  correction: row['correction'] == null
      ? null
      : Presence.values.byName(_text(row['correction'])),
);

Episode _readEpisode(_Row row, List<Catalog> catalogs) {
  final catalog = catalogs[row['catalog'] as int];
  final context = _text(row['context']);
  final input = Observation(
    species: catalog.species,
    profile: _text(row['profile']),
    context: context,
    signals: (row['signals'] as _Row).map(
      (key, value) => MapEntry(key, _readValue(value as _Row)),
    ),
  );
  _check(
    catalog.contexts.containsKey(context) &&
        input.signals.keys.every(catalog.signals.containsKey),
  );
  final rules = {for (final rule in catalog.rules) rule.id: rule};
  final checks = <String, Assessment>{};
  final admitted = <String>{};
  for (final item in _rows(row['assessments'])) {
    final id = _text(item['rule']);
    final rule = rules.remove(id);
    _check(rule != null);
    final assessment = Assessment.snapshot(
      input: input,
      rule: rule!,
      decision: Decision.values.byName(_text(item['decision'])),
      matched: item['matched'] as int,
      total: item['total'] as int,
      score: (item['score'] as num?)?.toDouble(),
    );
    final scored =
        assessment.decision == Decision.admitted ||
        assessment.decision == Decision.belowThreshold;
    // Verify schema 1 arithmetic against the archived inputs and weights.
    // Keep the original admission decision even if today's thresholds differ.
    final parts = assessment.contributions;
    _check(
      assessment.total == parts.fold<int>(0, (sum, p) => sum + p.weight) &&
          assessment.matched ==
              parts.fold<int>(0, (sum, p) => sum + p.earned) &&
          scored == (assessment.score != null) &&
          (!scored ||
              assessment.score == 100 * assessment.matched / assessment.total),
    );
    if (assessment.decision == Decision.admitted) admitted.add(id);
    checks[id] = assessment;
  }
  _check(rules.isEmpty && admitted.isNotEmpty);
  final ranked = <Hypothesis>[];
  final positions = <int>{for (var i = 1; i <= admitted.length; i++) i};
  for (final item in _rows(row['ranked'])) {
    final id = _text(item['rule']);
    final position = item['basePosition'] as int;
    _check(admitted.remove(id) && positions.remove(position));
    final tally = Tally(
      helpful: item['helpful'] as int,
      unhelpful: item['unhelpful'] as int,
    );
    final rankScore = (item['rankScore'] as num).toDouble();
    _check(
      tally.helpful >= 0 &&
          tally.unhelpful >= 0 &&
          tally.adjustment == item['adjustment'] &&
          rankScore == checks[id]!.score! + tally.adjustment,
    );
    ranked.add(
      Hypothesis.snapshot(
        assessment: checks[id]!,
        key: (
          species: input.species,
          profile: input.profile,
          context: context,
          ruleId: id,
        ),
        tally: tally,
        basePosition: position,
        confidence: Confidence.values.byName(_text(item['confidence'])),
        rankScore: rankScore,
      ),
    );
  }
  _check(admitted.isEmpty);
  return Episode(
    id: _text(row['id']),
    date: DateTime.parse(_text(row['date'])).toLocal(),
    catalog: catalog,
    result: Analysis.snapshot(
      input: input,
      catalogVersion: catalog.version,
      assessments: checks.values,
      ranked: ranked,
      ambiguous: row['ambiguous'] as bool,
      clarification: null,
    ),
  );
}

Adjustment _readChange(_Row row) => Adjustment(
  date: DateTime.parse(_text(row['date'])).toLocal(),
  vote: (
    episode: _text(row['episode']),
    rating: Rating.values.byName(_text(row['rating'])),
    key: (
      species: Species.values.byName(_text(row['species'])),
      profile: _text(row['profile']),
      context: _text(row['context']),
      ruleId: _text(row['rule']),
    ),
  ),
  previous: row['previous'] == null
      ? null
      : Rating.values.byName(_text(row['previous'])),
  before: row['before'] as int,
  after: row['after'] as int,
  ruleTitle: _text(row['ruleTitle']),
  contextLabel: _text(row['contextLabel']),
);

Notebook _decode(String raw) {
  final data = jsonDecode(raw) as _Row;
  if (data['schema'] != 1) {
    throw const FormatException('Неизвестная версия хранилища');
  }
  final catalogs = (data['catalogs'] as List)
      .cast<String>()
      .map(readCatalog)
      .toList();
  final episodes = [
    for (final row in _rows(data['episodes'])) _readEpisode(row, catalogs),
  ];
  final byId = {for (final e in episodes) e.id: e};
  _check(byId.length == episodes.length);

  // Replay only the ratings. No archived analysis is passed to analyze().
  final changes = _rows(data['changes']).map(_readChange).toList();
  var adaptation = const Adaptation();
  for (final change in changes.reversed) {
    final vote = change.vote;
    final episode = byId[vote.episode];
    _check(
      episode == null || episode.result.ranked.any((h) => h.key == vote.key),
    );
    _check(
      _previous(adaptation, vote) == change.previous &&
          change.previous != vote.rating &&
          adaptation.tally(vote.key).adjustment == change.before,
    );
    adaptation = adaptation.rate(vote);
    _check(adaptation.tally(vote.key).adjustment == change.after);
  }
  return Notebook._(
    List.unmodifiable(episodes),
    List.unmodifiable(changes),
    adaptation,
  );
}
