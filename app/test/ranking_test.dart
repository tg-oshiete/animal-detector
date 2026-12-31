import 'package:animal_detector/domain/adaptation.dart';
import 'package:animal_detector/domain/analysis.dart';
import 'package:animal_detector/domain/catalog.dart';
import 'package:animal_detector/domain/observation.dart';
import 'package:flutter_test/flutter_test.dart';

// These weights exercise exact boundaries only. Production rules use small
// integers and are loaded separately in examples_test.dart.
const seen = SignalValue(Presence.seen);
const absent = SignalValue(Presence.absent);
const helpful = Rating.helpful;
const unhelpful = Rating.unhelpful;

Rule rule(String id, int matched, {int total = 100}) => Rule(
  id: id,
  version: 1,
  title: id,
  scope: 'Тест границ',
  facts: [],
  contexts: ['home', 'park'],
  requiredSignals: {'pose': 1, 'eyes': matched - 1},
  optionalSignals: {'tail': total - matched},
  excludes: ['block'],
);

Catalog fixture(Iterable<Rule> rules) => Catalog(
  species: Species.dog,
  version: 1,
  label: 'Тест',
  signals: {
    for (final id in ['pose', 'eyes', 'tail', 'block', 'ears', 'nose'])
      id: (label: id, group: 'test', question: '$id?'),
  },
  contexts: {'home': 'Дома', 'park': 'В парке'},
  facts: {},
  rules: rules,
  examples: {},
);

Observation input({String profile = 'default'}) => Observation(
  profile: profile,
  species: Species.dog,
  context: 'home',
  signals: {'pose': seen, 'eyes': seen},
);

