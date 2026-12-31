import '../domain/catalog.dart';
import '../domain/observation.dart';

/// Familiar search terms help locate an observation. They are never used as
/// evidence. Only a tap on a specific description adds it to the draft.
const _synonyms = {
  'dog.bark': 'гавкает гав лай лает залаяла тявкает',
  'dog.whine': 'скулеж скулит хнычет поскуливает',
  'dog.growl': 'рычание рычит зарычала',
  'dog.howl': 'вой завыла подвывает',
  'dog.wag': 'машет виляет хвостом виляние',
  'dog.low_wag': 'машет виляет хвостом низко',
  'dog.bow': 'поклон кланяется припала передними лапами',
  'dog.sniff': 'нюхает обнюхивает принюхивается запах',
  'dog.tucked': 'поджимает поджала хвост прячет',
  'dog.stiff': 'напряглась скована замерла застыла напряжена',
  'dog.loose': 'расслаблена расслабилась спокойная свободно',
  'dog.ears_back': 'прижала прижимает уши назад',
  'dog.toy': 'мяч мячик приносит палку',
  'dog.belly_up': 'показывает живот перевернулась',
  'dog.lick': 'облизывается',
  'cat.purr': 'мурчит урчит мурлыканье мурчание',
  'cat.meow': 'мяу мяукает мяуканье просит',
  'cat.hiss': 'шипение зашипела',
  'cat.growl': 'рычание рычит зарычала',
  'cat.knead': 'топчется мнет месит лапками плед',
  'cat.rub': 'трется ласкается об ноги головой',
  'cat.tail_flick': 'дергает хвостом машет виляет',
  'cat.sway': 'машет хвостом виляет',
  'cat.slow_blink': 'щурится мигает моргает',
  'cat.chatter': 'щелкает зубами стрекочет',
  'cat.hides': 'спряталась прячется скрывается залезла укрытие',
  'cat.tail_up': 'хвост трубой торчком вверх подняла поднял',
  'cat.puffed_tail': 'распушила пушистый хвост дыбом',
  'cat.half_closed': 'глаза прищурилась прикрыла щурится',
  'cat.ears_flat': 'прижала прижал уши прижимает',
  'cat.pounce': 'прыжок прыгнула на мячик',
  'rabbit.thump': 'топает топнул стучит бьет задней лапой',
  'rabbit.teeth_soft': 'скрипит зубами скрежет постукивает',
  'rabbit.chin_rub': 'метит трется подбородком',
  'rabbit.twist': 'прыгает бинки подскакивает',
  'rabbit.flop': 'падает валится на бок',
  'rabbit.digging': 'копает роет землю',
  'rabbit.honk': 'хрюкает гудит жужжит',
  'rabbit.reared': 'встал столбиком стойка на задних лапах',
  'rabbit.tucked': 'поджал лапки булочка хлебушек',
  'rabbit.tiptoe': 'на носках носочках тянется',
  'rabbit.ears_flat': 'прижал уши прижимает',
  'rabbit.stretched': 'растянулся лежит вытянул лапы',
  'rabbit.hide': 'спрятался прячется домик',
  'rabbit.circle': 'кружит бегает вокруг ног',
};

String _normalize(String text) =>
    text.toLowerCase().replaceAll('ё', 'е').trim();

List<MapEntry<String, Signal>> searchCatalog(Catalog catalog, String query) {
  final names = switch (catalog.species) {
    Species.dog => const {'собака', 'собачка', 'пес', 'щенок'},
    Species.cat => const {'кошка', 'кот', 'котик', 'котенок'},
    Species.rabbit => const {'кролик', 'крольчонок', 'кроличек'},
  };
  final words = _normalize(query)
      .split(RegExp(r'[^а-яa-z0-9]+'))
      .where((word) => word.isNotEmpty && !names.contains(word))
      .toList();
  return catalog.signals.entries.where((entry) {
    final s = entry.value;
    final text = _normalize(
      '${s.group} ${s.label} ${s.question} ${_synonyms[entry.key] ?? ''}',
    );
    return words.every(text.contains);
  }).toList();
}
