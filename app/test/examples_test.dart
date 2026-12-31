import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:animal_detector/data/catalog_reader.dart';
import 'package:animal_detector/domain/adaptation.dart';
import 'package:animal_detector/domain/analysis.dart';
import 'package:animal_detector/domain/catalog.dart';
import 'package:animal_detector/domain/observation.dart';
import 'package:flutter_test/flutter_test.dart';

List<Object?> summary(Analysis a) => [
  a.ambiguous,
  a.clarification,
  a.catalogVersion,
  for (final item in a.ranked)
    (item.rule.id, item.basePosition, item.rankScore, item.confidence),
  for (final check in a.assessments)
    [
      check.rule.id,
      check.decision,
      check.score,
      check.total,
      check.matched,
      for (final p in check.contributions)
        (p.id, p.role, p.value, p.earned, p.weight),
    ],
];

void main() {
  late Map<Species, Catalog> catalogs;
  late Catalog dog, cat;
  setUpAll(() async {
    catalogs = await loadCatalogs((path) => File(path).readAsString());
    dog = catalogs[Species.dog]!;
    cat = catalogs[Species.cat]!;
  });

  for (final (species, winner, second, firstScore, secondScore, question) in [
    (Species.dog, 'dog.resume_play', 'dog.excitement', 80, 75, 'dog.pause'),
    (
      Species.cat,
      'cat.greeting',
      'cat.attention',
      100,
      400 / 6,
      'cat.approach',
    ),
    (
      Species.rabbit,
      'rabbit.alert',
      'rabbit.survey',
      100,
      500 / 7,
      'rabbit.fixed_gaze',
    ),
  ]) {
    test('${species.name} • две обоснованные версии с источниками', () {
      final catalog = catalogs[species]!;
      final input = catalog.examples['${species.name}.result']!.input;
      final result = analyze(catalog, input);
      expect(result.primary!.rule.id, winner);
      expect(result.primary!.score, firstScore);
      expect(result.alternatives.single.rule.id, second);
      expect(result.alternatives.single.score, secondScore);
      expect(result.clarification, isNull);
      expect(result.ambiguous, species == Species.dog);
      for (final item in result.ranked) {
        expect(item.rule.version, greaterThanOrEqualTo(1));
        expect(item.rule.facts, isNotEmpty);
        expect(
          item.rule.facts.every((fact) => fact.source.version >= 1),
          isTrue,
        );
      }
    });

    test('${species.name} • отказ с вопросом о недостающем признаке', () {
      final catalog = catalogs[species]!;
      final result = analyze(
        catalog,
        catalog.examples['${species.name}.refusal']!.input,
      );
      expect(result.ranked, isEmpty);
      expect(result.primary, isNull);
      expect(result.clarification, (
        signalId: question,
        question: catalog.signals[question]!.question,
      ));
    });

    test(
      '${species.name} • ручной ввод, повтор и перестановка правил эквивалентны',
      () {
        final catalog = catalogs[species]!;
        final json = jsonDecode(
          File('assets/knowledge/${species.name}.json').readAsStringSync(),
        );
        final random = Random(42);
        for (final example in catalog.examples.values) {
          final input = example.input;
          final expected = summary(analyze(catalog, input));
          final manual = Observation(
            species: species,
            context: input.context,
            signals: input.signals.map(
              (id, v) => MapEntry(id, SignalValue(v.effective)),
            ),
          );
          expect(summary(analyze(catalog, input)), expected);
          expect(summary(analyze(catalog, manual)), expected);
          for (var i = 0; i < 10; i++) {
            (json['rules'] as List).shuffle(random);
            expect(
              summary(analyze(readCatalog(jsonEncode(json)), input)),
              expected,
            );
          }
        }
      },
    );
  }

  for (final (species, first, second) in [
    (Species.rabbit, 'rabbit.reared', 'rabbit.crouched'),
    (Species.rabbit, 'rabbit.ears_forward', 'rabbit.ears_flat'),
    (Species.cat, 'cat.ears_forward', 'cat.ears_flat'),
    (Species.dog, 'dog.loose', 'dog.stiff'),
  ]) {
    test('Несовместимые ответы $first и $second требуют уточнения', () {
      final catalog = catalogs[species]!;
      final input = catalog.examples['${species.name}.result']!.input
          .withSignal(first, const SignalValue(Presence.seen))
          .withSignal(second, const SignalValue(Presence.seen));
      final result = analyze(catalog, input);
      expect(result.ranked, isEmpty);
      expect(result.clarification!.signalId, first);
      for (final id in [first, second]) {
        expect(
          result.clarification!.question,
          contains(catalog.signals[id]!.label),
        );
      }
      for (final value in [Presence.unknown, Presence.absent]) {
        final fixed = input.withSignal(second, SignalValue(value));
        expect(analyze(catalog, fixed).primary, isNotNull);
      }
    });
  }

  test('Пауза обязательна, даже если остальные признаки дали бы 70', () {
    final input = dog.examples['dog.refusal']!.input.withSignal(
      'dog.chase',
      const SignalValue(Presence.seen),
    );
    Assessment play(Observation input) => analyze(
      dog,
      input,
    ).assessments.singleWhere((a) => a.rule.id == 'dog.resume_play');
    final unknown = play(input);
    expect(unknown.matched, 7);
    expect(unknown.score, isNull);
    expect(unknown.decision, Decision.incomplete);
    expect(unknown.missing.single.id, 'dog.pause');
    expect(unknown.conflicts, isEmpty);
    final negative = play(
      input.withSignal('dog.pause', const SignalValue(Presence.absent)),
    );
    expect(negative.decision, Decision.contradiction);
    expect(negative.conflicts.single.id, 'dog.pause');
    expect(negative.missing, isEmpty);
    expect(negative.absent.single.id, 'dog.pause');
  });

  test('Вклад каждого признака, отсутствие и неизвестность различимы', () {
    final input = cat.examples['cat.result']!.input;
    final check = analyze(cat, input).alternatives.single.assessment;
    expect(check.absent.single.id, 'cat.purr');
    expect(check.missing.single.id, 'cat.follows');
    expect(check.conflicts, isEmpty);
    expect(check.contributions.map((p) => p.earned), [
      2,
      2,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
    ]);
    expect(check.total, 6);
    expect(check.matched, 4);
    expect(input.presence('cat.follows'), Presence.unknown);
    expect(input.presence('cat.purr'), Presence.absent);
  });

  test('Противоречие блокирует правило. Правка не затирает оригинал', () {
    final original = dog.examples['dog.result']!.input;
    final value = original.signals['dog.tucked']!;
    final corrected = original.withSignal(
      'dog.tucked',
      value.corrected(Presence.seen),
    );
    final result = analyze(dog, corrected);
    final play = result.assessments.singleWhere(
      (a) => a.rule.id == 'dog.resume_play',
    );
    expect(play.decision, Decision.contradiction);
    expect(play.conflicts.single.id, 'dog.tucked');
    expect(play.score, isNull);
    expect(result.primary, isNull);
    expect(corrected.signals['dog.tucked']!.origin, Origin.example);
    expect(corrected.signals['dog.tucked']!.original, Presence.absent);
    expect(corrected.presence('dog.tucked'), Presence.seen);
    expect(original.presence('dog.tucked'), Presence.absent);
    expect(
      value.corrected(Presence.unknown).corrected(null).effective,
      Presence.absent,
    );
  });

  test('При той же позе ситуация отсекает неподходящую версию', () {
    for (final (catalog, id) in [
      (dog, 'dog.context'),
      (cat, 'cat.changed_context'),
    ]) {
      final original =
          catalog.examples['${catalog.species.name}.result']!.input;
      final other = catalog.examples[id]!.input;
      final before = analyze(catalog, original);
      final after = analyze(catalog, original.withContext(other.context));
      expect(summary(after), summary(analyze(catalog, other)));
      expect(after.ranked.single.rule.id, before.alternatives.single.rule.id);
      expect(after.ranked.single.score, before.alternatives.single.score);
      expect(
        after.assessments
            .singleWhere((a) => a.rule.id == before.primary!.rule.id)
            .decision,
        Decision.otherContext,
      );
    }
  });

  test('Пустой ввод требует ситуации. Смена вида очищает ввод и профиль', () {
    final input = dog.examples['dog.result']!.input;
    final changed = Observation(
      species: Species.dog,
      profile: 'first',
      signals: input.signals,
      context: input.context,
    ).changeSpecies(Species.cat);
    expect(changed.profile, 'default');
    expect(changed.signals, isEmpty);
    expect(changed.context, isNull);
    final empty = analyze(cat, changed);
    expect(empty.primary, isNull);
    expect(empty.clarification!.signalId, isNull);
    expect(empty.clarification!.question, contains('ситуацию'));
    expect(
      analyze(cat, changed.withContext('cat.reunion')).clarification!.signalId,
      isNotNull,
    );
    expect(() => analyze(cat, input), throwsArgumentError);
    expect(
      () => analyze(cat, changed.withContext('dog.pair_play')),
      throwsArgumentError,
    );
    expect(
      () => analyze(
        cat,
        changed.withSignal('dog.bow', const SignalValue(Presence.seen)),
      ),
      throwsArgumentError,
    );
  });

  test('Пример с равным соответствием, голосом и сбросом', () {
    final input = cat.examples['cat.close']!.input;
    final before = analyze(cat, input);
    expect(before.ambiguous, isTrue);
    expect(before.primary!.rule.id, 'cat.attention');
    final greeting = before.alternatives.single;
    final state = const Adaptation().rate(
      greeting.vote('episode', Rating.helpful),
    );
    final after = analyze(cat, input, adaptation: state);
    expect(after.primary!.rule.id, 'cat.greeting');
    expect(after.primary!.basePosition, 2);
    expect(after.reordered, isTrue);
    expect(after.ambiguous, isTrue);
    expect(after.primary!.score, 500 / 6);
    expect(after.primary!.rankScore, 500 / 6 + 2);
    expect(after.primary!.confidence, greeting.confidence);
    expect(after.primary!.rule.facts, greeting.rule.facts);
    expect(after.primary!.tally.helpful, 1);
    expect(greeting.tally.adjustment, 0);
    expect(before.primary!.rule.id, 'cat.attention');
    expect(
      summary(analyze(cat, input, adaptation: state.reset())),
      summary(before),
    );
    expect(after.primary!.tally.adjustment, 2);
    expect(() => after.ranked.clear(), throwsUnsupportedError);
    expect(() => after.input.signals.clear(), throwsUnsupportedError);
  });
}
