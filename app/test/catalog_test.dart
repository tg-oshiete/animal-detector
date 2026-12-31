import 'dart:convert';
import 'dart:io';

import 'package:animal_detector/data/catalog_reader.dart';
import 'package:animal_detector/domain/analysis.dart';
import 'package:animal_detector/domain/catalog.dart';
import 'package:animal_detector/domain/observation.dart';
import 'package:animal_detector/features/signal_search.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Json = Map<String, dynamic>;

Future<String> _read(String path) => File(path).readAsString();

void main() {
  late Map<Species, Catalog> catalogs;

  setUpAll(() async {
    catalogs = await loadCatalogs(_read);
  });

  test('Для каждого из трёх видов загружается отдельный каталог', () {
    expect(
      catalogs.keys,
      unorderedEquals([Species.dog, Species.cat, Species.rabbit]),
    );
  });

  test('Поиск понимает название вида и бытовые выражения', () {
    for (final (species, query, id) in [
      (Species.cat, 'Кот, хвост трубой', 'cat.tail_up'),
      (Species.dog, 'Пёс гавкает', 'dog.bark'),
      (Species.rabbit, 'кролик встал столбиком', 'rabbit.reared'),
    ]) {
      final results = searchCatalog(catalogs[species]!, query);
      expect(results.map((e) => e.key), contains(id));
      for (final other in Species.values.where((s) => s != species)) {
        expect(searchCatalog(catalogs[other]!, query), isEmpty);
      }
    }
  });

  test('Взгляд кролика сам по себе не усиливает версию о корме', () {
    final catalog = catalogs[Species.rabbit]!;
    final input = Observation(species: Species.rabbit, context: 'rabbit.food')
        .answer('rabbit.reared', Presence.seen)
        .answer('rabbit.tiptoe', Presence.seen);
    final versions = [
      for (final gaze in Presence.values)
        analyze(catalog, input.answer('rabbit.fixed_gaze', gaze)).primary!,
    ];
    expect(versions.map((v) => v.rule.id), everyElement('rabbit.reach'));
    expect(versions.map((v) => v.score).toSet(), hasLength(1));
  });

  test('Круги у ног допускают разные объяснения в зависимости от ситуации', () {
    final catalog = catalogs[Species.rabbit]!;
    final input = catalog.examples['rabbit.dinner']!.input;
    final meal = analyze(catalog, input);
    final food = meal.ranked.singleWhere(
      (h) => h.rule.id == 'rabbit.expect_food',
    );
    expect(food.rule.facts.map((f) => f.id), contains('rabbit.circling_food'));
    expect(meal.ranked.map((h) => h.rule.id), contains('rabbit.courtship'));
    final atHome = analyze(catalog, input.withContext('rabbit.home'));
    expect(atHome.ranked.map((h) => h.rule.id), ['rabbit.courtship']);
  });

  for (final species in Species.values) {
    group(species.name, () {
      test('Правила используют все ситуации, признаки и факты', () {
        final catalog = catalogs[species]!;
        final rules = catalog.rules;
        expect(rules.length, greaterThanOrEqualTo(4));
        final hosts = catalog.facts.values
            .map((f) => f.source.url.host)
            .toSet();
        expect(hosts.length, greaterThanOrEqualTo(2));
        expect(
          rules.expand((r) => r.contexts).toSet(),
          unorderedEquals(catalog.contexts.keys),
        );
        expect(
          rules
              .expand(
                (r) => [
                  ...r.requiredSignals.keys,
                  ...r.optionalSignals.keys,
                  ...r.excludes,
                ],
              )
              .toSet(),
          unorderedEquals(catalog.signals.keys),
        );
        expect(
          rules.expand((r) => r.facts).map((f) => f.id).toSet(),
          unorderedEquals(catalog.facts.keys),
        );
      });

      test(
        'Один признак требует контекста и даёт только среднее соответствие',
        () {
          final catalog = catalogs[species]!;
          final pairs = <(String, String)>{};
          for (final id in catalog.signals.keys) {
            final input = Observation(species: species)
                .answer(id, Presence.seen);
            final empty = analyze(catalog, input);
            expect(empty.ranked, isEmpty);
            final options = suggestedContexts(catalog, empty);
            for (final context in catalog.contexts.keys) {
              final result = analyze(catalog, input.withContext(context));
              if (result.ranked.isEmpty) continue;
              pairs.add((id, context));
              expect(options, contains(context));
              for (final h in result.ranked) {
                expect(h.confidence, Confidence.medium);
                expect(h.rule.requiredSignals.keys, [id]);
                expect(h.rule.facts, isNotEmpty);
              }
            }
          }
          expect(
            pairs.length,
            greaterThanOrEqualTo(switch (species) {
              Species.dog => 25,
              Species.cat => 42,
              Species.rabbit => 29,
            }),
          );
        },
      );

      test('Подсказки не предлагают отмеченный или несовместимый признак', () {
        final catalog = catalogs[species]!;
        for (final group in catalog.exclusive) {
          for (final id in group) {
            final input = Observation(species: species)
                .answer(id, Presence.seen);
            for (final context in catalog.contexts.keys) {
              final result = analyze(catalog, input.withContext(context));
              final suggestions = suggestedSignals(catalog, result);
              expect(
                suggestions.where(group.contains),
                isEmpty,
                reason: '$id, $context',
              );
              expect(
                group.contains(result.clarification?.signalId),
                isFalse,
                reason: '$id, $context',
              );
            }
          }
        }
      });

      test('Готовые наблюдения дают ответ, кроме примера для уточнения', () {
        final catalog = catalogs[species]!;
        for (final entry in catalog.examples.entries) {
          final result = analyze(catalog, entry.value.input);
          expect(
            result.primary == null,
            entry.key.endsWith('.refusal'),
            reason: entry.key,
          );
        }
      });

      test('Полное совпадение даёт 100 в каждой разрешённой ситуации', () {
        final catalog = catalogs[species]!;
        for (final rule in catalog.rules) {
          for (final context in rule.contexts) {
            final input = Observation(
              species: species,
              context: context,
              signals: {
                for (final id in [
                  ...rule.requiredSignals.keys,
                  ...rule.optionalSignals.keys,
                ])
                  id: const SignalValue(Presence.seen),
                for (final id in rule.excludes)
                  id: const SignalValue(Presence.absent),
              },
            );
            final result = analyze(catalog, input);
            final matches = result.ranked.where((h) => h.rule.id == rule.id);
            expect(matches.map((h) => h.score), [
              100,
            ], reason: '${rule.id}, $context');
          }
        }
      });
    });
  }

  test('Верный каталог под чужим именем файла отклоняется', () async {
    final result = loadCatalogs(
      (path) => _read(
        path == 'assets/knowledge/dog.json'
            ? 'assets/knowledge/cat.json'
            : path,
      ),
    );
    await expectLater(result, throwsFormatException);
  });

  group('Неверные данные каталога', () {
    void rejects(String name, void Function(_Json data) mutate) {
      test(name, () async {
        final data =
            jsonDecode(await _read('assets/knowledge/cat.json')) as _Json;
        mutate(data);
        final changed = jsonEncode(data);
        expect(() => readCatalog(changed), throwsFormatException);
      });
    }

    for (final field in [
      'signals',
      'contexts',
      'sources',
      'rules',
      'examples',
    ]) {
      rejects('Повтор ID в $field', (data) {
        final rows = data[field] as List;
        rows.add(rows.first);
      });
    }
    rejects('Повтор ID факта у двух источников', (data) {
      data['sources'][1]['facts'][0]['id'] =
          data['sources'][0]['facts'][0]['id'];
    });
    rejects('Повтор ID между таблицами', (data) {
      data['rules'][0]['id'] = data['signals'][0]['id'];
    });
    rejects('Чужой вид в ID правила', (data) {
      data['rules'][0]['id'] = 'dog.resume_play';
    });
    rejects('Несовместимые признаки из разных каталогов', (data) {
      data['exclusive'][0][0] = 'dog.stiff';
    });
    rejects('Один признак в группе исключений', (data) {
      data['exclusive'][0] = ['cat.ears_flat'];
    });
    rejects('Отсутствуют группы исключений в каталоге версии 2', (data) {
      data.remove('exclusive');
    });
    rejects('Чужой контекст в примере', (data) {
      data['examples'][0]['context'] = 'dog.pair_play';
    });
    rejects('Неизвестный признак в примере', (data) {
      data['examples'][0]['signals']['cat.unknown_signal'] = 'seen';
    });
    rejects('Неизвестное состояние признака', (data) {
      data['examples'][0]['signals'][data['signals'][0]['id']] = 'maybe';
    });
    for (final field in ['required', 'optional']) {
      for (final weight in [0, -1, 0.5]) {
        rejects('Недопустимый вес $weight в $field', (data) {
          final weights = data['rules'][0][field] as _Json;
          weights[weights.keys.first] = weight;
        });
      }
      rejects('Признак другого вида в $field', (data) {
        data['rules'][0][field]['dog.bow'] = 1;
      });
    }
    for (final field in ['contexts', 'facts', 'excludes']) {
      rejects('Битая ссылка в $field', (data) {
        data['rules'][0][field][0] = 'cat.missing';
      });
      rejects('Повтор ссылки в $field', (data) {
        final refs = data['rules'][0][field] as List;
        refs.add(refs.first);
      });
    }
    rejects('Пустой список фактов', (data) {
      data['rules'][0]['facts'] = [];
    });
    rejects('Вместо факта указан ID источника', (data) {
      data['rules'][0]['facts'][0] = data['sources'][0]['id'];
    });
    rejects('Один признак без дополнений не может дать высокую оценку', (data) {
      final weights = data['rules'][0]['required'] as _Json;
      data['rules'][0]['required'] = {weights.keys.first: 100};
    });
    rejects('Обязательный признак одновременно исключает правило', (data) {
      final rule = data['rules'][0] as _Json;
      rule['excludes'].add(rule['required'].keys.first);
    });
    rejects('Обязательные признаки исключают друг друга', (data) {
      final required = data['rules'][0]['required'] as _Json;
      data['exclusive'].add(required.keys.toList());
    });
    rejects('У источника отсутствует адрес', (data) {
      data['sources'][0].remove('url');
    });
    rejects('Относительный адрес источника', (data) {
      data['sources'][0]['url'] = '/article';
    });
    rejects('Несуществующая дата доступа', (data) {
      data['sources'][0]['accessed'] = '2026-02-29';
    });
  });
}
