import 'adaptation.dart';
import 'catalog.dart';
import 'observation.dart';

const minimumScore = 50;
const highScore = 75;
const _ambiguityMargin = 5;

enum Role { mandatory, optional, exclusion }

enum Decision {
  contextMissing,
  otherContext,
  contradiction,
  incomplete,
  belowThreshold,
  admitted,
}

enum Confidence { medium, high }

class Contribution {
  const Contribution(this.id, this.role, this.weight, this.value);

  final String id;
  final Role role;
  final int weight;
  final Presence value;

  int get earned => value == Presence.seen ? weight : 0;
  bool get conflicts => switch (role) {
    Role.mandatory => value == Presence.absent,
    Role.optional => false,
    Role.exclusion => value == Presence.seen,
  };
}

class Assessment {
  Assessment._(
    this.rule,
    this.decision,
    this.contributions,
    this.matched,
    this.total,
    this.score,
  );

  /// Reassemble evidence from the archived rule and input, keeping the
  /// original decision even if the current admission criteria change.
  Assessment.snapshot({
    required Observation input,
    required this.rule,
    required this.decision,
    required this.matched,
    required this.total,
    required this.score,
  }) : contributions = _contributions(input, rule);

  final Rule rule;
  final Decision decision;
  final List<Contribution> contributions;
  final int matched;
  final int total;

  /// Unrounded. No score is assigned when a prerequisite fails.
  final double? score;

  Iterable<Contribution> get missing => contributions.where(
    (part) => part.role != Role.exclusion && part.value == Presence.unknown,
  );
  Iterable<Contribution> get absent => contributions.where(
    (part) => part.role != Role.exclusion && part.value == Presence.absent,
  );
  Iterable<Contribution> get conflicts =>
      contributions.where((part) => part.conflicts);

  bool get canComplete {
    final remaining = missing.fold<int>(0, (sum, p) => sum + p.weight);
    return conflicts.isEmpty &&
        100 * (matched + remaining) >= minimumScore * total;
  }
}

class Hypothesis {
  Hypothesis._(this.assessment, this.key, this.tally, this.basePosition)
    : confidence = assessment.score! >= highScore
          ? Confidence.high
          : Confidence.medium,
      rankScore = assessment.score! + tally.adjustment;

  const Hypothesis.snapshot({
    required this.assessment,
    required this.key,
    required this.tally,
    required this.basePosition,
    required this.confidence,
    required this.rankScore,
  });

  final Assessment assessment;
  final FeedbackKey key;
  final Tally tally;
  final int basePosition;
  final Confidence confidence;
  final double rankScore;

  Rule get rule => assessment.rule;
  double get score => assessment.score!;
  Vote vote(String episode, Rating rating) =>
      (episode: episode, key: key, rating: rating);
}

/// With a null signalId either the context needs clarification or the
/// user must edit the input because no related rules remain.
typedef Clarification = ({String? signalId, String question});

class Analysis {
  Analysis.snapshot({
    required this.input,
    required this.catalogVersion,
    required Iterable<Assessment> assessments,
    required Iterable<Hypothesis> ranked,
    required this.ambiguous,
    required this.clarification,
  }) : assessments = List.unmodifiable(assessments),
       ranked = List.unmodifiable(ranked);

  final Observation input;
  final int catalogVersion;
  final List<Assessment> assessments;
  final List<Hypothesis> ranked;
  final bool ambiguous;
  final Clarification? clarification;

  Hypothesis? get primary => ranked.firstOrNull;
  Iterable<Hypothesis> get alternatives => ranked.skip(1);
  bool get reordered =>
      ranked.indexed.any((item) => item.$2.basePosition != item.$1 + 1);
}

List<Contribution> _contributions(Observation input, Rule rule) =>
    List<Contribution>.unmodifiable([
      for (final entry in rule.requiredSignals.entries)
        Contribution(
          entry.key,
          Role.mandatory,
          entry.value,
          input.presence(entry.key),
        ),
      for (final entry in rule.optionalSignals.entries)
        Contribution(
          entry.key,
          Role.optional,
          entry.value,
          input.presence(entry.key),
        ),
      for (final id in rule.excludes)
        Contribution(id, Role.exclusion, 0, input.presence(id)),
    ]);

