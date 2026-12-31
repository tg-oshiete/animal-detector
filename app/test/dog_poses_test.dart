import 'package:animal_detector/data/catalog_reader.dart';
import 'package:animal_detector/domain/catalog.dart';
import 'package:animal_detector/domain/notebook.dart';
import 'package:animal_detector/domain/observation.dart';
import 'package:animal_detector/main.dart';
import 'package:animal_detector/ui/dog_picture.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStore implements NotebookStore {
  Notebook notebook = const Notebook();

  @override
  Future<Notebook> read() async => notebook;

  @override
  Future<void> write(Notebook value) async => notebook = value;
}

Future<void> _press(WidgetTester tester, Finder target) async {
  await Scrollable.ensureVisible(tester.element(target), alignment: .5);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Map<Species, Catalog> catalogs;
  late Catalog dog;
  setUpAll(() async {
    catalogs = await loadCatalogs(rootBundle.loadString);
    dog = catalogs[Species.dog]!;
    await (FontLoader(
      'Onest',
    )..addFont(rootBundle.load('assets/fonts/Onest.ttf'))).load();
  });

  Future<_MemoryStore> launch(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double scale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = _MemoryStore();
    await tester.pumpWidget(
      AnimalApp(
        store: store,
        load: () async => catalogs,
        openLink: (_) async => false,
      ),
    );
    await tester.pumpAndSettle();
    return store;
  }

  testWidgets('Поза переносит только видимые признаки и допускает правки', (
    tester,
  ) async {
    final store = await launch(tester);
    await _press(tester, find.text('Кошка'));
    expect(find.text('Позы собак'), findsNothing);
    await _press(tester, find.text('Собака'));
    await _press(tester, find.text('Позы собак'));
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(DogPicture),
      ),
      findsNWidgets(6),
    );
    await _press(tester, find.byKey(const ValueKey('pose.relaxed')));
    expect(find.text('Что происходило?'), findsOneWidget);
    expect(
      find.textContaining(dog.signals['dog.loose']!.label),
      findsOneWidget,
    );
    await _press(tester, find.text('Ситуация'));
    await _press(
      tester,
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(dog.contexts['dog.quiet']!),
      ),
    );
    await _press(tester, find.text('Разобрать'));
    final input = store.notebook.episodes.single.result.input;
    expect(input.signals.keys, unorderedEquals(['dog.soft_eyes', 'dog.loose']));
    expect(
      input.signals.values.map((v) => v.origin),
      everyElement(Origin.pose),
    );
    await _press(tester, find.text('Изменить ввод'));
    await _press(tester, find.text('Поза'));
    await _press(tester, find.byKey(const ValueKey('dog.loose.unknown')));
    await _press(tester, find.text('Готово'));
    expect(find.byKey(const ValueKey('empty.Поза')), findsOneWidget);
    expect(input.presence('dog.loose'), Presence.seen);
  });

  testWidgets(
    'Конфликт поз требует подтверждения и сохраняет контекст и другие ответы',
    (tester) async {
      final store = await launch(tester, size: const Size(1280, 800));
      await _press(tester, find.text('Ситуация'));
      await _press(tester, find.text(dog.contexts['dog.quiet']!));
      await _press(tester, find.text('Позы собак'));
      await _press(tester, find.byKey(const ValueKey('pose.stiff')));
      await _press(tester, find.text('Позы собак'));
      await _press(tester, find.byKey(const ValueKey('pose.relaxed')));
      expect(find.text('Замечено → Не видно'), findsOneWidget);
      await _press(tester, find.text('Отмена'));
      await _press(tester, find.byType(CloseButton));
      expect(
        find.textContaining(dog.signals['dog.stiff']!.label),
        findsOneWidget,
      );
      await _press(tester, find.text('Уши'));
      await _press(tester, find.byKey(const ValueKey('dog.neutral_ears.seen')));
      await _press(tester, find.text('Готово'));
      await _press(tester, find.text('Позы собак'));
      await _press(tester, find.byKey(const ValueKey('pose.relaxed')));
      await _press(tester, find.text('Заменить'));
      await _press(tester, find.text('Разобрать'));
      final input = store.notebook.episodes.single.result.input;
      expect(input.context, 'dog.quiet');
      expect(input.presence('dog.neutral_ears'), Presence.seen);
      expect(input.signals['dog.neutral_ears']!.origin, Origin.manual);
      expect(input.presence('dog.stiff'), Presence.unknown);
      expect(input.signals['dog.stiff']!.original, Presence.seen);
      expect(input.presence('dog.loose'), Presence.seen);
    },
  );

  testWidgets('Поза не заменяет явный ответ «Нет» без согласия', (
    tester,
  ) async {
    await launch(tester);
    await _press(tester, find.text('Поза'));
    await _press(tester, find.byKey(const ValueKey('dog.bow.absent')));
    await _press(tester, find.text('Готово'));
    await _press(tester, find.text('Позы собак'));
    await _press(tester, find.byKey(const ValueKey('pose.bow')));
    expect(find.text('Отсутствует → Замечено'), findsOneWidget);
    await _press(tester, find.text('Отмена'));
    await _press(tester, find.byType(CloseButton));
    expect(find.text('Нет · ${dog.signals['dog.bow']!.label}'), findsOneWidget);
  });

  testWidgets('На 320 при двойном размере шрифта доступна последняя поза', (
    tester,
  ) async {
    await launch(tester, size: const Size(320, 680), scale: 2);
    await _press(tester, find.text('Позы собак'));
    await _press(tester, find.byKey(const ValueKey('pose.sniff')));
    expect(
      find.textContaining(dog.signals['dog.sniff']!.label),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
