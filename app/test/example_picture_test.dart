import 'package:animal_detector/data/catalog_reader.dart';
import 'package:animal_detector/features/example_picture.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Каждый пример каталога имеет собственный рисунок', (
    tester,
  ) async {
    final catalogs = await loadCatalogs(rootBundle.loadString);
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
}
