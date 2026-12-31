// Run with "flutter test tool/screens.dart" from app/. Only writes build/screens.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:animal_detector/data/catalog_reader.dart';
import 'package:animal_detector/domain/notebook.dart';
import 'package:animal_detector/domain/observation.dart';
import 'package:animal_detector/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _TemporaryStore implements NotebookStore {
  Notebook data = const Notebook();

  @override
  Future<Notebook> read() async => data;

  @override
  Future<void> write(Notebook value) async => data = value;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (family, path) in [
      ('Onest', 'assets/fonts/Onest.ttf'),
      ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
    ]) {
      await (FontLoader(family)..addFont(rootBundle.load(path))).load();
    }
  });

  for (final size in [
    const Size(320, 680),
    const Size(390, 844),
    const Size(768, 1024),
    const Size(1280, 800),
  ]) {
    testWidgets('Снимки при ширине ${size.width}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final catalogs = (await tester.runAsync(
        () => loadCatalogs(rootBundle.loadString),
      ))!;
      final capture = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: capture,
          child: AnimalApp(
            load: () async => catalogs,
            store: _TemporaryStore(),
            openLink: (_) async => false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> press(Finder finder) async {
        await Scrollable.ensureVisible(tester.element(finder), alignment: .5);
        await tester.pump();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Future<void> save(String name) async {
        final repaint =
            capture.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await repaint.toImage();
          final data = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          final file = File('build/screens/$name-${size.width.toInt()}.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(data.buffer.asUint8List());
          image.dispose();
        });
        expect(tester.takeException(), isNull);
      }

      final context = tester.element(find.byType(Scaffold));
      for (final species in Species.values) {
        await tester.runAsync(
          () => precacheImage(
            AssetImage('assets/art/${species.name}.webp'),
            context,
          ),
        );
      }
      await tester.pumpAndSettle();
      await save('form');
      if (size.width == 1280) {
        for (final (title, name) in [
          ('Роща', 'grove'),
          ('Терракота', 'clay'),
          ('Побережье', 'coast'),
        ]) {
          await press(find.text('Настройки'));
          await press(find.widgetWithText(ChoiceChip, title));
          await press(find.byType(BackButton));
          await save(name);
        }
      }
      await press(find.text('Позы собак'));
      await save('poses');
      await press(find.byType(CloseButton));
      await press(find.text('Поза'));
      await Scrollable.ensureVisible(
        tester.element(find.byKey(const ValueKey('guide.dog.stiff'))),
        alignment: .12,
      );
      await tester.pumpAndSettle();
      await save('guide');
      await press(find.byKey(const ValueKey('dog.stiff.seen')));
      await press(find.byKey(const ValueKey('locked.dog.loose')));
      await save('conflict');
      await press(find.byType(CloseButton));
      for (final (species, example, name) in [
        (Species.cat, 'cat.result', 'result'),
        (Species.rabbit, 'rabbit.refusal', 'clarification'),
      ]) {
        final catalog = catalogs[species]!;
        await press(find.text(catalog.label));
        await save('form-${species.name}');
        await press(
          find.text(species == Species.cat ? 'Позы кошек' : 'Позы кроликов'),
        );
        await save('poses-${species.name}');
        await press(find.byType(CloseButton));
        await press(find.text(size.width > 880 ? 'Выбрать пример' : 'Примеры'));
        await press(find.text(catalog.examples[example]!.title));
        await press(find.text('Разобрать'));
        await save(name);
        if (species == Species.cat) {
          await press(find.byType(BackButton));
          await press(
            find.text(size.width > 880 ? 'Выбрать пример' : 'Примеры'),
          );
          await press(find.text(catalog.examples['cat.close']!.title));
          await press(find.text('Разобрать'));
          await press(find.text('Полезно').last);
          await Scrollable.ensureVisible(
            tester.element(find.text('Подошла эта трактовка?').first),
            alignment: .015,
          );
          await tester.pumpAndSettle();
          await save('feedback');
        }
        await press(find.byType(BackButton));
      }
    });
  }
}
