// Run with flutter test --no-pub tool/scenarios.dart.
// Drive the real form, result page and notebook using isolated storage.
import 'package:animal_detector/data/catalog_reader.dart';
import 'package:animal_detector/data/notebook_codec.dart';
import 'package:animal_detector/domain/analysis.dart';
import 'package:animal_detector/domain/catalog.dart';
import 'package:animal_detector/domain/notebook.dart';
import 'package:animal_detector/domain/observation.dart';
import 'package:animal_detector/features/confidence_badge.dart';
import 'package:animal_detector/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Store implements NotebookStore {
  String? _raw;
  Notebook get book => _raw == null ? const Notebook() : decodeNotebook(_raw!);

  @override
  Future<Notebook> read() async => book;

  @override
  Future<void> write(Notebook value) async {
    _raw = encodeNotebook(value);
  }
}

Future<void> _press(WidgetTester tester, Finder target) async {
  await Scrollable.ensureVisible(tester.element(target), alignment: .5);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Map<Species, Catalog> catalogs;
  setUpAll(() async {
    catalogs = await loadCatalogs(rootBundle.loadString);
    await (FontLoader(
      'Onest',
    )..addFont(rootBundle.load('assets/fonts/Onest.ttf'))).load();
  });

  for (final (size, panel) in [
    (const Size(390, 844), BottomSheet),
    (const Size(1280, 800), Dialog),
  ]) {
    for (final species in Species.values) {
      testWidgets(
        '${species.name} · все примеры на ширине ${size.width.toInt()}',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          addTearDown(tester.view.reset);
          final catalog = catalogs[species]!;
          final store = _Store();
          final opened = <Uri>[];
          await tester.pumpWidget(
            AnimalApp(
              load: () async => catalogs,
              store: store,
              openLink: (url) async {
                opened.add(url);
                return true;
              },
            ),
          );
          await tester.pumpAndSettle();
          Future<void> press(String text) => _press(tester, find.text(text));
          await press(catalog.label);

          var count = 0;
          for (final entry in catalog.examples.entries) {
            final example = entry.value;
            await press('Позы и примеры');
            await _press(
              tester,
              find.descendant(
                of: find.byType(panel),
                matching: find.text(example.title),
              ),
            );
            if (count > 0) await press('Заменить');
            await press('Разобрать');
            var input = example.input;
            if (entry.key.endsWith('.refusal')) {
              expect(find.text('Нужно уточнение'), findsOneWidget);
              expect(
                find.text('Почему не подошли другие версии'),
                findsNothing,
              );
              expect(store.book.episodes, hasLength(count));
              expect(find.byType(ConfidenceBadge), findsNothing);
              final id = analyze(catalog, input).clarification!.signalId!;
              expect(find.byKey(ValueKey('guide.$id')), findsOneWidget);
              await press('Да');
              input = input.answer(id, Presence.seen);
            }
            final expected = analyze(catalog, input);
            final book = store.book;
            expect(book.episodes, hasLength(++count), reason: entry.key);
            final saved = book.episodes.first.result;
            expect(saved.input.species, species);
            expect(saved.input.context, input.context);
            expect(
              saved.input.signals.keys,
              unorderedEquals(input.signals.keys),
            );
            for (final id in input.signals.keys) {
              expect(saved.input.presence(id), input.presence(id));
            }
            expect(
              saved.ranked.map((h) => h.rule.id),
              expected.ranked.map((h) => h.rule.id),
            );
            expect(
              find.byType(ConfidenceBadge),
              findsNWidgets(expected.ranked.length),
            );
            if (size.width == 390 && expected.alternatives.isNotEmpty) {
              await _press(tester, find.byKey(const ValueKey('compare')));
              final title = expected.alternatives.first.rule.title;
              expect(find.text(title).hitTestable(), findsOneWidget);
            }
            for (final (i, version) in expected.ranked.indexed) {
              expect(find.text(version.rule.title), findsOneWidget);
              final why = find.text('Почему').at(i);
              await _press(tester, why);
              expect(
                find.text('Что говорит в пользу этой версии'),
                findsOneWidget,
              );
              await _press(tester, why);
              final sources = find.text('Источники').at(i);
              await _press(tester, sources);
              final first = version.rule.facts.first.source;
              await press(first.title);
              expect(opened.last, first.url);
              for (final fact in version.rule.facts) {
                expect(find.text(fact.summary), findsWidgets);
              }
              await _press(tester, sources);
            }
            await press('Изменить ввод');
            expect(find.text(catalog.contexts[input.context]!), findsOneWidget);
          }
          expect(opened, isNotEmpty);
        },
        timeout: const Timeout(Duration(minutes: 3)),
      );
    }
  }
}