Assessment _assess(Observation input, Rule rule) {
  final parts = _contributions(input, rule);
  final total = parts.fold<int>(0, (sum, p) => sum + p.weight);
  final matched = parts.fold<int>(0, (sum, p) => sum + p.earned);
  Assessment reject(Decision reason) =>
      Assessment._(rule, reason, parts, matched, total, null);

  if (input.context == null) return reject(Decision.contextMissing);
  if (!rule.contexts.contains(input.context)) {
    return reject(Decision.otherContext);
  }
  if (parts.any((p) => p.conflicts)) return reject(Decision.contradiction);
  if (parts.any(
    (p) => p.role == Role.mandatory && p.value == Presence.unknown,
  )) {
    return reject(Decision.incomplete);
  }
  final score = 100 * matched / total;
  final decision = score >= minimumScore
      ? Decision.admitted
      : Decision.belowThreshold;
  return Assessment._(rule, decision, parts, matched, total, score);
}

// Compare the weighted fractions before division. Rounding each to a double
// can break ties after feedback or put a gap of exactly five over the limit.
int compareScores(
  Assessment a,
  Assessment b, {
  int adjustmentA = 0,
  int adjustmentB = 0,
}) {
  final left = (100 * a.matched + adjustmentA * a.total) * b.total;
  final right = (100 * b.matched + adjustmentB * b.total) * a.total;
  return left.compareTo(right);
}

int _byMatch(Assessment a, Assessment b) {
  final byScore = compareScores(b, a);
  return byScore != 0 ? byScore : a.rule.id.compareTo(b.rule.id);
}

bool _closeScores(Assessment first, Assessment second) =>
    compareScores(first, second, adjustmentB: _ambiguityMargin) <= 0;

Iterable<String> _incompatible(Catalog catalog, String id) sync* {
  for (final group in catalog.exclusive) {
    if (!group.contains(id)) continue;
    for (final other in group) {
      if (other != id) yield other;
    }
  }
}

/// Only positive observations lock other signals. A rule exclusion affects
/// a particular hypothesis and must never prevent an actual observation.
Set<String> blockers(Catalog catalog, Observation input, String id) => {
  for (final other in _incompatible(catalog, id))
    if (input.presence(other) == Presence.seen) other,
};

/// Keep menus, quick answers and suggested follow-ups consistent.
Set<String> _unavailable(Catalog catalog, Observation input) => {
  for (final id in input.signals.keys)
    if (input.presence(id) == Presence.seen) ..._incompatible(catalog, id),
};

bool _possible(Assessment option, Set<String> unavailable) =>
    option.canComplete &&
    !option.rule.requiredSignals.keys.any(unavailable.contains);

/// Choose a useful first question from the most common mandatory signals.
/// Keep separate groups visible in the short list on the form.
List<String> _startingSignals(Catalog catalog, Iterable<Assessment> options) {
  final frequency = <String, int>{};
  for (final option in options) {
    for (final id in option.rule.requiredSignals.keys) {
      frequency[id] = (frequency[id] ?? 0) + 1;
    }
  }
  final ordered = frequency.keys.toList()
    ..sort((a, b) {
      final difference = frequency[b]!.compareTo(frequency[a]!);
      return difference != 0 ? difference : a.compareTo(b);
    });
  final groups = <String>{};
  return <String>{
    for (final id in ordered)
      if (groups.add(catalog.signals[id]!.group)) id,
    ...ordered,
  }.toList();
}

// Prefer an observation central to a rule over an incidental match. A bow
// before play, for instance, calls for a question about the preceding pause
// before asking about a toy that could also be present during a bow.
int _byRelevance(Assessment a, Assessment b) {
  int confirmed(Assessment option) => option.contributions
      .where((p) => p.role == Role.mandatory && p.value == Presence.seen)
      .length;
  final byRequired = confirmed(b).compareTo(confirmed(a));
  if (byRequired != 0) return byRequired;
  return _byMatch(a, b);
}

List<String> _nextSignals(
  Catalog catalog,
  Observation input,
  List<Assessment> assessments,
  Set<String> unavailable,
) {
  final starting = !input.signals.values.any(
    (s) => s.effective == Presence.seen,
  );
  final options = assessments.where(
    (a) =>
        a.decision != Decision.otherContext &&
        (starting || a.matched > 0) &&
        _possible(a, unavailable),
  );
  if (starting) return _startingSignals(catalog, options);
  final related = options.toList()..sort(_byRelevance);
  return <String>{
    for (final role in [Role.mandatory, Role.optional])
      for (final option in related)
        for (final part in option.missing)
          if (part.role == role && !unavailable.contains(part.id)) part.id,
  }.toList();
}

