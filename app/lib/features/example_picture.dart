import 'package:flutter/material.dart';

import '../ui/cat_picture.dart';
import '../ui/dog_picture.dart';
import '../ui/illustration.dart';
import '../ui/rabbit_picture.dart';

/// The illustration is a cue for recognizing a scene. Only the catalog
/// supplies the editable observations, including any unknown answers.
class ExamplePicture extends StatelessWidget {
  const ExamplePicture({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => switch (id) {
    'dog.result' => const Illustration(DogPose.bow, _playTogether),
    'dog.context' => const Illustration(DogPose.bow, _playWithHuman),
    'dog.refusal' => const Illustration(DogPose.bow, drawDog),
    'dog.happy_return' => _dog(DogPose.bounce, (s) => _sound(s, 162, 34)),
    'dog.greeting_whine' => _dog(DogPose.wag, (s) {
      s.arrow('M63 16 H96 M88 9 L96 16 88 23');
      _hum(s, 138, 57);
    }),
    'dog.toy_offer' => _dog(
      DogPose.offer,
      (s) => s.arrow('M164 40 L170 35 M165 48 H174 M164 56 L170 61'),
    ),
    'dog.bark_at_door' => const Illustration(DogPose.stiff, _door),
    'dog.siren' => const Illustration(DogPose.howl, drawDog),
    'dog.street_scents' => _dog(DogPose.sniff, (s) {
      s.line(
        'M130 99 L126 89 M130 99 L132 87 M136 99 L137 93 M168 99 L172 91',
        color: Sketch.accent,
      );
    }),
    'dog.dinner' => const Illustration(DogPose.lick, _dinner),
    'dog.visitor' => _dog(DogPose.lick, (s) {
      s.arrow('M38 81 Q5 62 25 31 M15 35 L25 31 27 43');
    }),
    'dog.cowering' => const Illustration(DogPose.retreat, drawDog),
    'dog.belly' => const Illustration(DogPose.bellyResting, drawDog),
    'dog.guard_bowl' => _dog(DogPose.block, (s) => _rumble(s, 146, 50)),
    'cat.result' => const Illustration(CatPose.greeting, _atDoor),
    'cat.changed_context' => const Illustration(CatPose.greeting, drawCat),
    'cat.close' => _cat(CatPose.rub, (s) => _hum(s, 10, 59)),
    'cat.refusal' => const Illustration(CatPose.behindChair, drawCat),
    'cat.dinner' => _cat(CatPose.bowl, (s) => _sound(s, 131, 53)),
    'cat.sofa' => _cat(CatPose.knead, (s) => _hum(s, 76, 35)),
    'cat.hand' => _cat(CatPose.nudge, (s) => _hum(s, 11, 76)),
    'cat.swishing' => _cat(CatPose.flick, (s) => _hand(s, 49, 49)),
    'cat.sparrow' => const Illustration(CatPose.crouch, _sparrow),
    'cat.feather' => _cat(
      CatPose.pounce,
      (s) => s.arrow('M19 77 H31 M12 68 H35'),
    ),
    'cat.guest' => _cat(CatPose.hides, (s) => _rumble(s, 112, 82)),
    'cat.tag' => const Illustration(CatPose.reverse, drawCat),
    'cat.argument' => _cat(CatPose.swat, (s) => _rumble(s, 76, 12)),
    'cat.blink' => const Illustration(CatPose.blink, drawCat),
    'rabbit.result' => const Illustration(RabbitPose.alert, drawRabbit),
    'rabbit.refusal' => const Illustration(RabbitPose.upright, drawRabbit),
    'rabbit.stamp_sound' => _rabbit(
      RabbitPose.thump,
      (s) => s.arrow('M15 31 V49 M24 31 V49'),
    ),
    'rabbit.back_ears' => _rabbit(
      RabbitPose.tense,
      (s) => s.arrow('M43 69 H10 M19 62 L10 69 19 76'),
    ),
    'rabbit.growling' => _rabbit(RabbitPose.paw, (s) => _rumble(s, 122, 18)),
    'rabbit.soft_teeth' => _rabbit(RabbitPose.loaf, (s) {
      _hand(s, 75, 43);
      s.arrow('M147 73 L152 77 M153 68 L159 70');
    }),
    'rabbit.lounging' => const Illustration(RabbitPose.flop, drawRabbit),
    'rabbit.running_jump' => _rabbit(
      RabbitPose.twist,
      (s) => s.arrow('M13 44 H31 M7 54 H24'),
    ),
    'rabbit.toy' => const Illustration(RabbitPose.toss, drawRabbit),
    'rabbit.box' => const Illustration(RabbitPose.chin, drawRabbit),
    'rabbit.dinner' => _rabbit(RabbitPose.circle, (s) => _hum(s, 19, 51)),
    'rabbit.search_hay' => _rabbit(RabbitPose.hay, (s) {
      s.line(
        'M137 85 L172 84 M142 85 L167 71',
        color: const Color(0xff758234),
        width: 2.7,
      );
    }),
    'rabbit.contact' => const Illustration(RabbitPose.lick, drawRabbit),
    'rabbit.grooming' => const Illustration(RabbitPose.groom, drawRabbit),
    _ => throw ArgumentError.value(id, 'id', 'Для примера нет иллюстрации'),
  };
}

typedef _Detail = void Function(Sketch);

Widget _dog(DogPose pose, _Detail detail) => Illustration(pose, (s, p) {
  drawDog(s, p);
  detail(s);
});

Widget _cat(CatPose pose, _Detail detail) => Illustration(pose, (s, p) {
  drawCat(s, p);
  detail(s);
});

Widget _rabbit(RabbitPose pose, _Detail detail) => Illustration(pose, (s, p) {
  drawRabbit(s, p);
  detail(s);
});

void _sound(Sketch s, double x, double y) {
  s.at(x, y, () => s.arrow('M1 -6 Q7 0 1 6 M7 -11 Q18 0 7 11'));
}

void _hum(Sketch s, double x, double y) {
  s.at(
    x,
    y,
    () => s.line(
      'M0 0 Q5 -6 10 0 T20 0 M0 8 Q5 2 10 8 T20 8',
      width: 2.6,
      color: Sketch.accent,
    ),
  );
}

void _rumble(Sketch s, double x, double y) {
  s.at(x, y, () => s.arrow('M0 0 L6 -5 L11 4 L17 -5 L22 4 L28 0'));
}

void _hand(Sketch s, double x, double y) {
  s.at(x, y, () {
    s.path(
      'M34 -32 L17 -16 Q10 -15 2 -10 Q-6 -5 1 -3 L14 -7 Q22 -1 28 -4 L42 -12 L55 -22Z',
      const Color(0xffefb995),
    );
    s.line('M14 -7 L21 -11', width: 1.4);
  });
}

void _playTogether(Sketch s, DogPose pose) {
  s.at(2, 25, () => drawDog(s, pose), scale: .51);
  s.at(178, 25, () => drawDog(s, DogPose.relaxed), scale: .51, mirror: true);
  s.arrow('M82 15 V28 M95 15 V28');
}

void _playWithHuman(Sketch s, DogPose pose) {
  s.at(0, 16, () => drawDog(s, pose), scale: .81);
  s.path('M147 13 H170 L168 82 H148Z', const Color(0xff697e9d));
  s.path('M148 82 H168 L170 96 H132 Q126 89 148 82Z', Sketch.ivory);
  s.line('M148 74 H168');
}

void _door(Sketch s, DogPose pose) {
  s.at(0, 23, () => drawDog(s, pose), scale: .75);
  s.path('M145 96 V12 H171 V96Z', const Color(0xffdba16b));
  s.oval(152, 58, 3, 3, Sketch.ivory, border: 1.5);
  s.arrow('M133 26 L137 20 M129 44 H138 M132 62 L137 66');
}

void _dinner(Sketch s, DogPose pose) {
  s.at(-6, 13, () => drawDog(s, pose), scale: .78);
  s.path(
    'M115 61 Q107 75 115 75 Q123 75 115 61Z',
    const Color(0xff84d7ec),
    width: 1.4,
  );
  s.path('M124 79 H170 L164 96 H130Z', Sketch.accent);
  s.line('M128 85 H166', color: Sketch.ivory);
  _sound(s, 123, 49);
}

void _atDoor(Sketch s, CatPose pose) {
  s.path('M124 12 H173 V96 H124Z', const Color(0xfff1d8b7));
  s.oval(132, 42, 3, 3, Sketch.ivory, border: 1.5);
  drawCat(s, pose);
}

void _sparrow(Sketch s, CatPose pose) {
  s.at(0, 17, () => drawCat(s, pose), scale: .82);
  s.line('M135 55 H173 M149 48 V54 M155 48 V54');
  s.path(
    'M141 37 Q140 25 149 28 Q153 29 156 37 L169 32 Q162 47 153 48 Q140 48 141 37Z',
    const Color(0xffdfad89),
  );
  s.path('M141 34 L135 37 L141 39Z', Sketch.ivory, width: 1.3);
  s.oval(145, 33, 1.3, 1.3, Sketch.outline);
  s.line('M148 38 Q150 45 158 40', width: 1.3);
  s.arrow('M132 74 L139 70 M134 81 H142');
}
