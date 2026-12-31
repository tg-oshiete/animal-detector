import 'dart:math';

import 'package:flutter/foundation.dart';

import '../domain/analysis.dart';
import '../domain/catalog.dart';
import '../domain/notebook.dart';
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
  bool _disposed = false;
  final _random = Random.secure();

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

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

  /// Keep the same snapshot and block concurrent writes while awaiting retry.
  Future<bool> save(
    Notebook next, {
    required Future<bool> Function() shouldRetry,
  }) async {
    if (_saving || _disposed) return false;
    if (identical(next, book)) return true;
    _saving = true;
    notifyListeners();
    try {
      while (!_disposed) {
        try {
          await _store.write(next);
          _book = next;
          return true;
        } catch (_) {
          if (_disposed || !await shouldRetry()) return false;
        }
      }
      return false;
    } finally {
      _saving = false;
      if (!_disposed) notifyListeners();
    }
  }
}