void main() {
  test('Допуск с 50, высокое соответствие с 75, без округления до порога', () {
    final catalog = fixture([
      rule('low', 49),
      rule('border', 50),
      rule('medium', 74),
      rule('high', 75),
      rule('almost', 4999, total: 10000),
      rule('near', 7499, total: 10000),
    ]);
    final result = analyze(catalog, input());
    expect(result.ranked.map((h) => (h.rule.id, h.confidence)), [
      ('high', Confidence.high),
      ('near', Confidence.medium),
      ('medium', Confidence.medium),
      ('border', Confidence.medium),
    ]);
    expect(
      result.assessments
          .where((a) => a.decision == Decision.belowThreshold)
          .map((a) => a.score),
      [49.99, 49],
    );
    final refusal = analyze(fixture([rule('only', 49)]), input());
    expect(refusal.primary, isNull);
    expect(refusal.clarification!.signalId, 'tail');
  });

  test('72/71 меняют порядок, 49 с накопленными +6 не проходит', () {
    final catalog = fixture([rule('C', 49), rule('B', 71), rule('A', 72)]);
    final before = analyze(catalog, input());
    expect(before.ranked.map((h) => h.rule.id), ['A', 'B']);
    final oldC = analyze(
      catalog,
      input().withSignal('tail', seen),
    ).ranked.singleWhere((h) => h.rule.id == 'C');
    var state = const Adaptation();
    for (var i = 0; i < 3; i++) {
      state = state.rate(oldC.vote('previous-$i', helpful));
    }
    expect(state.tally(oldC.key).adjustment, 6);
    state = state.rate(before.alternatives.single.vote('today', helpful));
    final after = analyze(catalog, input(), adaptation: state);
    expect(after.ranked.map((h) => (h.rule.id, h.score, h.rankScore)), [
      ('B', 71, 73),
      ('A', 72, 72),
    ]);
    expect(after.primary!.confidence, Confidence.medium);
    expect(after.assessments.last.decision, Decision.belowThreshold);
    expect(after.assessments.last.score, 49);
    expect(after.reordered, isTrue);
    expect(state.reset().votes, isEmpty);
    expect(
      analyze(catalog, input(), adaptation: state.reset()).primary!.rule.id,
      'A',
    );
    expect(before.primary!.rule.id, 'A');
  });

  test('При равном ранге решают исходные баллы, затем ID', () {
    final catalog = fixture([rule('B', 75), rule('A', 73), rule('C', 75)]);
    final before = analyze(catalog, input());
    final state = const Adaptation().rate(
      before.ranked.last.vote('one', helpful),
    );
    final after = analyze(catalog, input(), adaptation: state);
    expect(after.ranked.map((h) => h.rankScore), [75, 75, 75]);
    expect(after.ranked.map((h) => h.rule.id), ['B', 'C', 'A']);
    expect(after.ranked.last.confidence, Confidence.medium);
    expect(after.reordered, isFalse);
    expect(after.ambiguous, isTrue);
  });

  test('Разница ровно в пять баллов считается неоднозначной и для дробей', () {
    final first = rule('A', 2, total: 3);
    final atLimit = rule('B', 37, total: 60);
    final below = rule('C', 36, total: 60);
    expect(analyze(fixture([first, atLimit]), input()).ambiguous, isTrue);
    expect(analyze(fixture([first, below]), input()).ambiguous, isFalse);
  });

  test('Поправка +2 уравнивает дробные баллы без смены лидера', () {
    final catalog = fixture([
      rule('B', 49, total: 75),
      rule('A', 19, total: 30),
    ]);
    final before = analyze(catalog, input());
    final vote = before.alternatives.single.vote('one', helpful);
    final after = analyze(
      catalog,
      input(),
      adaptation: const Adaptation().rate(vote),
    );
    expect(after.ranked.map((h) => h.rule.id), ['B', 'A']);
    expect(after.reordered, isFalse);
  });

  for (final (rating, opposite, sign) in [
    (helpful, unhelpful, 1),
    (unhelpful, helpful, -1),
  ]) {
    test('Повтор, насыщение и замена голоса • ${rating.name}', () {
      final item = analyze(fixture([rule('A', 50)]), input()).primary!;
      final first = item.vote('one', rating);
      var state = const Adaptation().rate(first).rate(first);
      expect(state.votes.length, 1);
      expect(state.tally(item.key).adjustment, 2 * sign);
      final replaced = state.rate(item.vote('one', opposite));
      expect(replaced.votes.length, 1);
      expect(replaced.ratingFor('one', item.key), opposite);
      expect(replaced.ratingFor('two', item.key), isNull);
      expect(replaced.tally(item.key).adjustment, -2 * sign);
      for (final id in ['two', 'three', 'four']) {
        state = state.rate(item.vote(id, rating));
      }
      expect(state.tally(item.key).adjustment, 6 * sign);
      final changed = state.rate(item.vote('one', opposite));
      expect(changed.votes.length, 4);
      expect(changed.tally(item.key).adjustment, 4 * sign);
      expect(state.tally(item.key).adjustment, 6 * sign);
      final retained = analyze(
        fixture([rule('A', 50)]),
        input(),
        adaptation: state,
      );
      expect(retained.primary!.score, 50);
      expect(retained.primary!.rankScore, 50 + 6 * sign);
      expect(state.reset().rate(first).tally(item.key).adjustment, 2 * sign);
    });
  }

  test('Два голоса в эпизоде. Изоляция вида, профиля, ситуации и гипотезы', () {
    final catalog = fixture([rule('A', 75), rule('B', 74)]);
    final pair = analyze(catalog, input()).ranked;
    final state = const Adaptation()
        .rate(pair.first.vote('one', helpful))
        .rate(pair.last.vote('one', unhelpful));
    expect(state.votes.length, 2);
    expect(state.tally(pair.first.key).adjustment, 2);
    expect(state.tally(pair.last.key).adjustment, -2);
    for (final other in [
      input(profile: 'second'),
      input().withContext('park'),
    ]) {
      final analysis = analyze(catalog, other, adaptation: state);
      expect(analysis.ranked.every((h) => h.tally.adjustment == 0), isTrue);
      expect(state.ratingFor('one', analysis.primary!.key), isNull);
      expect(
        () => state.rate(analysis.primary!.vote('one', helpful)),
        throwsArgumentError,
      );
    }
    expect(
      state.tally((
        species: Species.cat,
        profile: 'default',
        context: 'home',
        ruleId: 'A',
      )).adjustment,
      0,
    );
    expect(() => state.rate(pair.first.vote('', helpful)), throwsArgumentError);
  });

  test(
    'Вопрос помогает преодолеть порог вместо уточнения недостижимой версии',
    () {
      final blocked = Rule(
        id: 'weak',
        version: 1,
        title: 'weak',
        scope: 'test',
        facts: [],
        contexts: ['home'],
        requiredSignals: {'pose': 1, 'eyes': 1},
        optionalSignals: {'tail': 1, 'nose': 5},
        excludes: ['block'],
      );
      final possible = Rule(
        id: 'possible',
        version: 1,
        title: 'possible',
        scope: 'test',
        facts: [],
        contexts: ['home'],
        requiredSignals: {'pose': 1, 'ears': 2},
        optionalSignals: {'tail': 1},
        excludes: ['block'],
      );
      final observation = input().withSignal('nose', absent);
      final result = analyze(fixture([blocked, possible]), observation);
      expect(result.clarification!.signalId, 'ears');
      final recheck = analyze(fixture([blocked]), observation);
      expect(recheck.clarification!.signalId, 'nose');
      expect(recheck.clarification!.question, contains('Проверьте'));
    },
  );
}