/// Shortcuts only. Suggestions never change the input or the score.
List<String> suggestedSignals(Catalog catalog, Analysis analysis) =>
    _nextSignals(
      catalog,
      analysis.input,
      analysis.assessments,
      _unavailable(catalog, analysis.input),
    );

/// A situation must always be confirmed explicitly, including for a single
/// distinctive signal that would already meet the score threshold.
List<String> suggestedContexts(Catalog catalog, Analysis analysis) {
  final unavailable = _unavailable(catalog, analysis.input);
  final related =
      analysis.assessments
          .where((a) => a.matched > 0 && _possible(a, unavailable))
          .toList()
        ..sort(_byMatch);
  return <String>{for (final a in related) ...a.rule.contexts}.toList();
}

Clarification _clarify(
  Catalog catalog,
  Observation input,
  List<Assessment> assessments,
) {
  if (assessments.first.decision == Decision.contextMissing) {
    return (
      signalId: null,
      question: 'Что происходило в момент наблюдения? Выберите ситуацию.',
    );
  }
  final unavailable = _unavailable(catalog, input);
  final next = _nextSignals(
    catalog,
    input,
    assessments,
    unavailable,
  ).firstOrNull;
  if (next != null) {
    return (signalId: next, question: catalog.signals[next]!.question);
  }
  if (assessments.any(
    (a) =>
        a.decision == Decision.otherContext &&
        a.matched > 0 &&
        _possible(a, unavailable),
  )) {
    return (
      signalId: null,
      question: 'В этой ситуации совпадения нет. Что происходило в момент наблюдения?',
    );
  }
  // An optional cue can be decisive in a custom catalog where the
  // mandatory signals alone do not reach the threshold.
  for (final option in assessments) {
    if (option.decision != Decision.belowThreshold) continue;
    final part = option.absent
        .where((p) => !unavailable.contains(p.id))
        .firstOrNull;
    if (part != null) {
      return (
        signalId: part.id,
        question: 'Проверьте наблюдение. ${catalog.signals[part.id]!.question}',
      );
    }
  }
  return (
    signalId: null,
    question: 'Для этих ответов подходящих объяснений нет. Если заметили что-то ещё, добавьте это в форму.',
  );
}

Analysis analyze(
  Catalog catalog,
  Observation input, {
  Adaptation adaptation = const Adaptation(),
}) {
  if (input.species != catalog.species ||
      (input.context != null && !catalog.contexts.containsKey(input.context)) ||
      input.signals.keys.any((id) => !catalog.signals.containsKey(id))) {
    throw ArgumentError(
      'Вид, ситуация и признаки должны относиться к одному каталогу',
    );
  }
  // Contradictory descriptions of the same instant must be resolved before
  // any rule gets credit for one of them, including optional evidence.
  for (final group in catalog.exclusive) {
    final selected = group.where((id) => input.presence(id) == Presence.seen);
    if (selected.length < 2) continue;
    final labels = selected.map((id) => '«${catalog.signals[id]!.label}»');
    return Analysis.snapshot(
      input: input,
      catalogVersion: catalog.version,
      assessments: const [],
      ranked: const [],
      ambiguous: false,
      clarification: (
        signalId: selected.first,
        question:
            'Что вы видели в один момент? Выберите один вариант из ${labels.join(', ')}.',
      ),
    );
  }
  final checks = catalog.rules.map((r) => _assess(input, r)).toList()
    ..sort((a, b) => a.rule.id.compareTo(b.rule.id));
  final admitted = checks.where((a) => a.decision == Decision.admitted).toList()
    ..sort(_byMatch);

  final ranked = <Hypothesis>[];
  for (final (index, assessment) in admitted.indexed) {
    final key = (
      species: input.species,
      context: input.context!,
      profile: input.profile,
      ruleId: assessment.rule.id,
    );
    ranked.add(Hypothesis._(assessment, key, adaptation.tally(key), index + 1));
  }
  ranked.sort((a, b) {
    final byRank = compareScores(
      a.assessment,
      b.assessment,
      adjustmentA: a.tally.adjustment,
      adjustmentB: b.tally.adjustment,
    );
    return byRank != 0 ? -byRank : a.basePosition.compareTo(b.basePosition);
  });
  // Votes influence display order only. Ambiguity describes the evidence.
  return Analysis.snapshot(
    input: input,
    catalogVersion: catalog.version,
    assessments: checks,
    ranked: ranked,
    ambiguous: admitted.length > 1 && _closeScores(admitted[0], admitted[1]),
    clarification: admitted.isEmpty ? _clarify(catalog, input, checks) : null,
  );
}
