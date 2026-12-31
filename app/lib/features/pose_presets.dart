import '../domain/observation.dart';
import '../ui/cat_picture.dart';
import '../ui/dog_picture.dart';
import '../ui/rabbit_picture.dart';

String poseMenuTitle(Species species) => switch (species) {
  Species.dog => 'Позы собак',
  Species.cat => 'Позы кошек',
  Species.rabbit => 'Позы кроликов',
};

/// Only cues visibly depicted in a pose. Context and events before or after
/// the pose must come from the observer.
typedef PosePreset<T extends Enum> = ({
  T pose,
  String title,
  String caption,
  List<String> signals,
});

const dogPoses = <PosePreset<DogPose>>[
  (
    pose: DogPose.bow,
    title: 'Поклон',
    caption: 'Грудь у земли, задняя часть тела поднята. Собака может звать в игру или потягиваться.',
    signals: ['dog.bow'],
  ),
  (
    pose: DogPose.relaxed,
    title: 'Спокойная стойка',
    caption: 'Тело расслаблено, взгляд мягкий. Возможно, собака отдыхает.',
    signals: ['dog.loose', 'dog.soft_eyes'],
  ),
  (
    pose: DogPose.stiff,
    title: 'Застыла',
    caption: 'Тело напряжено. Собака могла насторожиться. Уточните, куда она смотрит.',
    signals: ['dog.stiff'],
  ),
  (
    pose: DogPose.retreat,
    title: 'Отклоняется назад',
    caption: 'Вес смещён назад, уши прижаты, хвост поджат. Возможна тревога.',
    signals: ['dog.leans_back', 'dog.ears_back', 'dog.tucked'],
  ),
  (
    pose: DogPose.belly,
    title: 'На спине',
    caption: 'Живот открыт. Возможны отдых и тревога. Уточните, расслаблено ли тело.',
    signals: ['dog.belly_up'],
  ),
  (
    pose: DogPose.sniff,
    title: 'Нос у земли',
    caption:
        'Обнюхивает землю или траву. Так собака изучает запахи на прогулке.',
    signals: ['dog.sniff'],
  ),
];

const catPoses = <PosePreset<CatPose>>[
  (
    pose: CatPose.greeting,
    title: 'Хвост трубой',
    caption: 'Сама подходит к человеку, подняв хвост. При встрече это может быть приветствием.',
    signals: ['cat.approach', 'cat.tail_up'],
  ),
  (
    pose: CatPose.lounging,
    title: 'Прикрыла глаза',
    caption: 'Глаза полуприкрыты, усы свободно лежат у щёк. Возможно, кошка отдыхает.',
    signals: ['cat.half_closed', 'cat.soft_whiskers'],
  ),
  (
    pose: CatPose.stalking,
    title: 'Следит за целью',
    caption: 'Пригнулась, не отводит взгляд и плавно водит хвостом. Может готовиться к прыжку.',
    signals: ['cat.crouch', 'cat.stare', 'cat.sway'],
  ),
  (
    pose: CatPose.pounce,
    title: 'Прыжок за игрушкой',
    caption: 'В прыжке тянется лапами к игрушке. Так в игре кошка повторяет охотничьи движения.',
    signals: ['cat.pounce'],
  ),
  (
    pose: CatPose.arch,
    title: 'Распушила хвост',
    caption: 'Шерсть на хвосте встала дыбом, уши прижаты. Возможно, кошка испугалась.',
    signals: ['cat.puffed_tail', 'cat.ears_flat'],
  ),
  (
    pose: CatPose.hides,
    title: 'В укрытии',
    caption: 'Спряталась и прижала уши. Так кошка может реагировать на появление гостя.',
    signals: ['cat.hides', 'cat.ears_flat'],
  ),
];

const rabbitPoses = <PosePreset<RabbitPose>>[
  (
    pose: RabbitPose.watch,
    title: 'Стойка на задних лапах',
    caption: 'Стопы на полу, взгляд направлен в одну точку. Может осматриваться после шума.',
    signals: ['rabbit.reared', 'rabbit.flat_feet', 'rabbit.fixed_gaze'],
  ),
  (
    pose: RabbitPose.tiptoe,
    title: 'Тянется на носках',
    caption: 'Приподнял пятки, стоя на задних лапах. Так кролик может тянуться за кормом.',
    signals: ['rabbit.reared', 'rabbit.tiptoe'],
  ),
  (
    pose: RabbitPose.loaf,
    title: 'Подобрал лапы',
    caption: 'Лапы под животом, тело расслаблено, уши отведены назад. Похоже, отдыхает.',
    signals: ['rabbit.tucked', 'rabbit.loose', 'rabbit.ears_rest'],
  ),
  (
    pose: RabbitPose.relaxed,
    title: 'Вытянулся на полу',
    caption: 'Лапы вытянуты, тело расслаблено. Так кролик может отдыхать в знакомом месте.',
    signals: ['rabbit.stretched', 'rabbit.loose'],
  ),
  (
    pose: RabbitPose.tense,
    title: 'Прижался к полу',
    caption: 'Голова опущена, тело напряжено, уши плотно прижаты. Что-то могло его напугать.',
    signals: ['rabbit.crouched', 'rabbit.tense', 'rabbit.ears_flat'],
  ),
  (
    pose: RabbitPose.twist,
    title: 'Прыжок с поворотом',
    caption: 'Все четыре лапы оторваны от пола, тело разворачивается в воздухе. Это может быть игрой.',
    signals: ['rabbit.twist'],
  ),
];
