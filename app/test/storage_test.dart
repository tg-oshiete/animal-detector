import 'dart:convert';
import 'dart:io';

import 'package:animal_detector/data/catalog_reader.dart';
import 'package:animal_detector/data/local_notebook_store.dart';
import 'package:animal_detector/domain/adaptation.dart';
import 'package:animal_detector/domain/analysis.dart';
import 'package:animal_detector/domain/catalog.dart';
import 'package:animal_detector/domain/notebook.dart';
import 'package:animal_detector/domain/observation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Unlike a fake NotebookStore this exercises the actual codec and write guard.
class _Preferences extends Fake implements SharedPreferencesAsync {
  final Map<String, String> data = {};
  String? get raw => data[LocalNotebookStore.key];
  set raw(String? value) => data[LocalNotebookStore.key] = value!;

  @override
  Future<String?> getString(String key) async => data[key];

  @override
  Future<void> setString(String key, String value) async {
    if (data.containsKey('full')) throw StateError('Нет места');
    if (!data.containsKey('discard')) data[key] = value;
  }
}

void main() {
  final date = DateTime(2026, 12, 31, 11, 42);
  late Map<Species, Catalog> catalogs;
  late Catalog cat;
  late _Preferences disk;
  late LocalNotebookStore store;
  late Notebook empty;

  LocalNotebookStore open() => LocalNotebookStore(preferences: disk);

  Episode episode(
    String id, {
    Catalog? catalog,
    Observation? input,
    Adaptation adaptation = const Adaptation(),
  }) {
    catalog ??= cat;
    return Episode(
      id: id,
      date: date,
      catalog: catalog,
      result: analyze(
        catalog,
        input ?? catalog.examples['cat.close']!.input,
        adaptation: adaptation,
      ),
    );
  }

  setUpAll(() async {
    catalogs = await loadCatalogs((path) => File(path).readAsString());
    cat = catalogs[Species.cat]!;
  });
  setUp(() async {
    disk = _Preferences();
    store = open();
    empty = await store.read();
  });

  test(
    'Не сохраняем отказ и пустую форму. Нельзя повторно использовать ID',
    () {
      expect(disk.raw, isNull);
      for (final input in [
        cat.examples['cat.refusal']!.input,
        Observation(species: Species.cat),
      ]) {
        expect(empty.add(episode('missing', input: input)), same(empty));
      }
      final first = episode('one');
      final saved = empty.add(first);
      expect(() => saved.add(first), throwsArgumentError);
      expect(() => saved.episodes.clear(), throwsUnsupportedError);
      expect(
        () => empty.rate(first, first.result.primary!, Rating.helpful),
        throwsArgumentError,
      );
    },
  );

  test(
    'Все завершённые примеры восстанавливаются вместе с доказательствами',
    () async {
      var book = empty;
      for (final catalog in catalogs.values) {
        for (final entry in catalog.examples.entries) {
          book = book.add(
            episode(entry.key, catalog: catalog, input: entry.value.input),
          );
        }
      }
      await store.write(book);
      final restored = await open().read();
      expect(restored.episodes, hasLength(book.episodes.length));
      expect(restored.episodes.length, greaterThanOrEqualTo(6));
      expect(jsonDecode(disk.raw!)['catalogs'], hasLength(3));
      for (final (index, old) in book.episodes.indexed) {
        final saved = restored.episodes[index];
        expect(saved.id, old.id);
        expect(saved.date, date);
        expect(saved.catalog.contexts, old.catalog.contexts);
        expect(saved.catalog.signals, old.catalog.signals);
        expect(saved.catalog.exclusive, old.catalog.exclusive);
        expect(saved.catalog.facts, old.catalog.facts);
        expect(saved.result.ambiguous, old.result.ambiguous);
        expect(saved.result.input.context, old.result.input.context);
        expect(saved.result.input.signals.keys, old.result.input.signals.keys);
        expect(saved.result.catalogVersion, old.result.catalogVersion);
        for (final (i, check) in saved.result.assessments.indexed) {
          final original = old.result.assessments[i];
          expect(check.rule.id, original.rule.id);
          expect(check.rule.facts, original.rule.facts);
          expect(check.rule.version, original.rule.version);
          expect(check.decision, original.decision);
          expect(check.score, original.score);
          expect(check.total, original.total);
          expect(check.matched, original.matched);
          final parts = check.contributions;
          for (final (j, part) in original.contributions.indexed) {
            expect(
              (parts[j].id, parts[j].value, parts[j].role, parts[j].weight),
              (part.id, part.value, part.role, part.weight),
            );
          }
        }
      }
    },
  );

  test('Источник «Поза» и ручная правка восстанавливаются вместе', () async {
    final catalog = catalogs[Species.dog]!;
    final draft = Observation(
      species: Species.dog,
      context: 'dog.quiet',
      signals: const {
        'dog.soft_eyes': SignalValue(Presence.seen, origin: Origin.pose),
        'dog.loose': SignalValue(Presence.seen, origin: Origin.pose),
        'dog.wag': SignalValue(Presence.seen),
      },
    );
    final value = draft.answer('dog.soft_eyes', Presence.unknown);
    final entry = episode('from-pose', catalog: catalog, input: value);
    expect(entry.result.primary, isNotNull);
    await store.write(empty.add(entry));
    final saved = (await open().read()).episodes.single.result.input;
    final corrected = saved.signals['dog.soft_eyes']!;
    expect(corrected.origin, Origin.pose);
    expect(corrected.original, Presence.seen);
    expect(corrected.correction, Presence.unknown);
    expect(saved.presence('dog.soft_eyes'), Presence.unknown);
    expect(saved.signals['dog.wag']!.origin, Origin.manual);
  });

  test(
    'Четыре редакции каталога сохраняют версии правил, источники и правки',
    () async {
      final asset = File('assets/knowledge/cat.json').readAsStringSync();
      Catalog revision(int version) {
        final data = jsonDecode(asset) as Map<String, dynamic>;
        data['version'] = version;
        if (version == 1) data.remove('exclusive');
        for (final section in ['rules', 'sources']) {
          for (final entry in data[section]) {
            entry['version'] = version;
          }
        }
        return readCatalog(jsonEncode(data));
      }

      final original = revision(1);
      final changed = revision(2);
      final example = cat.examples['cat.close']!.input;
      final input =
          Observation(
            species: Species.cat,
            context: example.context,
            signals: example.signals,
            profile: 'second',
          ).withSignal(
            'cat.purr',
            example.signals['cat.purr']!.corrected(Presence.absent),
          );
      await store.write(
        empty
            .add(episode('old', input: input, catalog: original))
            .add(episode('new', catalog: changed))
            .add(episode('previous', catalog: revision(3)))
            .add(episode('current', catalog: cat)),
      );
      final restored = await open().read();
      expect(restored.episodes.map((e) => e.catalog.version), [
        cat.version,
        3,
        2,
        1,
      ]);
      expect(restored.episodes.last.catalog.exclusive, isEmpty);
      expect(restored.episodes.first.catalog.exclusive, cat.exclusive);
      final recent = restored.episodes.first.result.primary!.rule;
      final current = cat.rules.singleWhere((r) => r.id == recent.id);
      expect(recent.version, current.version);
      expect(recent.facts, current.facts);
      for (final saved in restored.episodes.skip(1)) {
        final rule = saved.result.primary!.rule;
        expect(rule.version, saved.catalog.version);
        expect(rule.facts.first.source.version, saved.catalog.version);
      }
      final old = restored.episodes.last.result;
      expect(old.input.profile, 'second');
      final signal = old.input.signals['cat.purr']!;
      expect(signal.origin, Origin.example);
      expect(signal.original, Presence.seen);
      expect(signal.correction, Presence.absent);
      expect(old.primary!.key.profile, 'second');
    },
  );

  test(
    'Отзыв, перезапуск, повтор, сброс. Оба старых результата неизменны',
    () async {
      final original = episode('one');
      final greeting = original.result.alternatives.single;
      final book = empty.add(original).rate(original, greeting, Rating.helpful);
      expect(book.rate(original, greeting, Rating.helpful), same(book));
      await store.write(book);
      store = open();
      final restored = await store.read();
      expect(restored.changes.single.vote, book.changes.single.vote);
      expect(restored.changes.single.contextLabel, cat.contexts['cat.reunion']);
      expect(restored.changes.single.ruleTitle, greeting.rule.title);
      final repeated = episode('two', adaptation: restored.adaptation);
      expect(repeated.result.primary!.rule.id, 'cat.greeting');
      await store.write(restored.add(repeated).reset());
      final reset = await open().read();
      expect(reset.changes, isEmpty);
      expect(reset.adaptation.votes, isEmpty);
      expect(reset.episodes.last.result.primary!.rule.id, 'cat.attention');
      final result = reset.episodes.first.result;
      expect(result.reordered, isTrue);
      expect(result.primary!.rule.id, 'cat.greeting');
      expect(result.primary!.basePosition, 2);
      expect(result.primary!.score, 500 / 6);
      expect(result.primary!.rankScore, 500 / 6 + 2);
      expect(result.primary!.confidence, greeting.confidence);
      expect(result.primary!.tally.adjustment, 2);
      expect(
        episode('three', adaptation: reset.adaptation).result.primary!.rule.id,
        'cat.attention',
      );
    },
  );

  test(
    'Замена после насыщения и очистка истории сохраняют активные голоса',
    () async {
      var book = empty;
      for (var i = 0; i < 4; i++) {
        final e = episode(i.toString());
        book = book.add(e).rate(e, e.result.primary!, Rating.helpful);
      }
      await store.write(book);
      store = open();
      book = await store.read();
      final last = book.episodes.first;
      final h = last.result.primary!;
      final changed = book.rate(last, h, Rating.unhelpful);
      await store.write(changed.clearHistory());
      final restored = await open().read();
      expect(restored.episodes, isEmpty);
      expect(jsonDecode(disk.raw!)['catalogs'], isEmpty);
      expect(restored.changes.map((c) => (c.before, c.after)), [
        (6, 4),
        (6, 6),
        (4, 6),
        (2, 4),
        (0, 2),
      ]);
      expect(restored.changes.first.previous, Rating.helpful);
      expect(restored.adaptation.votes, hasLength(4));
      expect(restored.adaptation.tally(h.key).adjustment, 4);
      expect(() => restored.add(last), throwsArgumentError);
    },
  );

  test(
    'Повреждение и неизвестная схема блокируют запись до успешного чтения',
    () async {
      await store.write(empty.add(episode('one')));
      final valid = disk.raw!;
      final corrupted = jsonDecode(valid);
      corrupted['episodes'][0]['ranked'][0]['rule'] = 'cat.missing';
      for (final raw in ['{', '[]', '{"schema":2}', jsonEncode(corrupted)]) {
        disk.raw = raw;
        await expectLater(store.read(), throwsFormatException);
        await expectLater(store.write(empty), throwsStateError);
        expect(disk.raw, raw);
      }
      disk.raw = valid;
      expect((await store.read()).episodes.single.id, 'one');
      await store.write(empty);
      expect((await open().read()).episodes, isEmpty);
    },
  );

  test(
    'Изменённый порядок и неверные подписи отзывов блокируют запись',
    () async {
      final original = episode('one');
      final vote = original.result.alternatives.single;
      final rated = empty.add(original).rate(original, vote, Rating.helpful);
      final repeat = episode('two', adaptation: rated.adaptation);
      await store.write(rated.add(repeat));
      final valid = disk.raw!;
      for (final field in [
        'ranked',
        'basePosition',
        'ruleTitle',
        'contextLabel',
      ]) {
        final data = jsonDecode(valid);
        final repeated = data['episodes'].first;
        final rows = repeated['ranked'] as List;
        switch (field) {
          case 'ranked':
            repeated['ranked'] = rows.reversed.toList();
          case 'basePosition':
            rows.first['basePosition'] = 1;
            rows.last['basePosition'] = 2;
          default:
            data['changes'].single[field] = 'Другая подпись';
        }
        final damaged = jsonEncode(data);
        disk.raw = damaged;
        await expectLater(store.read(), throwsFormatException, reason: field);
        await expectLater(store.write(empty), throwsStateError);
        expect(disk.raw, damaged);
      }
      disk.raw = valid;
      expect(
        (await store.read()).episodes.first.result.primary!.rule.id,
        'cat.greeting',
      );
    },
  );

  test(
    'Старое округление ранга и точная ничья читаются без перестановки',
    () async {
      // 49/75 × 100 and 19/30 × 100 + 2 are equal before rounding.
      final data = jsonDecode(
        File('assets/knowledge/cat.json').readAsStringSync(),
      );
      final rules = data['rules'] as List;
      final attention = rules.singleWhere((r) => r['id'] == 'cat.attention');
      attention['required']['cat.rub'] = 46;
      attention['optional']['cat.follows'] = 26;
      final greeting = rules.singleWhere((r) => r['id'] == 'cat.greeting');
      greeting['required']['cat.tail_up'] = 16;
      greeting['optional']['cat.ears_forward'] = 11;
      final catalog = readCatalog(jsonEncode(data));
      final original = episode('one', catalog: catalog);
      final vote = original.result.alternatives.single;
      final rated = empty.add(original).rate(original, vote, Rating.helpful);
      final repeat = episode(
        'two',
        catalog: catalog,
        adaptation: rated.adaptation,
      );
      await store.write(rated.add(repeat));
      final exact = (await open().read()).episodes.first.result;
      expect(exact.primary!.rule.id, 'cat.attention');
      expect(
        exact.primary!.rankScore,
        lessThan(exact.alternatives.single.rankScore),
      );

      final old = jsonDecode(disk.raw!);
      final ranked = old['episodes'].first['ranked'] as List;
      old['episodes'].first['ranked'] = ranked.reversed.toList();
      disk.raw = jsonEncode(old);
      final legacy = (await open().read()).episodes.first.result;
      expect(legacy.primary!.rule.id, 'cat.greeting');
      expect(legacy.primary!.basePosition, 2);
    },
  );

  test(
    'Повтор и сброс для всех видов сохраняют исходную уверенность',
    () async {
      var book = empty;
      for (final catalog in catalogs.values) {
        final id = catalog.species.name;
        final input = catalog.examples['$id.result']!.input;
        final first = episode(id, catalog: catalog, input: input);
        book = book
            .add(first)
            .rate(first, first.result.alternatives.single, Rating.helpful);
      }
      await store.write(book);
      final reopened = await store.read();
      for (final saved in reopened.episodes) {
        final prior = saved.result.alternatives.single;
        final repeated = episode(
          'repeat-${saved.id}',
          catalog: saved.catalog,
          input: saved.result.input,
          adaptation: reopened.adaptation,
        );
        final adjusted = repeated.result.ranked.singleWhere(
          (h) => h.key == prior.key,
        );
        expect(adjusted.tally.adjustment, 2);
        expect(adjusted.score, prior.score);
        expect(adjusted.confidence, prior.confidence);
        book = book.add(repeated);
      }
      await store.write(book.reset());
      final reset = await open().read();
      expect(reset.adaptation.votes, isEmpty);
      expect(reset.changes, isEmpty);
      expect(reset.episodes, hasLength(catalogs.length * 2));
    },
  );

  test('Повреждённые поля эпизода блокируют перезапись истории', () async {
    await store.write(empty.add(episode('one')));
    final valid = disk.raw!;
    for (final (field, value) in [
      ('catalog', -1),
      ('catalog', 1),
      ('date', '2026-02-29T11:42:00.000Z'),
      ('ambiguous', 'true'),
      ('context', 'cat.petting'),
      ('signals', []),
    ]) {
      final data = jsonDecode(valid);
      data['episodes'].single[field] = value;
      final damaged = jsonEncode(data);
      disk.raw = damaged;
      await expectLater(store.read(), throwsFormatException, reason: field);
      await expectLater(store.write(empty), throwsStateError);
      expect(disk.raw, damaged);
    }
  });

  test('Отзывы одного удалённого эпизода не могут менять профиль', () async {
    final first = episode('one');
    final book = empty
        .add(first)
        .rate(first, first.result.primary!, Rating.helpful)
        .rate(first, first.result.alternatives.single, Rating.helpful)
        .clearHistory();
    await store.write(book);
    final data = jsonDecode(disk.raw!);
    data['changes'].first['profile'] = 'another';
    disk.raw = jsonEncode(data);
    await expectLater(store.read(), throwsFormatException);
    await expectLater(store.write(empty), throwsStateError);
  });

  test(
    'Арифметика снимка согласована с архивными признаками и весами',
    () async {
      await store.write(empty.add(episode('one')));
      final valid = disk.raw!;
      for (final field in ['matched', 'total', 'score', 'signals']) {
        final data = jsonDecode(valid);
        final saved = data['episodes'].single;
        final check = (saved['assessments'] as List).singleWhere(
          (row) => row['rule'] == 'cat.attention',
        );
        switch (field) {
          case 'matched':
            check['matched'] = 0;
          case 'total':
            check['total'] = 7;
          case 'score':
            check['score'] = 90;
            saved['ranked'].first['rankScore'] = 90;
          case 'signals':
            saved['signals']['cat.purr']['original'] = 'absent';
        }
        final damaged = jsonEncode(data);
        disk.raw = damaged;
        await expectLater(store.read(), throwsFormatException, reason: field);
        await expectLater(store.write(empty), throwsStateError);
        expect(disk.raw, damaged);
      }
      disk.raw = valid;
      expect((await store.read()).episodes.single.id, 'one');
    },
  );

  test(
    'Ошибка записи и отсутствие подтверждения не портят старые данные',
    () async {
      final book = empty.add(episode('one'));
      await store.write(book);
      final prior = disk.raw;
      final next = book.add(episode('two'));
      for (final failure in ['full', 'discard']) {
        disk.data[failure] = '';
        await expectLater(store.write(next), throwsStateError);
        expect(disk.raw, prior);
        expect((await open().read()).episodes.single.id, 'one');
        disk.data.remove(failure);
      }
      await store.write(next);
      expect((await open().read()).episodes.map((e) => e.id), ['two', 'one']);
    },
  );

  test('Хранилище не смешивает параллельные чтения и записи', () async {
    final reading = store.read();
    final secondRead = expectLater(store.read(), throwsStateError);
    final earlyWrite = expectLater(store.write(empty), throwsStateError);
    await Future.wait([reading, secondRead, earlyWrite]);

    final writing = store.write(empty.add(episode('one')));
    final earlyRead = expectLater(store.read(), throwsStateError);
    final secondWrite = expectLater(store.write(empty), throwsStateError);
    await Future.wait([writing, earlyRead, secondWrite]);
    expect((await store.read()).episodes.single.id, 'one');
  });

  test('Устаревшая вкладка не стирает уже совершённую запись', () async {
    final stale = open();
    await stale.read();
    await store.write(empty.add(episode('one')));
    await expectLater(stale.write(empty.add(episode('two'))), throwsStateError);
    expect((await open().read()).episodes.single.id, 'one');
  });
}
