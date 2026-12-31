import 'package:animal_detector/data/catalog_reader.dart';
import 'package:animal_detector/domain/catalog.dart';
import 'package:animal_detector/domain/observation.dart';
import 'package:animal_detector/features/example_picture.dart';
import 'package:animal_detector/features/pose_presets.dart';
import 'package:animal_detector/ui/dog_picture.dart';
import 'package:animal_detector/ui/illustration.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Map<Species, Catalog> catalogs;
  setUpAll(() async {
    catalogs = await loadCatalogs(rootBundle.loadString);
  });

  testWidgets('Каждый пример каталога имеет собственный рисунок', (
    tester,
  ) async {
    for (final catalog in catalogs.values) {
      for (final id in catalog.examples.keys) {
        await tester.pumpWidget(
          Center(
            child: SizedBox(
              width: 136,
              child: AspectRatio(
                aspectRatio: 1.65,
                child: ExamplePicture(id: id),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull, reason: id);
        expect(find.byType(CustomPaint), findsOneWidget, reason: id);
      }
    }
  });

  testWidgets('Поза на спине и отдых с закрытыми глазами различаются', (
    tester,
  ) async {
    final input = catalogs[Species.dog]!.examples['dog.belly']!.input;
    final preset = dogPoses.singleWhere((item) => item.pose == DogPose.belly);
    expect(preset.signals, ['dog.belly_up']);
    expect(input.presence('dog.eyes_closed'), Presence.seen);
    await tester.pumpWidget(const ExamplePicture(id: 'dog.belly'));
    final picture = tester.widget<Illustration<DogPose>>(
      find.byType(Illustration<DogPose>),
    );
    expect(picture.subject, DogPose.bellyResting);
  });
}
