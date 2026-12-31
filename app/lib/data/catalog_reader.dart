import 'dart:convert';

import '../domain/catalog.dart';
import '../domain/observation.dart';

typedef _Row = Map<String, Object?>;

Never _invalid(String message) => throw FormatException(message);

_Row _object(Object? value, String field) =>
    value is _Row ? value : _invalid('Ожидался объект в $field');

String _text(Object? value, String field) =>
    value is String && value.trim().isNotEmpty && value == value.trim()
    ? value
    : _invalid('Ожидалась непустая строка в $field');

int _positive(Object? value, String field) =>
    value is int && value > 0 ? value : _invalid('Некорректное число в $field');

List<Object?> _list(_Row row, String field) {
  final items = row[field];
  if (items is! List || items.isEmpty) {
    _invalid('Пустой или неверный список $field');
  }
  return items;
}

Iterable<_Row> _rows(_Row row, String field) =>
    _list(row, field).map((value) => _object(value, field));

T _enum<T extends Enum>(List<T> values, Object? key) => values.firstWhere(
  (v) => v.name == key,
  orElse: () => _invalid('Неизвестное значение $key'),
);

/// References can only resolve in the current species and in the right table.
List<String> _refs(_Row row, String field, Map<String, Object> table) {
  final found = <String>{};
  for (final item in _list(row, field)) {
    final id = _text(item, field);
    if (!table.containsKey(id)) _invalid('Неизвестная ссылка $id в $field');
    if (!found.add(id)) _invalid('Повтор ссылки $id в $field');
  }
  return found.toList();
}

Map<String, int> _weights(_Row row, String field, Map<String, Signal> signals) {
  final weights = _object(row[field], field);
  if (weights.isEmpty) _invalid('Нет признаков в $field');
  return weights.map((id, weight) {
    if (!signals.containsKey(id)) _invalid('Неизвестный признак $id');
    return MapEntry(id, _positive(weight, id));
  });
}

Source _source(_Row row, String id) {
  final url = Uri.tryParse(_text(row['url'], 'url'));
  if (url == null ||
      url.scheme != 'https' ||
      url.host.isEmpty ||
      url.userInfo.isNotEmpty) {
    _invalid('Проверьте ссылку источника $id');
  }
  final accessed = _text(row['accessed'], 'accessed');
  final date = DateTime.tryParse(accessed);
  if (date == null || date.toIso8601String().split('T').first != accessed) {
    _invalid('Проверьте дату доступа у $id');
  }
  return (
    id: id,
    author: _text(row['author'], 'author'),
    title: _text(row['title'], 'title'),
    url: url,
    accessed: accessed,
    version: _positive(row['version'], 'version'),
  );
}

Catalog readCatalog(String json) {
  final root = _object(jsonDecode(json), 'catalog');
  final species = _enum(Species.values, root['species']);
  final version = _positive(root['version'], 'version');
  final ids = <String>{};

  String register(_Row row) {
    final id = _text(row['id'], 'id');
    if (!id.startsWith('${species.name}.') ||
        !RegExp(r'^[a-z]+\.[a-z][a-z0-9_]*$').hasMatch(id)) {
      _invalid('ID $id не соответствует виду ${species.name}');
    }
    if (!ids.add(id)) _invalid('Повтор ID $id');
    return id;
  }

  final signals = <String, Signal>{
    for (final row in _rows(root, 'signals'))
      register(row): (
        label: _text(row['label'], 'label'),
        group: _text(row['group'], 'group'),
        question: _text(row['question'], 'question'),
      ),
  };
  // Archived v1 catalogs predate checks for mutually exclusive postures.
  final exclusive = <List<String>>[];
  if (version >= 2 || root.containsKey('exclusive')) {
    for (final group in _list(root, 'exclusive')) {
      final refs = _refs({'exclusive': group}, 'exclusive', signals);
      if (refs.length < 2) _invalid('Нужно хотя бы два признака в группе');
      exclusive.add(refs);
    }
  }
  final contexts = <String, String>{
    for (final row in _rows(root, 'contexts'))
      register(row): _text(row['label'], 'label'),
  };
  final facts = <String, Fact>{};
  for (final row in _rows(root, 'sources')) {
    final source = _source(row, register(row));
    for (final entry in _rows(row, 'facts')) {
      final id = register(entry);
      facts[id] = (
        id: id,
        section: _text(entry['section'], 'section'),
        summary: _text(entry['summary'], 'summary'),
        source: source,
      );
    }
  }

  final rules = <Rule>[];
  for (final row in _rows(root, 'rules')) {
    final id = register(row);
    final mandatory = _weights(row, 'required', signals);
    final optional = _weights(row, 'optional', signals);
    final excludes = _refs(row, 'excludes', signals);
    // A distinctive action can be informative in the right context, but
    // a single signal alone must never give high confidence.
    if (mandatory.length == 1) {
      final extra = optional.values.fold(0, (a, b) => a + b);
      if (mandatory.values.single >= 3 * extra) {
        _invalid('Слишком большой вес одиночного признака в $id');
      }
    }
    final all = [...mandatory.keys, ...optional.keys, ...excludes];
    if (all.length != all.toSet().length) _invalid('Конфликт признаков в $id');
    for (final group in exclusive) {
      if (group.where(mandatory.containsKey).length > 1) {
        _invalid('Несовместимые обязательные признаки в $id');
      }
    }
    rules.add(
      Rule(
        id: id,
        version: _positive(row['version'], 'version'),
        title: _text(row['title'], 'title'),
        scope: _text(row['scope'], 'scope'),
        facts: _refs(row, 'facts', facts).map((key) => facts[key]!),
        contexts: _refs(row, 'contexts', contexts),
        requiredSignals: mandatory,
        optionalSignals: optional,
        excludes: excludes,
      ),
    );
  }

  final examples = <String, Example>{};
  for (final row in _rows(root, 'examples')) {
    final id = register(row);
    final context = row['context'];
    if (context != null && !contexts.containsKey(context)) {
      _invalid('Неизвестная ситуация в $id');
    }
    final values = _object(row['signals'], 'signals').map((key, value) {
      if (!signals.containsKey(key)) _invalid('Неизвестный признак $key в $id');
      return MapEntry(
        key,
        SignalValue(_enum(Presence.values, value), origin: Origin.example),
      );
    });
    examples[id] = (
      title: _text(row['title'], 'title'),
      input: Observation(
        species: species,
        context: context as String?,
        signals: values,
      ),
    );
  }
  return Catalog(
    species: species,
    version: version,
    label: _text(root['label'], 'label'),
    signals: signals,
    exclusive: exclusive,
    contexts: contexts,
    facts: facts,
    rules: rules,
    examples: examples,
  );
}

Future<Map<Species, Catalog>> loadCatalogs(
  Future<String> Function(String) read,
) async {
  final catalogs = <Species, Catalog>{};
  for (final species in Species.values) {
    final path = 'assets/knowledge/${species.name}.json';
    final catalog = readCatalog(await read(path));
    if (catalog.species != species) _invalid('Неверный вид в $path');
    catalogs[species] = catalog;
  }
  return Map.unmodifiable(catalogs);
}
