import 'adaptation.dart';
import 'catalog.dart';
import 'observation.dart';

const _minimumScore = 50;
const _highScore = 75;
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
        100 * (matched + remaining) >= _minimumScore * total;
  }
}

class Hypothesis {
  Hypothesis._(this.assessment, this.key, this.tally, this.basePosition)
    : confidence = assessment.score! >= _highScore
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

/// A null signalId points to the situation selector.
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
  final decision = score >= _minimumScore
      ? Decision.admitted
      : Decision.belowThreshold;
  return Assessment._(rule, decision, parts, matched, total, score);
}

// Compare the weighted fractions before division. Rounding each to a double
// can break ties after feedback or put a gap of exactly five over the limit.
int _compareScores(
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
  final byScore = _compareScores(b, a);
  return byScore != 0 ? byScore : a.rule.id.compareTo(b.rule.id);
}

bool _closeScores(Assessment first, Assessment second) =>
    _compareScores(first, second, adjustmentB: _ambiguityMargin) <= 0;

Clarification _clarify(Catalog catalog, List<Assessment> assessments) {
  if (assessments.first.decision == Decision.contextMissing) {
    return (
      signalId: null,
      question: 'Что происходило в момент наблюдения? Выберите ситуацию.',
    );
  }

  // Prefer a plausible rule with the fewest missing prerequisites. A confirmed
  // conflict is worth rechecking only when no unblocked rule can be completed.
  final options = assessments
      .where((a) => a.decision != Decision.otherContext)
      .toList();
  int gaps(Assessment a) =>
      a.missing.where((p) => p.role == Role.mandatory).length;
  options.sort((a, b) {
    if (a.canComplete != b.canComplete) return a.canComplete ? -1 : 1;
    final byConflicts = a.conflicts.length.compareTo(b.conflicts.length);
    if (byConflicts != 0) return byConflicts;
    final byGaps = gaps(a).compareTo(gaps(b));
    if (byGaps != 0) return byGaps;
    return _byMatch(a, b);
  });
  for (final option in options) {
    final candidates = option.canComplete
        ? option.missing
        : option.conflicts.isNotEmpty
        ? option.conflicts
        : option.absent;
    final part = candidates.firstOrNull;
    if (part != null) {
      final prompt = catalog.signals[part.id]!.question;
      final recheck = part.value != Presence.unknown;
      return (
        signalId: part.id,
        question: recheck ? 'Проверьте наблюдение. $prompt' : prompt,
      );
    }
  }
  return (
    signalId: null,
    question: 'В какой ситуации вы заметили эти признаки?',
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
    final byRank = _compareScores(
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
    clarification: admitted.isEmpty ? _clarify(catalog, checks) : null,
  );
}
