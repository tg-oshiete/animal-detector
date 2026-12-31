import 'package:animal_detector/data/catalog_reader.dart';
import 'package:animal_detector/domain/catalog.dart';
import 'package:animal_detector/domain/observation.dart';
import 'package:animal_detector/features/guide_examples.dart';
import 'package:animal_detector/features/pickers.dart';
import 'package:animal_detector/features/signal_guide.dart';
import 'package:animal_detector/ui/paper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Map<Species, Catalog> catalogs;
  setUpAll(() async {
    catalogs = await loadCatalogs(rootBundle.loadString);
    await (FontLoader(
      'Onest',
    )..addFont(rootBundle.load('assets/fonts/Onest.ttf'))).load();
  });

  test('Каждому признаку соответствует ровно одна пара разных примеров', () {
    final ids = <String>[];
    for (final (species, map) in [
      (Species.dog, dogGuides),
      (Species.cat, catGuides),
      (Species.rabbit, rabbitGuides),
      (null, soundGuides),
    ]) {
      for (final entry in map.entries) {
        final id = entry.key;
        ids.add(id);
        if (species != null) expect(catalogs[species]!.signals, contains(id));
        final (yes, left, no, right) = entry.value;
        expect(yes, isNot(no), reason: id);
        expect(left, isNotEmpty);
        expect(right, isNotEmpty);
        expect(left, isNot(right));
      }
    }
    expect(
      ids,
      unorderedEquals(
        catalogs.values.expand((catalog) => catalog.signals.keys),
      ),
    );
  });

  for (final s in Species.values) {
    testWidgets('Пары рисунков ${s.name} помещаются на узком экране', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 680);
      addTearDown(tester.view.reset);
      for (final id in catalogs[s]!.signals.keys) {
        await tester.pumpWidget(
          MaterialApp(
            theme: paperTheme(),
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(20),
                child: SignalGuide(id: id),
              ),
            ),
          ),
        );
        expect(find.byKey(ValueKey('guide.$id')), findsOneWidget);
        expect(tester.takeException(), isNull, reason: id);
      }
    });
  }

  testWidgets('Навигация и увеличение картинки оставляют ответы неизменными', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(theme: paperTheme(), home: const Scaffold()),
    );
    final draft = Observation(species: Species.dog);
    final edited = chooseGroup(
      tester.element(find.byType(Scaffold)),
      catalogs[Species.dog]!,
      draft,
      'Поза',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Перейти к признаку'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('jump.dog.stiff')));
    await tester.pumpAndSettle();
    final target = find.byKey(const ValueKey('guide.dog.stiff'));
    expect(target.hitTestable(), findsOneWidget);
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(find.text('Как отличить'), findsOneWidget);
    expect(find.textContaining('По прямой спине'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(CloseButton),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();
    expect((await edited)!.signals, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
