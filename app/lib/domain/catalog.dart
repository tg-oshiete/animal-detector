import 'observation.dart';

typedef Signal = ({String label, String group, String question});
typedef Example = ({String title, Observation input});

typedef Source = ({
  String id,
  String author,
  String title,
  Uri url,
  String accessed,
  int version,
});

typedef Fact = ({String id, String section, String summary, Source source});

class Rule {
  Rule({
    required this.id,
    required this.version,
    required this.title,
    required this.scope,
    required Iterable<Fact> facts,
    required Iterable<String> contexts,
    required Map<String, int> requiredSignals,
    required Map<String, int> optionalSignals,
    required Iterable<String> excludes,
  }) : facts = List.unmodifiable(facts),
       contexts = Set.unmodifiable(contexts),
       requiredSignals = Map.unmodifiable(requiredSignals),
       optionalSignals = Map.unmodifiable(optionalSignals),
       excludes = Set.unmodifiable(excludes);

  final String id;
  final int version;
  final String title;
  final String scope;
  final List<Fact> facts;
  final Set<String> contexts;
  final Map<String, int> requiredSignals;
  final Map<String, int> optionalSignals;
  final Set<String> excludes;
}

/// Each rule belongs to exactly one species through its catalog.
class Catalog {
  Catalog({
    required this.species,
    required this.version,
    required this.label,
    required Map<String, Signal> signals,
    Iterable<List<String>> exclusive = const [],
    required Map<String, String> contexts,
    required Map<String, Fact> facts,
    required Iterable<Rule> rules,
    required Map<String, Example> examples,
  }) : signals = Map.unmodifiable(signals),
       exclusive = List.unmodifiable(exclusive.map(List<String>.unmodifiable)),
       contexts = Map.unmodifiable(contexts),
       facts = Map.unmodifiable(facts),
       rules = List.unmodifiable(rules),
       examples = Map.unmodifiable(examples);

  final Species species;
  final int version;
  final String label;
  final Map<String, Signal> signals;
  final List<List<String>> exclusive;
  final Map<String, String> contexts;
  final Map<String, Fact> facts;
  final List<Rule> rules;
  final Map<String, Example> examples;
}
