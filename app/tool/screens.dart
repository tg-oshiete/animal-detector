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
      await press(find.text('Позы и примеры'));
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
        await press(find.text('Позы и примеры'));
        await save('poses-${species.name}');
        await press(find.byType(CloseButton));
        await press(find.text('Позы и примеры'));
        await press(find.text(catalog.examples[example]!.title));
        await press(find.text('Разобрать'));
        await save(name);
        if (species == Species.cat) {
          await press(find.byType(BackButton));
          await press(find.text('Позы и примеры'));
          await press(find.text(catalog.examples['cat.close']!.title));
          await press(find.text('Заменить'));
          await press(find.text('Разобрать'));
          await press(find.text('Почему').first);
          await Scrollable.ensureVisible(
            tester.element(find.text('Почему').first),
            alignment: size.width > 880 ? .32 : .05,
          );
          await tester.pumpAndSettle();
          await save('why');
          await press(find.text('Почему').first);
          await press(find.text('Полезно').last);
          await Scrollable.ensureVisible(
            tester.element(find.text('Подошла эта трактовка?').first),
            alignment: .015,
          );
          await tester.pumpAndSettle();
          await save('feedback');
          await press(find.byType(BackButton));
          await press(find.text('Разобрать'));
          await press(find.text('Почему').first);
          await Scrollable.ensureVisible(
            tester.element(find.textContaining('Без отзывов эта версия')),
            alignment: size.width > 880 ? .8 : .58,
          );
          await tester.pumpAndSettle();
          await save('reordered');
        }
        await press(find.byType(BackButton));
      }

      // A quiet sound and relaxed posture alone do not identify the cause.
      final rabbit = catalogs[Species.rabbit]!;
      await press(find.text('Очистить'));
      await press(find.text('Ситуация'));
      await press(find.text(rabbit.contexts['rabbit.petting']!));
      for (final id in ['rabbit.honk', 'rabbit.stretched', 'rabbit.loose']) {
        await press(find.text(rabbit.signals[id]!.group));
        await press(find.byKey(ValueKey('$id.seen')));
        await press(find.text('Готово'));
      }
      await press(find.text('Разобрать'));
      expect(
        find.text(rabbit.signals['rabbit.flop']!.question),
        findsOneWidget,
      );
      expect(find.text('Почему не подошли другие версии'), findsNothing);
      await save('rabbit-petting');
    });
  }
}
