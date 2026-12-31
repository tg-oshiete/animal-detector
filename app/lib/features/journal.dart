import 'dart:math';

import 'package:flutter/material.dart';

import '../data/notebook.dart';
import '../domain/analysis.dart';
import '../domain/catalog.dart';
import '../domain/observation.dart';

/// The draft stays outside the notebook. Only a successful write publishes a
/// new snapshot to all routes, including an already open history list.
class Journal extends ChangeNotifier {
  Journal(this.catalogs, this._store, this._book, this.openLink);

  final Map<Species, Catalog> catalogs;
  final NotebookStore _store;
  final Future<bool> Function(Uri) openLink;
  Notebook _book;
  Notebook get book => _book;
  bool _saving = false;
  bool get saving => _saving;
  final _random = Random.secure();

  Episode compute(Observation input) {
    final catalog = catalogs[input.species]!;
    final now = DateTime.now();
    return Episode(
      id: '${now.microsecondsSinceEpoch}-${_random.nextInt(1 << 30)}-${_random.nextInt(1 << 30)}',
      date: now,
      catalog: catalog,
      result: analyze(catalog, input, adaptation: book.adaptation),
    );
  }

  /// Replay against today's catalog only for an explicit new calculation.
  Observation? editable(Episode episode) {
    final input = episode.result.input;
    final catalog = catalogs[input.species]!;
    if ((input.context != null &&
            !catalog.contexts.containsKey(input.context)) ||
        !input.signals.keys.every(catalog.signals.containsKey)) {
      return null;
    }
    return input;
  }

  Future<bool> save(BuildContext context, Notebook next) async {
    if (_saving) return false;
    if (identical(next, book)) return true;
    _saving = true;
    notifyListeners();
    try {
      while (context.mounted) {
        try {
          await _store.write(next);
          _book = next;
          return true;
        } catch (_) {
          if (!context.mounted) return false;
          final retry = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              scrollable: true,
              title: const Text('Не удалось сохранить изменения'),
              content: const Text(
                'Проверьте свободное место и доступ к хранилищу. Если история изменилась в другой вкладке, откройте приложение заново.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Отмена'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Повторить'),
                ),
              ],
            ),
          );
          if (retry != true) return false;
        }
      }
      return false;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }
}

String ratingText(bool helpful) => helpful ? 'Полезно' : 'Не подошло';
