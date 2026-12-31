import 'dart:io';

import 'package:animal_detector/data/catalog_reader.dart';
import 'package:animal_detector/domain/adaptation.dart';
import 'package:animal_detector/domain/analysis.dart';
import 'package:animal_detector/domain/catalog.dart';
import 'package:animal_detector/domain/notebook.dart';
import 'package:animal_detector/domain/observation.dart';
import 'package:animal_detector/features/evidence.dart';
import 'package:animal_detector/ui/paper.dart';
import 'package:flutter/material.dart' hide Adaptation;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> showDetails(
  WidgetTester tester,
  Episode episode, {
  int index = 0,
  Future<bool> Function(Uri)? openLink,
  bool large = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(280, 800);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: paperTheme(),
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(large ? 2 : 1)),
          child: SingleChildScrollView(
            child: Column(
              children: [
                Evidence(
                  episode: episode,
                  hypothesis: episode.result.ranked[index],
                  openLink: openLink ?? (_) async => true,
                ),
                ObservationDetails(episode: episode),
                Exclusions(episode: episode),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> press(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  late Catalog dog, cat, rabbit;
  setUpAll(() async {
    final catalogs = await loadCatalogs((path) => File(path).readAsString());
    dog = catalogs[Species.dog]!;
    cat = catalogs[Species.cat]!;
    rabbit = catalogs[Species.rabbit]!;
  });

  Episode calculate(
    Catalog catalog,
    Observation input, [
    Adaptation adaptation = const Adaptation(),
  ]) => Episode(
    id: 'test',
    date: DateTime(2026, 12, 31),
    catalog: catalog,
    result: analyze(catalog, input, adaptation: adaptation),
  );

  testWidgets('Объяснение отличает ответ «Нет» от неизвестного признака', (
    tester,
  ) async {
    final episode = calculate(cat, cat.examples['cat.result']!.input);
    await showDetails(tester, episode, index: 1);
    expect(find.text('Что говорит в пользу этой версии'), findsNothing);
    await press(tester, find.text('Почему'));
    expect(find.text('Что говорит в пользу этой версии'), findsOneWidget);
    expect(find.text(cat.contexts['cat.reunion']!), findsOneWidget);
    expect(find.text('Сама подходит к человеку'), findsOneWidget);
    expect(find.text('Трётся о человека'), findsOneWidget);
    expect(find.text('Почему уверенность средняя'), findsOneWidget);
    expect(find.textContaining('Вы ответили «Нет»'), findsOneWidget);
    expect(
      find.textContaining(cat.signals['cat.purr']!.question),
      findsOneWidget,
    );
    expect(find.text(cat.signals['cat.purr']!.question), findsNothing);
    expect(find.text('На что ещё обратить внимание'), findsOneWidget);
    expect(find.text(cat.signals['cat.follows']!.question), findsOneWidget);
    expect(find.text('Хвост поднят вертикально'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('При полном совпадении не предлагает лишних уточнений', (
    tester,
  ) async {
    final episode = calculate(cat, cat.examples['cat.result']!.input);
    await showDetails(tester, episode);
    await press(tester, find.text('Почему'));
    expect(find.text('Почему уверенность высокая'), findsOneWidget);
    expect(find.textContaining('все характерные признаки'), findsOneWidget);
    expect(find.text('Хвост поднят вертикально'), findsOneWidget);
    expect(find.text('На что ещё обратить внимание'), findsNothing);
    expect(find.textContaining('Вы ответили «Нет»'), findsNothing);
  });

  testWidgets('Один признак объясняет среднюю уверенность', (tester) async {
    final input = Observation(
      species: Species.dog,
      context: 'dog.sound',
    ).answer('dog.bark', Presence.seen);
    await showDetails(tester, calculate(dog, input));
    await press(tester, find.text('Почему'));
    expect(find.text('Лает'), findsOneWidget);
    expect(find.textContaining('один признак'), findsOneWidget);
    expect(find.text(dog.signals['dog.stiff']!.question), findsOneWidget);
  });

  testWidgets('Не предлагает уточнить несовместимое положение ушей', (
    tester,
  ) async {
    final input = rabbit.examples['rabbit.stamp_sound']!.input.answer(
      'rabbit.ears_flat',
      Presence.seen,
    );
    final episode = calculate(rabbit, input);
    final index = episode.result.ranked.indexWhere(
      (h) => h.rule.id == 'rabbit.pause',
    );
    await showDetails(tester, episode, index: index);
    await press(tester, find.text('Почему'));
    expect(find.text('Почему уверенность высокая'), findsOneWidget);
    expect(
      find.textContaining(rabbit.signals['rabbit.ears_flat']!.label),
      findsOneWidget,
    );
    expect(
      find.text(rabbit.signals['rabbit.ears_forward']!.question),
      findsNothing,
    );
    expect(find.text('На что ещё обратить внимание'), findsNothing);
  });

  testWidgets('При той же позе видно, какую версию исключила ситуация', (
    tester,
  ) async {
    final pose = dog.examples['dog.result']!.input;
    final original = calculate(dog, pose).result;
    final changed = calculate(dog, pose.withContext('dog.human_play'));
    expect(
      changed.result.ranked.single.rule.id,
      original.alternatives.single.rule.id,
    );
    await showDetails(tester, changed);
    await press(tester, find.text('Почему'));
    expect(find.text(dog.contexts['dog.human_play']!), findsOneWidget);
    await press(tester, find.text('Почему не подошли другие версии'));
    expect(find.text(original.primary!.rule.title), findsOneWidget);
    expect(
      find.text(
        'Эта версия подходит для другой ситуации — «${dog.contexts['dog.pair_play']}».',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Разбор сохраняет правки и объясняет наблюдения без формул', (
    tester,
  ) async {
    final input = cat.examples['cat.close']!.input;
    final edited = input.withSignal(
      'cat.purr',
      input.signals['cat.purr']!.corrected(Presence.absent),
    );
    final primary = analyze(cat, edited).primary!;
    final state = const Adaptation().rate(
      primary.vote('prior', Rating.helpful),
    );
    await showDetails(tester, calculate(cat, edited, state));
    await press(tester, find.text('Почему'));
    for (final term in [
      'Поправка',
      'баллов',
      'правил',
      'каталога',
      '÷',
      ' / ',
      'отзывы',
    ]) {
      expect(find.textContaining(term), findsNothing);
    }
    await press(tester, find.text('Ваши наблюдения'));
    expect(find.textContaining('Замечено → Отсутствует'), findsOneWidget);
    expect(find.text('Пример · Замечено'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('На 280 при 200% можно прочитать причины и все факты', (
    tester,
  ) async {
    final episode = calculate(dog, dog.examples['dog.context']!.input);
    final rule = episode.result.primary!.rule;
    await showDetails(tester, episode, large: true);
    for (final section in [
      'Почему',
      'Источники',
      'Ваши наблюдения',
      'Почему не подошли другие версии',
    ]) {
      await press(tester, find.text(section));
    }
    expect(find.textContaining(dog.contexts['dog.pair_play']!), findsOneWidget);
    await press(tester, find.textContaining('Остальные версии'));
    expect(
      find.textContaining('С этой версией не согласуется ваш ответ'),
      findsNWidgets(2),
    );
    expect(
      find.textContaining('Вы отметили, что этого не было'),
      findsOneWidget,
    );
    expect(find.text(rule.scope), findsOneWidget);
    for (final fact in rule.facts) {
      expect(find.text(fact.source.title), findsOneWidget);
      expect(find.text(fact.summary), findsOneWidget);
      expect(find.text(fact.section), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Отказ и ошибка открытия источника позволяют скопировать ссылку и повторить',
    (tester) async {
      final episode = calculate(dog, dog.examples['dog.result']!.input);
      final source = episode.result.primary!.rule.facts.first.source;
      final launches = <Uri>[];
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = call.arguments['text'] as String;
          }
          return null;
        },
      );
      await showDetails(
        tester,
        episode,
        openLink: (url) async {
          launches.add(url);
          if (launches.length == 2) {
            throw PlatformException(code: 'no-app');
          }
          return launches.length > 2;
        },
      );
      await press(tester, find.text('Источники'));
      await press(tester, find.byTooltip('Скопировать ссылку').first);
      expect(copied, source.url.toString());
      await press(tester, find.text(source.title));
      expect(find.textContaining('Ссылка не открылась'), findsOneWidget);
      await press(tester, find.text('Повторить'));
      expect(find.textContaining('Ссылка не открылась'), findsOneWidget);
      await press(tester, find.text('Повторить'));
      expect(launches, [source.url, source.url, source.url]);
      expect(find.textContaining('Ссылка не открылась'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('При запрете буфера обмена адрес можно выделить вручную', (
    tester,
  ) async {
    final episode = calculate(dog, dog.examples['dog.result']!.input);
    final source = episode.result.primary!.rule.facts.first.source;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          throw PlatformException(code: 'denied');
        }
        return null;
      },
    );
    await showDetails(tester, episode);
    await press(tester, find.text('Источники'));
    await press(tester, find.byTooltip('Скопировать ссылку').first);
    expect(find.text('Ссылка скопирована'), findsNothing);
    expect(find.textContaining('Выделите адрес вручную'), findsOneWidget);
    expect(
      tester.widget<SelectableText>(find.byType(SelectableText)).data,
      source.url.toString(),
    );
    expect(tester.takeException(), isNull);
  });
}
