import 'dart:async';

import 'package:animal_detector/data/catalog_reader.dart';
import 'package:animal_detector/domain/adaptation.dart' show Rating;
import 'package:animal_detector/domain/analysis.dart' show analyze;
import 'package:animal_detector/domain/catalog.dart';
import 'package:animal_detector/domain/notebook.dart';
import 'package:animal_detector/domain/observation.dart';
import 'package:animal_detector/main.dart';
import 'package:animal_detector/ui/paper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Store implements NotebookStore {
  Notebook saved = const Notebook();
  final attempts = <Notebook>[];
  int reads = 0;
  bool failRead = false;
  bool failWrite = false;
  Completer<void>? pendingWrite;

  @override
  Future<Notebook> read() async {
    reads++;
    if (failRead) throw StateError('Ошибка чтения');
    return saved;
  }

  @override
  Future<void> write(Notebook value) async {
    attempts.add(value);
    if (pendingWrite != null) await pendingWrite!.future;
    if (failWrite) throw StateError('Ошибка записи');
    saved = value;
  }
}

Future<void> _press(
  WidgetTester tester,
  Finder target, {
  bool fails = false,
}) async {
  await Scrollable.ensureVisible(tester.element(target), alignment: .5);
  await tester.pump();
  await tester.tap(target);
  if (fails) {
    // The saving indicator keeps animating behind the retry dialog.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Не удалось сохранить изменения'), findsOneWidget);
  } else {
    await tester.pumpAndSettle();
  }
}

final _markedGroups = find.byWidgetPredicate((widget) {
  final key = widget.key;
  return key is ValueKey<String> && key.value.startsWith('marked.');
});

