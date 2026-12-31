import 'dart:io';

import 'package:animal_detector/data/catalog_reader.dart';
import 'package:animal_detector/domain/analysis.dart';
import 'package:animal_detector/domain/catalog.dart';
import 'package:animal_detector/domain/observation.dart';
import 'package:animal_detector/features/pickers.dart';
import 'package:animal_detector/ui/paper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Finder keyed(String key) => find.byKey(ValueKey(key));

Future<void> press(WidgetTester tester, Finder target) async {
  await Scrollable.ensureVisible(tester.element(target), alignment: .5);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  late Map<Species, Catalog> catalogs;
  late Catalog dog, rabbit, cat;
  setUpAll(() async {
    catalogs = await loadCatalogs((path) => File(path).readAsString());
    dog = catalogs[Species.dog]!;
    rabbit = catalogs[Species.rabbit]!;
    cat = catalogs[Species.cat]!;
  });

  test('Только «Да» блокирует несовместимые ответы в обе стороны', () {
    for (final catalog in catalogs.values) {
      final draft = Observation(species: catalog.species);
      for (final group in catalog.exclusive) {
        for (final id in group) {
          for (final value in Presence.values) {
            final input = draft.answer(id, value);
            for (final other in group) {
              final denied = blockers(catalog, input, other);
              expect(
                denied.contains(id),
                value == Presence.seen && other != id,
                reason: '$id vs $other ($value)',
              );
            }
          }
        }
      }
      for (final item in catalog.examples.values) {
        for (final id in item.input.signals.keys) {
          if (item.input.presence(id) == Presence.seen) {
            expect(
              blockers(catalog, item.input, id),
              isEmpty,
              reason: item.title,
            );
          }
        }
      }
    }
  });

  test('Уточнения и подсказки не предлагают заблокированный признак', () {
    for (final catalog in catalogs.values) {
      final exclusive = catalog.exclusive.expand((group) => group).toSet();
      for (final id in exclusive) {
        final selected = Observation(species: catalog.species)
            .answer(id, Presence.seen);
        for (final context in catalog.contexts.keys) {
          final input = selected.withContext(context);
          final result = analyze(catalog, input);
          final hints = [
            ?result.clarification?.signalId,
            ...suggestedSignals(catalog, result),
          ];
          for (final hint in hints) {
            expect(
              blockers(catalog, input, hint),
              isEmpty,
              reason: '$context, $id → $hint',
            );
          }
        }
      }
    }
  });

  test('Исключение отдельной версии не блокирует реальный признак', () {
    final input = dog.examples['dog.result']!.input;
    // A low tail excludes the play hypothesis, but it does not prevent a bow.
    expect(blockers(dog, input, 'dog.tucked'), isEmpty);
    final edited = input.answer('dog.tucked', Presence.seen);
    expect(
      analyze(
        dog,
        edited,
      ).assessments.singleWhere((a) => a.rule.id == 'dog.resume_play').decision,
      Decision.contradiction,
    );
  });

  Future<BuildContext> open(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double scale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(theme: paperTheme(), home: const Scaffold()),
    );
    return tester.element(find.byType(Scaffold));
  }

  testWidgets('Поза подсвечивает исходную отметку и ждёт её снятия', (
    tester,
  ) async {
    final context = await open(tester, size: const Size(320, 680), scale: 2);
    final draft = Observation(species: Species.dog);
    final edited = chooseGroup(context, dog, draft, 'Поза');
    await tester.pumpAndSettle();
    await press(tester, keyed('dog.loose.seen'));
    expect(keyed('dog.stiff.seen'), findsNothing);
    await press(tester, keyed('locked.dog.stiff'));
    expect(keyed('conflict.dog.loose'), findsOneWidget);
    expect(keyed('dog.stiff.seen'), findsNothing);
    await press(tester, keyed('unlock.dog.loose'));
    expect(keyed('conflict.dog.loose'), findsNothing);
    await press(tester, keyed('dog.stiff.seen'));
    expect(keyed('locked.dog.loose'), findsOneWidget);
    await press(tester, find.text('Готово'));
    final next = (await edited)!;
    expect(next.presence('dog.loose'), Presence.unknown);
    expect(next.presence('dog.stiff'), Presence.seen);
    expect(draft.signals, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Подсветка в другой группе и отмена сохраняют исходный ввод', (
    tester,
  ) async {
    final context = await open(tester, size: const Size(1100, 800));
    final draft = rabbit.examples['rabbit.result']!.input;
    final edited = chooseGroup(context, rabbit, draft, 'Действия');
    await tester.pumpAndSettle();
    await press(tester, keyed('locked.rabbit.side_by_side'));
    expect(keyed('conflict.rabbit.reared'), findsOneWidget);
    await press(tester, keyed('unlock.rabbit.reared'));
    expect(keyed('rabbit.side_by_side.seen'), findsOneWidget);
    await press(tester, find.byType(CloseButton));
    expect(await edited, isNull);
    expect(draft.presence('rabbit.reared'), Presence.seen);
  });

  testWidgets('Нужно снять каждую несовместимую отметку', (tester) async {
    final context = await open(tester);
    final draft = Observation(species: Species.cat)
        .answer('cat.hiss', Presence.seen)
        .answer('cat.growl', Presence.seen);
    final edited = chooseGroup(context, cat, draft, 'Звуки');
    await tester.pumpAndSettle();
    await press(tester, keyed('locked.cat.quiet'));
    await press(tester, keyed('unlock.cat.growl'));
    expect(keyed('locked.cat.quiet'), findsOneWidget);
    expect(keyed('conflict.cat.hiss'), findsOneWidget);
    await press(tester, keyed('cat.hiss.absent'));
    await press(tester, keyed('cat.quiet.seen'));
    await press(tester, find.text('Готово'));
    final next = (await edited)!;
    expect(next.presence('cat.hiss'), Presence.absent);
    expect(next.presence('cat.quiet'), Presence.seen);
    expect(next.presence('cat.growl'), Presence.unknown);
  });

  testWidgets('Поиск раскрывает и снимает блокировку без потери оригинала', (
    tester,
  ) async {
    final context = await open(tester);
    final draft = dog.examples['dog.belly']!.input;
    final edited = searchSignals(context, dog, draft);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'круп поднят');
    await tester.pumpAndSettle();
    await press(tester, keyed('locked.dog.bow'));
    expect(keyed('conflict.dog.belly_up'), findsOneWidget);
    await press(tester, keyed('unlock.dog.belly_up'));
    await press(tester, find.text(dog.signals['dog.bow']!.label));
    final next = (await edited)!;
    expect(next.group, 'Поза');
    expect(next.input.presence('dog.bow'), Presence.seen);
    final old = next.input.signals['dog.belly_up']!;
    expect(old.original, Presence.seen);
    expect(old.correction, Presence.unknown);
    expect(old.origin, Origin.example);
  });
}
