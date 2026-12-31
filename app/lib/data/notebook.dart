import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/adaptation.dart';
import '../domain/analysis.dart';
import '../domain/catalog.dart';
import '../domain/observation.dart';
import 'catalog_reader.dart';
import 'storage_guard.dart'
    if (dart.library.js_interop) 'storage_guard_web.dart';

part 'notebook_codec.dart';

class Episode {
  const Episode({
    required this.id,
    required this.date,
    required this.catalog,
    required this.result,
  });

  final String id;
  final DateTime date;
  final Catalog catalog;
  final Analysis result;
}

class Adjustment {
  const Adjustment({
    required this.date,
    required this.vote,
    required this.before,
    required this.after,
    required this.ruleTitle,
    required this.contextLabel,
    required this.previous,
  });

  final DateTime date;
  final Vote vote;
  final int before;
  final int after;
  final String ruleTitle;
  final String contextLabel;
  final Rating? previous;
}

/// Both lists are newest first. A cleared history leaves only the feedback
/// journal, which has enough information to restore the current ballots.
class Notebook {
  const Notebook() : this._(const [], const [], const Adaptation());

  const Notebook._(this.episodes, this.changes, this.adaptation);

  final List<Episode> episodes;
  final List<Adjustment> changes;
  final Adaptation adaptation;

  Notebook add(Episode episode) {
    final result = episode.result;
    if (result.primary == null) return this;
    if (episode.id.trim().isEmpty ||
        episodes.any((e) => e.id == episode.id) ||
        adaptation.votes.any((v) => v.episode == episode.id)) {
      throw ArgumentError('Для нового наблюдения нужен уникальный ID');
    }
    if (result.input.species != episode.catalog.species ||
        result.catalogVersion != episode.catalog.version) {
      throw ArgumentError('Разбор относится к другому каталогу');
    }
    return Notebook._(
      List.unmodifiable([episode, ...episodes]),
      changes,
      adaptation,
    );
  }

  Notebook rate(Episode episode, Hypothesis hypothesis, Rating rating) {
    final saved = episodes.where((e) => e.id == episode.id).firstOrNull;
    final target = saved?.result.ranked
        .where((h) => h.key == hypothesis.key)
        .firstOrNull;
    if (saved == null || target == null) {
      throw ArgumentError('У этого наблюдения нет такой трактовки');
    }
    final vote = target.vote(saved.id, rating);
    final next = adaptation.rate(vote);
    if (identical(next, adaptation)) return this;
    final change = Adjustment(
      date: DateTime.now(),
      vote: vote,
      before: adaptation.tally(vote.key).adjustment,
      after: next.tally(vote.key).adjustment,
      ruleTitle: target.rule.title,
      contextLabel: saved.catalog.contexts[vote.key.context]!,
      previous: _previous(adaptation, vote),
    );
    return Notebook._(episodes, List.unmodifiable([change, ...changes]), next);
  }

  Notebook reset() => Notebook._(episodes, const [], adaptation.reset());

  Notebook clearHistory() => Notebook._(const [], changes, adaptation);
}

Rating? _previous(Adaptation adaptation, Vote vote) => adaptation.votes
    .where((v) => v.episode == vote.episode && v.key == vote.key)
    .firstOrNull
    ?.rating;

abstract interface class NotebookStore {
  Future<Notebook> read();
  Future<void> write(Notebook value);
}

/// A single replacement keeps the log and episode snapshots together even
/// if a quota error prevents the new value being stored.
class LocalNotebookStore implements NotebookStore {
  LocalNotebookStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const key = 'animal_detector.notebook';
  final SharedPreferencesAsync _preferences;
  String? _lastRead;
  bool _ready = false;
  bool _writing = false;

  Future<String?> _raw() async {
    final raw = await _preferences.getString(key);
    if (raw == null) checkMissingKey(key);
    return raw;
  }

  @override
  Future<Notebook> read() async {
    _ready = false;
    final raw = await _raw();
    final value = raw == null ? const Notebook() : _decode(raw);
    _lastRead = raw;
    _ready = true;
    return value;
  }

  @override
  Future<void> write(Notebook value) async {
    if (!_ready || _writing) throw StateError('Сначала прочитайте историю');
    _writing = true;
    try {
      final next = _encode(value);
      final current = await _raw();
      if (current != next) {
        if (current != _lastRead) {
          throw StateError('История изменилась. Откройте приложение заново.');
        }
        await _preferences.setString(key, next);
        if (await _raw() != next) {
          throw StateError('Не удалось проверить запись');
        }
      }
      _lastRead = next;
    } finally {
      _writing = false;
    }
  }
}