Finder _dialog(String label) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(label));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Map<Species, Catalog> catalogs;
  late Catalog dog, cat;
  setUpAll(() async {
    catalogs = await loadCatalogs(rootBundle.loadString);
    dog = catalogs[Species.dog]!;
    cat = catalogs[Species.cat]!;
    final font = FontLoader('Onest')
      ..addFont(rootBundle.load('assets/fonts/Onest.ttf'));
    await font.load();
  });

  Future<void> launch(
    WidgetTester tester,
    _Store store, {
    Size size = const Size(1000, 800),
    double scale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      AnimalApp(
        load: () async => catalogs,
        store: store,
        openLink: (_) async => false,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Загрузка, сбой каталога и сбой чтения допускают повтор без записи',
    (tester) async {
      final store = _Store()..failRead = true;
      final ready = Completer<Map<Species, Catalog>>();
      var starts = 0;
      await tester.pumpWidget(
        AnimalApp(
          load: () => starts++ == 0 ? ready.future : Future.value(catalogs),
          store: store,
          openLink: (_) async => false,
        ),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      ready.completeError(const FormatException());
      await tester.pumpAndSettle();
      expect(
        find.text('Не удалось прочитать каталог наблюдений.'),
        findsOneWidget,
      );
      await _press(tester, find.text('Повторить'));
      expect(
        find.textContaining('Не удалось прочитать историю'),
        findsOneWidget,
      );
      expect(find.text('Разобрать'), findsNothing);
      store.failRead = false;
      await _press(tester, find.text('Повторить'));
      expect(find.text('Разобрать'), findsOneWidget);
      expect(store.attempts, isEmpty);
    },
  );

  testWidgets('Закрытие во время загрузки отменяет чтение истории', (
    tester,
  ) async {
    final store = _Store();
    final ready = Completer<Map<Species, Catalog>>();
    await tester.pumpWidget(
      AnimalApp(
        load: () => ready.future,
        store: store,
        openLink: (_) async => false,
      ),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    ready.complete(catalogs);
    await tester.pump();
    expect(store.reads, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Поиск по синониму и выбор ситуации дают осторожную версию', (
    tester,
  ) async {
    final store = _Store();
    await launch(tester, store, size: const Size(390, 844));
    await _press(tester, find.text('Найти признак'));
    await tester.enterText(find.byType(TextField), 'лепечет');
    await tester.pumpAndSettle();
    expect(find.textContaining('Ничего не нашли'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'ГАВКАЕТ!');
    await tester.pumpAndSettle();
    await _press(
      tester,
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(dog.signals['dog.bark']!.label),
      ),
    );
    expect(store.attempts, isEmpty);
    await _press(tester, find.byKey(const ValueKey('suggest.dog.sound')));
    expect(find.textContaining('Есть совпадение'), findsOneWidget);
    await _press(tester, find.text('Разобрать'));
    final result = store.saved.episodes.single.result;
    expect(result.primary!.rule.id, 'dog.sound_bark');
    expect(result.primary!.score, 60);
    expect(result.input.signals.keys, ['dog.bark']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Ответ прямо на экране уточнения сохраняет исходный пример', (
    tester,
  ) async {
    final store = _Store();
    await launch(tester, store, size: const Size(320, 680));
    await _press(tester, find.text('Позы и примеры'));
    await _press(tester, find.text(dog.examples['dog.refusal']!.title));
    await _press(tester, find.text('Разобрать'));
    expect(store.attempts, isEmpty);
    await _press(tester, find.text('Да'));
    final result = store.saved.episodes.single.result;
    expect(result.primary!.rule.id, 'dog.resume_play');
    final pause = result.input.signals['dog.pause']!;
    expect(pause.original, Presence.unknown);
    expect(pause.correction, Presence.seen);
    await _press(tester, find.byType(BackButton));
    expect(
      find.textContaining(dog.signals['dog.pause']!.label),
      findsOneWidget,
    );
  });

  testWidgets(
    'При отказе от гипотезы можно исправить ввод, не теряя исходные ответы',
    (tester) async {
      final store = _Store();
      await launch(tester, store, size: const Size(320, 680));
      await _press(tester, find.text('Кошка'));
      await _press(tester, find.text('Позы и примеры'));
      await _press(tester, find.text(cat.examples['cat.refusal']!.title));
      await _press(tester, find.text('Разобрать'));
      expect(find.text('Не знаю').hitTestable(), findsOneWidget);
      await _press(tester, find.text('Не знаю'));
      expect(find.textContaining('Да · Хвост поднят'), findsOneWidget);
      await _press(tester, find.text('Разобрать'));
      await _press(tester, find.text('Нет'));
      expect(find.text('Мало данных'), findsOneWidget);
      expect(find.text('Почему не подошли другие версии'), findsNothing);
      expect(find.text('Выбрать ситуацию'), findsNothing);
      expect(store.attempts, isEmpty);
      await _press(tester, find.text('Изменить ввод'));
      expect(find.textContaining('Нет · Сама подходит'), findsOneWidget);
      expect(find.textContaining('Да · Хвост поднят'), findsOneWidget);
      expect(find.text('Что ещё вы заметили?'), findsNothing);
    },
  );

  testWidgets('В настройках только управление данными, черновик сохраняется', (
    tester,
  ) async {
    final store = _Store();
    await launch(tester, store, size: const Size(390, 844));
    await _press(tester, find.text('Кошка'));
    await _press(tester, find.text('Позы и примеры'));
    await _press(tester, find.text(cat.examples['cat.result']!.title));
    await _press(tester, find.byTooltip('Настройки'));
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('Оформление'), findsNothing);
    expect(find.text('Отзывы и поправки'), findsNothing);
    expect(find.text('Данные на устройстве'), findsOneWidget);
    await _press(tester, find.byType(BackButton));
    expect(tester.element(find.byType(Scaffold)).accent, coastAccent);
    expect(find.text(cat.contexts['cat.reunion']!), findsOneWidget);
    expect(store.attempts, isEmpty);
  });

  testWidgets('Пустой ввод просит ситуацию и не заполняет историю', (
    tester,
  ) async {
    final store = _Store();
    await launch(tester, store, size: const Size(390, 844));
    await _press(tester, find.text('Разобрать'));
    expect(store.attempts, isEmpty);
    await _press(tester, find.text('Выбрать ситуацию'));
    await _press(tester, find.text(dog.contexts['dog.pair_play']!));
    expect(find.text(dog.contexts['dog.pair_play']!), findsOneWidget);
    await _press(tester, find.byTooltip('История'));
    expect(find.text('История пуста'), findsOneWidget);
    expect(store.attempts, isEmpty);
  });

  testWidgets('Смена вида и очистка удаляют ответы и ситуацию', (tester) async {
    final store = _Store();
    await launch(tester, store, size: const Size(768, 1024));
    await _press(tester, find.text('Позы и примеры'));
    await _press(tester, find.text(dog.examples['dog.result']!.title));
    expect(find.text(dog.contexts['dog.pair_play']!), findsOneWidget);
    expect(find.textContaining(dog.signals['dog.bow']!.label), findsOneWidget);
    await _press(tester, find.text('Кошка'));
    expect(find.text('Что происходило?'), findsOneWidget);
    expect(find.textContaining(dog.signals['dog.bow']!.label), findsNothing);
    expect(find.text('Звуки'), findsOneWidget);
    await _press(tester, find.text('Позы и примеры'));
    await _press(tester, find.text(cat.examples['cat.result']!.title));
    expect(find.text(cat.contexts['cat.reunion']!), findsOneWidget);
    await _press(tester, find.text('Очистить'));
    expect(find.text('Что происходило?'), findsOneWidget);
    expect(_markedGroups, findsNothing);
    await _press(tester, find.text('Собака'));
    expect(_markedGroups, findsNothing);
    expect(store.attempts, isEmpty);
  });

  testWidgets('Можно очистить исходный ответ после правки на «Не видно»', (
    tester,
  ) async {
    final store = _Store();
    await launch(tester, store);
    for (final choice in [Presence.seen, Presence.unknown]) {
      await _press(tester, find.text('Поза'));
      await _press(tester, find.byKey(ValueKey('dog.bow.${choice.name}')));
      await _press(tester, find.text('Готово'));
    }
    expect(_markedGroups, findsNothing);
    await _press(tester, find.text('Очистить'));
    expect(find.text('Очистить'), findsNothing);
    expect(store.attempts, isEmpty);
  });

  testWidgets('Поздняя запись не открывает ответ после смены вида', (
    tester,
  ) async {
    final store = _Store()..pendingWrite = Completer<void>();
    await launch(tester, store);
    await _press(tester, find.text('Позы и примеры'));
    await _press(tester, find.text(dog.examples['dog.result']!.title));
    await tester.tap(find.text('Разобрать'));
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Кошка'));
    await tester.pump();
    expect(find.text('Звуки'), findsOneWidget);
    store.pendingWrite!.complete();
    await tester.pumpAndSettle();
    expect(store.saved.episodes.single.result.input.species, Species.dog);
    expect(find.text('Разбор'), findsNothing);
    expect(find.text('Звуки'), findsOneWidget);
    expect(find.text('Что происходило?'), findsOneWidget);
  });

  testWidgets('Поздняя запись повтора не заменяет форму после ухода с экрана', (
    tester,
  ) async {
    final store = _Store();
    await launch(tester, store);
    await _press(tester, find.text('Позы и примеры'));
    await _press(tester, find.text(dog.examples['dog.result']!.title));
    await _press(tester, find.text('Разобрать'));
    store.pendingWrite = Completer<void>();
    await tester.tap(find.text('Повторить'));
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Изменить ввод'));
    // The popped result is still mounted during its exit transition.
    await tester.pump();
    store.pendingWrite!.complete();
    await tester.pumpAndSettle();
    expect(store.saved.episodes, hasLength(2));
    expect(find.text('Разбор'), findsNothing);
    expect(find.text(dog.contexts['dog.pair_play']!), findsOneWidget);
    expect(find.text('Разобрать'), findsOneWidget);
  });

  testWidgets('Ошибка записи на предыдущем экране не блокирует историю', (
    tester,
  ) async {
    final store = _Store()
      ..failWrite = true
      ..pendingWrite = Completer<void>();
    await launch(tester, store);
    await _press(tester, find.text('Позы и примеры'));
    await _press(tester, find.text(dog.examples['dog.result']!.title));
    await tester.tap(find.text('Разобрать'));
    await tester.pump();
    await tester.tap(find.text('История'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    store.pendingWrite!.complete();
    await tester.pumpAndSettle();
    expect(find.text('История пуста'), findsOneWidget);
    expect(find.text('Не удалось сохранить изменения'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(store.attempts, hasLength(1));
  });

  testWidgets('Завершение записи после закрытия приложения безопасно', (
    tester,
  ) async {
    final store = _Store()..pendingWrite = Completer<void>();
    await launch(tester, store);
    await _press(tester, find.text('Позы и примеры'));
    await _press(tester, find.text(dog.examples['dog.result']!.title));
    await tester.tap(find.text('Разобрать'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    store.pendingWrite!.complete();
    await tester.pumpAndSettle();
    expect(store.saved.episodes, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  test('Контраст текста на основных фонах не ниже 4,5 к 1', () {
    // Use the foreground colors, not rasterized glyph edges. At 14–15 px
    // the most frequent dark pixel in Onest can be an antialiased edge.
    for (final (dark, light) in [
      (ink, coastCanvas),
      (muted, coastCanvas),
      (coastAccent, coastTint),
      (coastAccent, coastCanvas),
      (coastAccent, Colors.white),
    ]) {
      final ratio =
          (light.computeLuminance() + .05) / (dark.computeLuminance() + .05);
      expect(ratio, greaterThanOrEqualTo(4.5));
    }
  });

  testWidgets('Ручной ввод кролика, подписи и размеры целей на 320', (
    tester,
  ) async {
    final store = _Store();
    final rabbit = catalogs[Species.rabbit]!;
    Future<void> checkTargets() async {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }

    await launch(tester, store, size: const Size(320, 680));
    expect(find.text('Движение').hitTestable(), findsOneWidget);
    await _press(tester, find.text('Кролик'));
    await checkTargets();
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await _press(tester, find.text('Ситуация'));
    await _press(tester, find.text(rabbit.contexts['rabbit.noise']!));
    for (final id in [
      'rabbit.reared',
      'rabbit.ears_forward',
      'rabbit.fixed_gaze',
    ]) {
      await _press(tester, find.text(rabbit.signals[id]!.group));
      await checkTargets();
      await _press(tester, find.byKey(ValueKey('$id.seen')));
      await _press(tester, find.text('Готово'));
    }
    await _press(tester, find.text('Разобрать'));
    await checkTargets();
    final result = store.saved.episodes.single.result;
    expect(
      result.input.signals.values.map((s) => s.origin),
      everyElement(Origin.manual),
    );
    expect(result.primary!.rule.id, 'rabbit.alert');
    expect(result.alternatives.single.rule.id, 'rabbit.survey');
    expect(find.text(result.primary!.rule.title), findsOneWidget);
    expect(find.text(result.alternatives.single.rule.title), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (size, scale) in [
    (const Size(320, 680), 2.0),
    (const Size(1000, 800), 1.0),
    (const Size(1280, 800), 2.0),
  ]) {
    testWidgets(
      'Уточнение до результата при ширине ${size.width} и масштабе $scale',
      (tester) async {
        final store = _Store();
        await launch(tester, store, size: size, scale: scale);
        await _press(tester, find.text('Позы и примеры'));
        await _press(tester, find.text(dog.examples['dog.refusal']!.title));
        await _press(tester, find.text('Разобрать'));
        expect(find.text(dog.signals['dog.pause']!.question), findsOneWidget);
        expect(find.text('Почему не подошли другие версии'), findsNothing);
        expect(store.attempts, isEmpty);
        await _press(
          tester,
          find.text('Открыть раздел «${dog.signals['dog.pause']!.group}»'),
        );
        await _press(tester, find.byKey(const ValueKey('dog.pause.seen')));
        await _press(tester, find.text('Готово'));
        await _press(tester, find.text('Разобрать'));
        final result = store.saved.episodes.single.result;
        final corrected = result.input.signals['dog.pause']!;
        expect(corrected.origin, Origin.example);
        expect(corrected.original, Presence.unknown);
        expect(corrected.correction, Presence.seen);
        expect(result.primary!.rule.id, 'dog.resume_play');
        expect(result.ranked, hasLength(1));
        expect(find.text(result.primary!.rule.title), findsOneWidget);
        expect(find.text('Полезно'), findsOneWidget);
        await _press(tester, find.text('Изменить ввод'));
        expect(
          find.textContaining(dog.signals['dog.pause']!.label),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Повтор не дублирует запись, отмена не меняет отзыв', (
    tester,
  ) async {
    final store = _Store()..failWrite = true;
    await launch(tester, store);
    await _press(tester, find.text('Позы и примеры'));
    await _press(tester, find.text(dog.examples['dog.result']!.title));
    await _press(tester, find.text('Разобрать'), fails: true);
    expect(store.saved.episodes, isEmpty);
    expect(find.text('Полезно'), findsNothing);
    store.failWrite = false;
    await _press(tester, _dialog('Повторить'));
    expect(store.attempts, hasLength(2));
    expect(store.attempts.first, same(store.attempts.last));
    final snapshot = store.saved.episodes.single;
    expect(snapshot.result.ranked, hasLength(2));
    await _press(tester, find.text('Полезно').first);
    final before = store.saved;
    expect(before.changes.single.vote.rating, Rating.helpful);
    store.failWrite = true;
    await _press(tester, find.text('Не подошло').first, fails: true);
    await _press(tester, _dialog('Отмена'));
    expect(store.saved, same(before));
    store.failWrite = false;
    await _press(tester, find.text('Повторить'));
    expect(store.saved.episodes, hasLength(2));
    expect(store.saved.episodes.first.result.primary!.tally.adjustment, 2);
    expect(snapshot.result.primary!.tally.adjustment, 0);
    expect(tester.takeException(), isNull);
  });

  for (final (species, example, first, second) in [
    (
      Species.dog,
      'dog.happy_return',
      'dog.attention_bark',
      'dog.friendly_motion',
    ),
    (Species.cat, 'cat.close', 'cat.attention', 'cat.greeting'),
    (Species.rabbit, 'rabbit.stamp_sound', 'rabbit.pause', 'rabbit.warning'),
  ]) {
    testWidgets('$example — отзыв влияет только на повторы до сброса', (
      tester,
    ) async {
      final store = _Store();
      await launch(tester, store, size: const Size(390, 844));
      final catalog = catalogs[species]!;
      await _press(tester, find.text(catalog.label));
      await _press(tester, find.text('Позы и примеры'));
      await _press(tester, find.text(catalog.examples[example]!.title));
      await _press(tester, find.text('Разобрать'));
      final initial = store.saved.episodes.single.result;
      expect(initial.primary!.score, initial.alternatives.single.score);
      expect(initial.primary!.rule.id, first);
      await _press(tester, find.text('Полезно').last);
      expect(store.saved.changes.single.vote.key.ruleId, second);
      expect(find.textContaining('учтём ваш отзыв'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await launch(tester, store);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Сохранённые разборы'), findsOneWidget);
      await _press(tester, find.text(initial.primary!.rule.title));
      expect(find.text('Сохранённый разбор'), findsOneWidget);
      expect(find.textContaining('Ваши отзывы изменили порядок'), findsNothing);
      await _press(tester, find.text('Повторить'));
      expect(
        find.textContaining('Ваши отзывы изменили порядок'),
        findsOneWidget,
      );
      final adjusted = store.saved.episodes.first.result;
      expect(adjusted.primary!.rule.id, second);
      expect(adjusted.primary!.score, initial.alternatives.single.score);
      expect(adjusted.primary!.tally.adjustment, 2);
      final previousVote = find.textContaining('«Полезно» 1 раз');
      await _press(tester, find.text('Почему').first);
      expect(previousVote, findsOneWidget);
      expect(find.textContaining('на 2-м месте'), findsOneWidget);

      await _press(tester, find.byType(BackButton));
      await _press(tester, find.byType(BackButton));
      await _press(tester, find.text('Настройки'));
      expect(find.text('Журнал поправок'), findsNothing);
      await _press(tester, find.text('Сбросить отзывы'));
      await _press(tester, _dialog('Отмена'));
      expect(store.saved.changes, hasLength(1));
      await _press(tester, find.text('Сбросить отзывы'));
      await _press(tester, _dialog('Сбросить'));
      expect(store.saved.changes, isEmpty);
      expect(store.saved.episodes, hasLength(2));
      await _press(tester, find.byType(BackButton));
      await _press(tester, find.text('История'));
      await _press(tester, find.text(adjusted.primary!.rule.title));
      await _press(tester, find.text('Почему').first);
      expect(previousVote, findsOneWidget);
      await _press(tester, find.byType(BackButton));
      await _press(tester, find.text('Повторить').first);
      await _press(tester, find.text('Почему').first);
      expect(previousVote, findsNothing);
      expect(store.saved.episodes.first.result.primary!.rule.id, first);
      expect(store.saved.episodes[1].result.primary!.rule.id, second);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Отзыв об одной версии объясняет смену места у другой', (
    tester,
  ) async {
    final store = _Store();
    final input = cat.examples['cat.close']!.input;
    final result = analyze(cat, input);
    final ratings = [Rating.helpful, Rating.unhelpful, Rating.unhelpful];
    for (final (i, rating) in ratings.indexed) {
      final episode = Episode(
        id: 'cat-$i',
        date: DateTime.utc(2025, 1, i + 1),
        catalog: cat,
        result: result,
      );
      store.saved = store.saved
          .add(episode)
          .rate(episode, result.primary!, rating);
    }

    await launch(tester, store, size: const Size(390, 844));
    await _press(tester, find.byTooltip('История'));
    await _press(tester, find.text('Повторить').first);
    await _press(tester, find.text('Почему').first);
    expect(find.textContaining('отзывы о других версиях'), findsOneWidget);
    await _press(tester, find.text('Почему').last);
    expect(
      find.textContaining('«Полезно» 1 раз и «Не подошло» 2 раза'),
      findsOneWidget,
    );
  });

  testWidgets('Три близкие версии можно сравнить в сохранённом разборе', (
    tester,
  ) async {
    final input = Observation(species: Species.cat, context: 'cat.reunion')
        .answer('cat.slow_blink', Presence.seen)
        .answer('cat.follows', Presence.seen)
        .answer('cat.meow', Presence.seen);
    final episode = Episode(
      id: 'test',
      date: DateTime.utc(2025),
      catalog: cat,
      result: analyze(cat, input),
    );
    final store = _Store()..saved = const Notebook().add(episode);
    await launch(tester, store, size: const Size(390, 844));
    await _press(tester, find.byTooltip('История'));
    await _press(tester, find.text(episode.result.primary!.rule.title));
    expect(find.textContaining('Несколько версий'), findsOneWidget);
    expect(find.text('Почему'), findsNWidgets(3));
    await _press(tester, find.text('Ещё 2'));
    expect(
      find.text(episode.result.alternatives.first.rule.title).hitTestable(),
      findsOneWidget,
    );
    expect(store.attempts, isEmpty);
  });

  testWidgets('Удаление истории требует подтверждения и оставляет отзывы', (
    tester,
  ) async {
    final store = _Store();
    await launch(tester, store, size: const Size(320, 680), scale: 2);
    await _press(tester, find.text('Позы и примеры'));
    await _press(tester, find.text(dog.examples['dog.context']!.title));
    await _press(tester, find.text('Разобрать'));
    await _press(tester, find.text('Не подошло'));
    final vote = store.saved.adaptation.votes.single;
    await _press(tester, find.byType(BackButton));
    await _press(tester, find.byTooltip('Настройки'));
    await _press(tester, find.text('Удалить историю'));
    await _press(tester, _dialog('Отмена'));
    expect(store.saved.episodes, hasLength(1));
    await _press(tester, find.text('Удалить историю'));
    await _press(tester, _dialog('Удалить'));
    expect(store.saved.episodes, isEmpty);
    expect(store.saved.changes.single.vote, vote);
    expect(store.saved.adaptation.tally(vote.key).adjustment, -2);
    expect(tester.takeException(), isNull);
  });
}
