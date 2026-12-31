enum Species { dog, cat, rabbit }

enum Presence { seen, absent, unknown }

enum Origin { manual, example, pose }

/// The original value survives a manual correction, even a correction to unknown.
class SignalValue {
  const SignalValue(
    this.original, {
    this.origin = Origin.manual,
    this.correction,
  });

  final Presence original;
  final Origin origin;
  final Presence? correction;

  Presence get effective => correction ?? original;

  SignalValue corrected(Presence? value) =>
      SignalValue(original, origin: origin, correction: value);
}

class Observation {
  Observation({
    required this.species,
    this.context,
    Map<String, SignalValue> signals = const {},
    this.profile = 'default',
  }) : signals = Map.unmodifiable(signals) {
    if (profile.trim().isEmpty) throw ArgumentError.value(profile, 'profile');
  }

  final Species species;
  final String? context;
  final Map<String, SignalValue> signals;
  final String profile;

  Presence presence(String id) => signals[id]?.effective ?? Presence.unknown;

  Observation answer(String id, Presence value) {
    final prior = signals[id];
    if (prior == null && value == Presence.unknown) return this;
    final next = prior == null
        ? SignalValue(value)
        : prior.corrected(prior.original == value ? null : value);
    return withSignal(id, next);
  }

  Observation changeSpecies(Species next) =>
      next == species ? this : Observation(species: next);

  Observation withContext(String? next) => Observation(
    species: species,
    context: next,
    signals: signals,
    profile: profile,
  );

  Observation withSignal(String id, SignalValue value) => Observation(
    species: species,
    context: context,
    signals: {...signals, id: value},
    profile: profile,
  );
}
