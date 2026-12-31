import 'package:animal_detector/data/catalog_reader.dart';
import 'package:animal_detector/domain/catalog.dart';
import 'package:animal_detector/domain/notebook.dart';
import 'package:animal_detector/domain/observation.dart';
import 'package:animal_detector/features/archive.dart';
import 'package:animal_detector/features/confidence_badge.dart';
import 'package:animal_detector/features/journal.dart';
import 'package:animal_detector/features/result.dart';
import 'package:animal_detector/ui/paper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Store extends Fake implements NotebookStore {
  @override
  Future<void> write(Notebook value) async {}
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

  for (final (width, scale) in [(320, 2.0), (1280, 1.0)]) {
    testWidgets(
      'На ширине $width уверенность видна сразу, пояснение по запросу',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width.toDouble(), 800);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final journal = Journal(
          catalogs,
          _Store(),
          const Notebook(),
          (_) async => true,
        );
        addTearDown(journal.dispose);
        final input = catalogs[Species.cat]!.examples['cat.result']!.input;
        final episode = journal.compute(input);
        await journal.save(
          journal.book.add(episode),
          shouldRetry: () async => false,
        );

        Future<void> show(Widget page) async {
          await tester.pumpWidget(MaterialApp(theme: paperTheme(), home: page));
          await tester.pumpAndSettle();
        }

        Future<void> press(Finder target) async {
          await Scrollable.ensureVisible(tester.element(target), alignment: .5);
          await tester.pump();
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        await show(
          HistoryPage(journal: journal, onOpen: (_) {}, onRepeat: (_, _) {}),
        );
        expect(find.text('Высокая уверенность'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await show(
          ResultPage(
            journal: journal,
            episode: episode,
            archived: true,
            onEdit: (_) {},
            onRepeat: (_) {},
            onClarify: (_) {},
          ),
        );
        expect(find.byType(ConfidenceBadge), findsNWidgets(2));
        expect(find.text('Высокая уверенность'), findsOneWidget);
        expect(find.text('Средняя уверенность'), findsOneWidget);
        expect(find.byIcon(Icons.circle_rounded), findsOneWidget);
        expect(find.byIcon(Icons.contrast_rounded), findsOneWidget);
        expect(find.textContaining('66,67'), findsNothing);
        await press(find.text('Полезно').last);
        expect(find.textContaining('66,67'), findsNothing);
        expect(find.text('Средняя уверенность'), findsOneWidget);
        await press(find.text('Почему').last);
        expect(find.text('Что говорит в пользу этой версии'), findsOneWidget);
        expect(find.text('Почему уверенность средняя'), findsOneWidget);
        expect(find.textContaining('66,67'), findsNothing);
        expect(find.textContaining('Поправка'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
