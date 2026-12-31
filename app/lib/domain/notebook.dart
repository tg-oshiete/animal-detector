import 'adaptation.dart';
import 'analysis.dart';
import 'catalog.dart';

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

  /// Rebuild the current votes without recalculating past analyses.
  /// Clearing history preserves votes, so an episode may already be gone.
  factory Notebook.restore({
    required List<Episode> episodes,
    required List<Adjustment> changes,
  }) {
    final byId = {for (final episode in episodes) episode.id: episode};
    if (byId.length != episodes.length) {
      throw ArgumentError('Повтор ID наблюдения');
    }
    var adaptation = const Adaptation();
    for (final change in changes.reversed) {
      final vote = change.vote;
      final episode = byId[vote.episode];
      if (episode != null) {
        final target = episode.result.ranked
            .where((item) => item.key == vote.key)
            .firstOrNull;
        if (target == null ||
            target.rule.title != change.ruleTitle ||
            episode.catalog.contexts[vote.key.context] != change.contextLabel) {
          throw ArgumentError('Отзыв не соответствует сохранённому разбору');
        }
      }
      final previous = adaptation.ratingFor(vote.episode, vote.key);
      if (previous != change.previous ||
          previous == vote.rating ||
          adaptation.tally(vote.key).adjustment != change.before) {
        throw ArgumentError('Нарушена последовательность отзывов');
      }
      adaptation = adaptation.rate(vote);
      if (adaptation.tally(vote.key).adjustment != change.after) {
        throw ArgumentError('Поправка не соответствует отзывам');
      }
    }
    return Notebook._(
      List.unmodifiable(episodes),
      List.unmodifiable(changes),
      adaptation,
    );
  }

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
      previous: adaptation.ratingFor(vote.episode, vote.key),
    );
    return Notebook._(episodes, List.unmodifiable([change, ...changes]), next);
  }

  Notebook reset() => Notebook._(episodes, const [], adaptation.reset());

  Notebook clearHistory() => Notebook._(const [], changes, adaptation);
}

abstract interface class NotebookStore {
  Future<Notebook> read();
  Future<void> write(Notebook value);
}
