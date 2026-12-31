import 'dart:io';

import 'package:animal_detector/data/catalog_reader.dart';
import 'package:animal_detector/domain/adaptation.dart';
import 'package:animal_detector/domain/analysis.dart';
import 'package:animal_detector/domain/observation.dart';

void show(String title, Analysis analysis) {
  final input = analysis.input;
  stdout.writeln('\n$title • ${input.context}');
  for (final entry in input.signals.entries) {
    stdout.writeln('  ${entry.key} = ${entry.value.effective.name}');
  }
  if (analysis.clarification case final hint?) {
    stdout.writeln('  Недостаточно данных. ${hint.question}');
  }
  if (analysis.ambiguous) {
    stdout.writeln('  У нескольких версий близкие оценки');
  }
  for (final item in analysis.ranked) {
    final result = item.assessment;
    final change = item.tally.adjustment;
    stdout.writeln('  ${item.rule.id} • ${item.rule.title}');
    stdout.writeln(
      '    ${result.matched}/${result.total} = ${item.score.toStringAsFixed(2)}'
      ' • ${item.confidence.name} • поправка ${change >= 0 ? "+" : ""}$change'
      ' • для сортировки ${item.rankScore.toStringAsFixed(2)}',
    );
    for (final part in result.contributions.where(
      (p) => p.role != Role.exclusion,
    )) {
      stdout.writeln(
        '    ${part.id} • ${part.value.name} • ${part.earned}/${part.weight}',
      );
    }
    stdout.writeln(
      '    Факты • ${item.rule.facts.map((f) => f.id).join(", ")}',
    );
  }
}

Future<void> main() async {
  final catalogs = await loadCatalogs((path) => File(path).readAsString());
  for (final catalog in catalogs.values) {
    for (final entry in catalog.examples.entries) {
      final result = analyze(catalog, entry.value.input);
      show('${entry.key} • ${entry.value.title}', result);
    }
  }

  final cat = catalogs[Species.cat]!;
  final input = cat.examples['cat.close']!.input;
  final before = analyze(cat, input);
  final greeting = before.ranked.singleWhere(
    (h) => h.rule.id == 'cat.greeting',
  );
  final updated = const Adaptation().rate(
    greeting.vote('demo-1', Rating.helpful),
  );
  show(
    'cat.close • после «Полезно» за приветствие',
    analyze(cat, input, adaptation: updated),
  );
  show(
    'cat.close • после сброса',
    analyze(cat, input, adaptation: updated.reset()),
  );
}
