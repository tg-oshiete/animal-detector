import 'dart:convert';

import '../domain/adaptation.dart';
import '../domain/analysis.dart';
import '../domain/catalog.dart';
import '../domain/notebook.dart';
import '../domain/observation.dart';
import 'catalog_reader.dart';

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

String encodeNotebook(Notebook value) {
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

Never _corrupt() => throw const FormatException('Повреждены данные истории');

void _check(bool valid) {
  if (!valid) _corrupt();
}

T _expect<T>(Object? value) => value is T ? value : _corrupt();

String _text(Object? value) {
  final text = _expect<String>(value);
  _check(text.trim().isNotEmpty);
  return text;
}

DateTime _date(Object? value) {
  final date = DateTime.parse(_text(value));
  // DateTime.parse normalizes impossible dates such as February 31.
  _check(date.toUtc().toIso8601String() == value);
  return date.toLocal();
}

T _enum<T extends Enum>(List<T> values, Object? key) =>
    values.firstWhere((item) => item.name == key, orElse: _corrupt);

Iterable<_Row> _rows(Object? value) =>
    _expect<List<Object?>>(value).map(_expect<_Row>);

SignalValue _readValue(_Row row) => SignalValue(
  _enum(Presence.values, row['original']),
  origin: _enum(Origin.values, row['origin']),
  correction: row['correction'] == null
      ? null
      : _enum(Presence.values, row['correction']),
);

Assessment _readAssessment(_Row item, Observation input, Rule rule) {
  final assessment = Assessment.snapshot(
    input: input,
    rule: rule,
    decision: _enum(Decision.values, item['decision']),
    matched: _expect<int>(item['matched']),
    total: _expect<int>(item['total']),
    score: _expect<num?>(item['score'])?.toDouble(),
  );
  // Verify schema 1 evidence without rerunning today's admission thresholds.
  final parts = assessment.contributions;
  _check(
    assessment.total == parts.fold<int>(0, (sum, p) => sum + p.weight) &&
        assessment.matched == parts.fold<int>(0, (sum, p) => sum + p.earned),
  );
  final scored =
      assessment.decision == Decision.admitted ||
      assessment.decision == Decision.belowThreshold;
  _check(scored == (assessment.score != null));
  if (scored) {
    _check(
      rule.contexts.contains(input.context) &&
          assessment.conflicts.isEmpty &&
          !assessment.missing.any((part) => part.role == Role.mandatory) &&
          assessment.score == 100 * assessment.matched / assessment.total,
    );
  }
  return assessment;
}

// Earlier schema 1 builds sorted by double. A mathematical tie can have two
// different rankScore values after rounding. Keep either valid historical
// ordering intact, without applying today's thresholds or later votes.
bool _ordered(List<Hypothesis> items, {required bool adjusted}) {
  var exact = true;
  var legacy = true;
  for (var i = 1; i < items.length; i++) {
    final a = items[i - 1];
    final b = items[i];
    final tie = adjusted
        ? a.basePosition < b.basePosition
        : a.rule.id.compareTo(b.rule.id) < 0;
    bool precedes(int difference) => difference > 0 || difference == 0 && tie;
    final comparison = compareScores(
      a.assessment,
      b.assessment,
      adjustmentA: adjusted ? a.tally.adjustment : 0,
      adjustmentB: adjusted ? b.tally.adjustment : 0,
    );
    final rounded = adjusted
        ? a.rankScore.compareTo(b.rankScore)
        : a.score.compareTo(b.score);
    exact = exact && precedes(comparison);
    legacy = legacy && precedes(rounded);
  }
  return exact || legacy;
}

Episode _readEpisode(_Row row, List<Catalog> catalogs) {
  final index = _expect<int>(row['catalog']);
  _check(index >= 0 && index < catalogs.length);
  final catalog = catalogs[index];
  final context = _text(row['context']);
  final input = Observation(
    species: catalog.species,
    profile: _text(row['profile']),
    context: context,
    signals: _expect<_Row>(row['signals'])
        .map((key, value) => MapEntry(key, _readValue(_expect<_Row>(value)))),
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
    if (rule == null) _corrupt();
    final assessment = _readAssessment(item, input, rule);
    if (assessment.decision == Decision.admitted) admitted.add(id);
    checks[id] = assessment;
  }
  _check(rules.isEmpty && admitted.isNotEmpty);
  final ranked = <Hypothesis>[];
  final positions = <int>{for (var i = 1; i <= admitted.length; i++) i};
  for (final item in _rows(row['ranked'])) {
    final id = _text(item['rule']);
    final position = _expect<int>(item['basePosition']);
    _check(admitted.remove(id) && positions.remove(position));
    final tally = Tally(
      helpful: _expect<int>(item['helpful']),
      unhelpful: _expect<int>(item['unhelpful']),
    );
    final rankScore = _expect<num>(item['rankScore']).toDouble();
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
        confidence: _enum(Confidence.values, item['confidence']),
        rankScore: rankScore,
      ),
    );
  }
  _check(admitted.isEmpty);
  final baseline = [...ranked]
    ..sort((a, b) => a.basePosition.compareTo(b.basePosition));
  _check(
    _ordered(baseline, adjusted: false) && _ordered(ranked, adjusted: true),
  );
  return Episode(
    id: _text(row['id']),
    date: _date(row['date']),
    catalog: catalog,
    result: Analysis.snapshot(
      input: input,
      catalogVersion: catalog.version,
      assessments: checks.values,
      ranked: ranked,
      ambiguous: _expect<bool>(row['ambiguous']),
      clarification: null,
    ),
  );
}

Adjustment _readChange(_Row row) => Adjustment(
  date: _date(row['date']),
  vote: (
    episode: _text(row['episode']),
    rating: _enum(Rating.values, row['rating']),
    key: (
      species: _enum(Species.values, row['species']),
      profile: _text(row['profile']),
      context: _text(row['context']),
      ruleId: _text(row['rule']),
    ),
  ),
  previous: row['previous'] == null
      ? null
      : _enum(Rating.values, row['previous']),
  before: _expect<int>(row['before']),
  after: _expect<int>(row['after']),
  ruleTitle: _text(row['ruleTitle']),
  contextLabel: _text(row['contextLabel']),
);

Notebook decodeNotebook(String raw) {
  final data = _expect<_Row>(jsonDecode(raw));
  if (data['schema'] != 1) {
    throw const FormatException('Неизвестная версия хранилища');
  }
  final catalogs = _expect<List<Object?>>(data['catalogs'])
      .map((item) => readCatalog(_text(item)))
      .toList();
  final episodes = [
    for (final row in _rows(data['episodes'])) _readEpisode(row, catalogs),
  ];
  final changes = _rows(data['changes']).map(_readChange).toList();
  try {
    return Notebook.restore(episodes: episodes, changes: changes);
  } on ArgumentError {
    _corrupt();
  }
}
