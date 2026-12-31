import 'dart:io';

import 'package:animal_detector/data/catalog_reader.dart';
import 'package:animal_detector/domain/analysis.dart';
import 'package:animal_detector/domain/catalog.dart';
import 'package:animal_detector/domain/observation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Map<Species, Catalog> catalogs;

  setUpAll(() async {
    catalogs = await loadCatalogs((path) => File(path).readAsString());
  });

  for (final (species, context, seen, expected) in [
    (Species.dog, 'dog.pair_play', 'dog.bow', 'dog.pause'),
    (Species.cat, 'cat.window', 'cat.stare', 'cat.sway'),
    (
      Species.rabbit,
      'rabbit.noise',
      'rabbit.ears_forward',
      'rabbit.fixed_gaze',
    ),
  ]) {
    test('Уточнение про $seen учитывает его роль в правиле', () {
      final catalog = catalogs[species]!;
      final input = Observation(
        species: species,
        context: context,
      ).answer(seen, Presence.seen);
      final result = analyze(catalog, input);
      expect(result.clarification?.signalId, expected);
      expect(suggestedSignals(catalog, result).first, expected);
    });
  }

  test('Нет подхода кошки — оснований для приветствия не осталось', () {
    final cat = catalogs[Species.cat]!;
    final input = cat.examples['cat.refusal']!.input.answer(
      'cat.approach',
      Presence.absent,
    );
    final result = analyze(cat, input);
    expect(result.primary, isNull);
    expect(result.clarification!.signalId, isNull);
    expect(result.clarification!.question, contains('объяснений нет'));
    expect(suggestedContexts(cat, result), isEmpty);
    expect(suggestedSignals(cat, result), isEmpty);
  });

  test('Другая ситуация помогает объяснить стойку кролика', () {
    final rabbit = catalogs[Species.rabbit]!;
    final input = rabbit.examples['rabbit.refusal']!.input.answer(
      'rabbit.fixed_gaze',
      Presence.absent,
    );
    final result = analyze(rabbit, input);
    expect(result.primary, isNull);
    expect(result.clarification!.signalId, isNull);
    final contexts = suggestedContexts(rabbit, result);
    expect(contexts, contains('rabbit.food'));
    expect(contexts, isNot(contains('rabbit.noise')));
    expect(suggestedSignals(rabbit, result), isEmpty);
  });

  for (final species in Species.values) {
    test('Вопросы для ${species.name} не уводят от исходного признака', () {
      final catalog = catalogs[species]!;
      for (final context in catalog.contexts.keys) {
        final empty = Observation(species: species, context: context);
        for (final seen in catalog.signals.keys) {
          void check(Observation input) {
            final result = analyze(catalog, input);
            final id = result.clarification?.signalId;
            if (id == null) return;
            final reason = '$seen, $context → $id';
            expect(input.presence(id), Presence.unknown, reason: reason);
            expect(blockers(catalog, input, id), isEmpty, reason: reason);
            expect(suggestedSignals(catalog, result).first, id, reason: reason);
            final relevant = result.assessments.where(
              (a) =>
                  a.matched > 0 &&
                  a.rule.contexts.contains(context) &&
                  a.conflicts.isEmpty &&
                  a.missing.any((p) => p.id == id),
            );
            expect(relevant, isNotEmpty, reason: reason);
            check(input.answer(id, Presence.absent));
            check(input.answer(id, Presence.seen));
          }

          check(empty.answer(seen, Presence.seen));
        }
      }
    });
  }
}
