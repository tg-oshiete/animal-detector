import 'observation.dart';

enum Rating { helpful, unhelpful }

typedef FeedbackKey = ({
  Species species,
  String profile,
  String context,
  String ruleId,
});

typedef Vote = ({String episode, FeedbackKey key, Rating rating});
typedef _Ballot = ({String episode, String ruleId});

class Tally {
  const Tally({this.helpful = 0, this.unhelpful = 0});

  final int helpful;
  final int unhelpful;

  int get adjustment => ((helpful - unhelpful) * 2).clamp(-6, 6);
}

/// Episodes have globally unique IDs. An edit replaces a vote before capping
/// the sum, so changing a fourth positive vote still leaves two net positives.
class Adaptation {
  const Adaptation() : _votes = const {};

  Adaptation._(Map<_Ballot, Vote> votes) : _votes = Map.unmodifiable(votes);

  final Map<_Ballot, Vote> _votes;
  Iterable<Vote> get votes => _votes.values;

  Rating? ratingFor(String episode, FeedbackKey key) {
    final vote = _votes[(episode: episode, ruleId: key.ruleId)];
    return vote != null && vote.key == key ? vote.rating : null;
  }

  Adaptation rate(Vote vote) {
    if (vote.episode.trim().isEmpty) throw ArgumentError('Укажите ID эпизода');
    final ballot = (episode: vote.episode, ruleId: vote.key.ruleId);
    final previous = _votes[ballot];
    if (previous == vote) return this;
    if (votes.any(
      (v) =>
          v.episode == vote.episode &&
          (v.key.species != vote.key.species ||
              v.key.profile != vote.key.profile ||
              v.key.context != vote.key.context),
    )) {
      throw ArgumentError('Ситуация и профиль завершённого эпизода неизменны');
    }
    return Adaptation._({..._votes, ballot: vote});
  }

  Tally tally(FeedbackKey key) {
    var helpful = 0;
    var unhelpful = 0;
    for (final vote in votes) {
      if (vote.key != key) continue;
      switch (vote.rating) {
        case Rating.helpful:
          helpful++;
        case Rating.unhelpful:
          unhelpful++;
      }
    }
    return Tally(helpful: helpful, unhelpful: unhelpful);
  }

  Adaptation reset() => const Adaptation();
}
