import 'package:animal_detector/data/catalog_reader.dart';
import 'package:animal_detector/domain/catalog.dart';
import 'package:animal_detector/domain/notebook.dart';
import 'package:animal_detector/domain/observation.dart';
import 'package:animal_detector/features/example_picture.dart';
import 'package:animal_detector/main.dart';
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

  testWidgets(
    'Поиск в галерее и замена заполненной формы только после согласия',
    (tester) async {
      await launch(tester);
      await _press(tester, find.text('Позы и примеры'));
      await _press(tester, find.byKey(const ValueKey('pose.belly')));
      await _press(tester, find.text('Позы и примеры'));
      await tester.enterText(find.byType(TextField), 'гавкает');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('pose.belly')), findsNothing);
      expect(find.byKey(const ValueKey('dog.bark_at_door')), findsOneWidget);
      await _press(tester, find.byKey(const ValueKey('dog.bark_at_door')));
      await _press(tester, find.text('Отмена'));
      await _press(tester, find.byType(CloseButton));
      expect(
        find.textContaining(dog.signals['dog.belly_up']!.label),
        findsOneWidget,
      );
      await _press(tester, find.text('Позы и примеры'));
      await _press(tester, find.byKey(const ValueKey('dog.bark_at_door')));
      await _press(tester, find.text('Заменить'));
      expect(
        find.textContaining(dog.signals['dog.belly_up']!.label),
        findsNothing,
      );
      expect(find.text(dog.contexts['dog.sound']!), findsOneWidget);
    },
  );

  testWidgets('Поза переносит только видимые признаки и допускает правки', (
    tester,
  ) async {
    final store = await launch(tester);
    expect(find.text('Позы собак'), findsNothing);
    expect(find.text('Выбрать пример'), findsNothing);
    await _press(tester, find.text('Позы и примеры'));
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Поза'),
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
      await _press(tester, find.text('Позы и примеры'));
      await _press(tester, find.byKey(const ValueKey('pose.stiff')));
      await _press(tester, find.text('Позы и примеры'));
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
      await _press(tester, find.text('Позы и примеры'));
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
    await _press(tester, find.text('Позы и примеры'));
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
    await _press(tester, find.text('Позы и примеры'));
    await _press(tester, find.byKey(const ValueKey('pose.sniff')));
    expect(
      find.textContaining(dog.signals['dog.sniff']!.label),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  for (final (species, cases) in [
    (
      Species.dog,
      [
        ('bow', 'pair_play', ['bow']),
        ('relaxed', 'quiet', ['loose', 'soft_eyes']),
        ('stiff', 'approach', ['stiff']),
        ('retreat', 'approach', ['leans_back', 'ears_back', 'tucked']),
        ('belly', 'quiet', ['belly_up']),
        ('sniff', 'walk', ['sniff']),
      ],
    ),
    (
      Species.cat,
      [
        ('greeting', 'reunion', ['approach', 'tail_up']),
        ('lounging', 'together', ['half_closed', 'soft_whiskers']),
        ('stalking', 'toy', ['crouch', 'stare', 'sway']),
        ('pounce', 'toy', ['pounce']),
        ('arch', 'visitor', ['puffed_tail', 'ears_flat']),
        ('hides', 'visitor', ['hides', 'ears_flat']),
      ],
    ),
    (
      Species.rabbit,
      [
        ('watch', 'noise', ['reared', 'flat_feet', 'fixed_gaze']),
        ('tiptoe', 'food', ['reared', 'tiptoe']),
        ('loaf', 'home', ['tucked', 'loose', 'ears_rest']),
        ('relaxed', 'home', ['stretched', 'loose']),
        ('tense', 'noise', ['crouched', 'tense', 'ears_flat']),
        ('twist', 'play', ['twist']),
      ],
    ),
  ]) {
    for (final (index, (pose, situation, observed)) in cases.indexed) {
      testWidgets(
        '${species.name} · $pose заполняет только показанные признаки',
        (tester) async {
          final small = index.isEven;
          final store = await launch(
            tester,
            size: small ? const Size(390, 844) : const Size(1280, 800),
          );
          final catalog = catalogs[species]!;
          await _press(tester, find.text(catalog.label));
          expect(find.text('Позы и примеры'), findsOneWidget);
          await _press(tester, find.text('Позы и примеры'));
          final panel = find.byType(small ? BottomSheet : Dialog);
          expect(
            find.descendant(of: panel, matching: find.text('Поза')),
            findsNWidgets(6),
          );
          expect(
            find.byType(ExamplePicture),
            findsNWidgets(catalog.examples.length),
          );
          await _press(tester, find.byKey(ValueKey('pose.$pose')));
          expect(find.text('Что происходило?'), findsOneWidget);
          final contextId = '${species.name}.$situation';
          await _press(tester, find.text('Ситуация'));
          await _press(
            tester,
            find.descendant(
              of: panel,
              matching: find.text(catalog.contexts[contextId]!),
            ),
          );
          await _press(tester, find.text('Разобрать'));
          // A single posture can be ambiguous. Complete the observation
          // using the questions, without inferring any extra cues from the pose.
          final answers = <String>[];
          while (find.text('Нужно уточнение').evaluate().isNotEmpty) {
            expect(store.notebook.episodes, isEmpty);
            final next = catalog.signals.keys.singleWhere(
              (id) => find.byKey(ValueKey('guide.$id')).evaluate().isNotEmpty,
            );
            expect(answers, isNot(contains(next)));
            answers.add(next);
            await _press(tester, find.text('Да'));
          }
          final result = store.notebook.episodes.single.result;
          expect(result.primary, isNotNull);
          final input = result.input;
          expect(input.context, contextId);
          expect(input.species, species);
          expect(
            input.signals.keys,
            unorderedEquals([
              ...observed.map((id) => '${species.name}.$id'),
              ...answers,
            ]),
          );
          for (final entry in input.signals.entries) {
            final fromPose = !answers.contains(entry.key);
            expect(entry.value.origin == Origin.pose, fromPose);
            expect(entry.value.effective, Presence.seen);
          }
        },
      );
    }
  }

  testWidgets('Можно поправить хвост кошки и начать чистую форму для кролика', (
    tester,
  ) async {
    await launch(tester);
    await _press(tester, find.text('Кошка'));
    await _press(tester, find.text('Позы и примеры'));
    await _press(tester, find.text('Хвост трубой'));
    await _press(tester, find.text('Хвост'));
    await _press(tester, find.byKey(const ValueKey('cat.tail_up.unknown')));
    await _press(tester, find.text('Готово'));
    expect(find.byKey(const ValueKey('empty.Хвост')), findsOneWidget);
    expect(find.byKey(const ValueKey('marked.Движение')), findsOneWidget);
    await _press(tester, find.text('Кролик'));
    expect(find.byKey(const ValueKey('empty.Движение')), findsOneWidget);
    await _press(tester, find.text('Позы и примеры'));
    expect(find.text('Хвост трубой'), findsNothing);
    expect(find.text('Стойка на задних лапах'), findsOneWidget);
  });

  testWidgets(
    'Замена стойки кролика сохраняет ситуацию и допускает ручную правку',
    (tester) async {
      final store = await launch(tester);
      final rabbit = catalogs[Species.rabbit]!;
      await _press(tester, find.text('Кролик'));
      await _press(tester, find.text('Ситуация'));
      await _press(tester, find.text(rabbit.contexts['rabbit.food']!));
      await _press(tester, find.text('Позы и примеры'));
      await _press(tester, find.text('Стойка на задних лапах'));
      await _press(tester, find.text('Позы и примеры'));
      await _press(tester, find.text('Тянется на носках'));
      expect(find.text('Изменить ответы?'), findsOneWidget);
      await _press(tester, find.text('Отмена'));
      await _press(tester, find.text('Тянется на носках'));
      await _press(tester, find.text('Заменить'));
      await _press(tester, find.text('Мордочка'));
      await _press(
        tester,
        find.byKey(const ValueKey('rabbit.fixed_gaze.unknown')),
      );
      await _press(tester, find.text('Готово'));
      await _press(tester, find.text('Разобрать'));
      final input = store.notebook.episodes.single.result.input;
      expect(input.context, 'rabbit.food');
      expect(input.presence('rabbit.reared'), Presence.seen);
      expect(input.presence('rabbit.tiptoe'), Presence.seen);
      for (final id in ['rabbit.flat_feet', 'rabbit.fixed_gaze']) {
        expect(input.presence(id), Presence.unknown);
        expect(input.signals[id]!.original, Presence.seen);
        expect(input.signals[id]!.origin, Origin.pose);
      }
    },
  );
}
