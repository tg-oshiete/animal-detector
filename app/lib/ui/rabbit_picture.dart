import 'package:flutter/material.dart';

import 'illustration.dart';

enum RabbitPose {
  sitting,
  standing,
  tiptoe,
  flat,
  tense,
  relaxed,
  stretched,
  tucked,
  forward,
  earsFlat,
  resting,
  stare,
  glance,
  twitch,
  chin,
  sniff,
  bump,
  paw,
  thump,
  dig,
  flop,
  twist,
  run,
  freeze,
  toss,
  hay,
  chewing,
  together,
  groom,
  circle,
  leave,
  hide,
  lick,
  apart,
  watch,
  alert,
  upright,
  loaf,
}

const _fur = Color(0xffc7aa98);
const _shadow = Color(0xff937364);
const _light = Sketch.ivory;
const _ink = Sketch.outline;

void drawRabbit(Sketch s, RabbitPose pose) {
  switch (pose) {
    case RabbitPose.standing ||
        RabbitPose.tiptoe ||
        RabbitPose.paw ||
        RabbitPose.upright ||
        RabbitPose.alert ||
        RabbitPose.watch:
      _standing(s, pose);
    case RabbitPose.stare ||
        RabbitPose.glance ||
        RabbitPose.twitch ||
        RabbitPose.chin ||
        RabbitPose.sniff ||
        RabbitPose.bump ||
        RabbitPose.lick ||
        RabbitPose.chewing:
      s.at(85, 65, () => _head(s, pose), scale: 1.33);
      if (pose == RabbitPose.stare) {
        s.at(112, 58, () => _gaze(s));
      }
      if (pose == RabbitPose.glance) {
        s.arrow(
          'M122 44 Q131 33 146 28 M139 37 L146 28 135 25 M123 53 Q143 58 148 76 M138 71 L148 76 151 65',
        );
      }
      if (pose == RabbitPose.chin || pose == RabbitPose.sniff) {
        final rub = pose == RabbitPose.chin;
        s.path(
          rub ? 'M83 100 V87 H145 V100Z' : 'M132 100 V67 H168 V100Z',
          const Color(0xffdfab61),
        );
        if (rub) s.arrow('M90 95 H126 L121 90 M126 95 L121 100');
      }
      if (pose == RabbitPose.bump || pose == RabbitPose.lick) {
        s.path(
          'M143 13 L140 46 Q128 61 131 69 Q135 73 141 66 L139 84 Q144 94 156 82 L161 54 160 13',
          const Color(0xffefb995),
        );
      }
      if (pose == RabbitPose.lick) {
        s.path(
          'M111 79 Q127 92 138 77 Q141 66 129 71 L114 77Z',
          Sketch.rose,
          width: 1.5,
        );
      }
      if (pose == RabbitPose.twitch ||
          pose == RabbitPose.sniff ||
          pose == RabbitPose.bump) {
        s.arrow('M127 60 L134 52 M130 66 H139 M127 72 L134 79');
      }
      if (pose == RabbitPose.chewing) {
        s.line(
          'M100 78 L148 90 M108 81 L137 70',
          color: const Color(0xff51763b),
          width: 3.3,
        );
      }
    case RabbitPose.stretched ||
        RabbitPose.relaxed ||
        RabbitPose.flop ||
        RabbitPose.twist ||
        RabbitPose.run:
      _long(s, pose);
    case RabbitPose.apart:
      s.at(1, 23, () => _sitting(s, RabbitPose.sitting), scale: .49);
      s.at(
        179,
        23,
        () => _sitting(s, RabbitPose.sitting),
        scale: .49,
        mirror: true,
      );
    case RabbitPose.groom:
      s.at(6, 24, () => _sitting(s, RabbitPose.sitting), scale: .67);
      s.at(
        187,
        35,
        () => _long(s, RabbitPose.relaxed),
        scale: .66,
        mirror: true,
      );
      s.oval(100, 67, 2.7, 5, Sketch.rose, border: 1.2);
      s.arrow('M111 45 L108 54 M121 51 L115 58');
    case RabbitPose.together:
      s.at(12, 21, () => _sitting(s, RabbitPose.sitting), scale: .62);
      s.at(
        169,
        23,
        () => _sitting(s, RabbitPose.sitting),
        scale: .62,
        mirror: true,
      );
    case RabbitPose.circle || RabbitPose.leave:
      s.at(
        149,
        22,
        () => _sitting(s, RabbitPose.sitting),
        scale: .72,
        mirror: true,
      );
      s.path('M141 23 L157 23 L155 84 Q137 92 144 96 H165 V23', _ink);
      s.arrow(
        pose == RabbitPose.circle
            ? 'M27 67 C4 104 169 111 169 79 Q169 68 142 62 M149 71 L142 62 152 58'
            : 'M83 28 H28 L37 20 M28 28 L37 36',
      );
    case RabbitPose.hide:
      s.path('M24 96 V38 L79 10 L146 38 V96Z', _fur);
      s.path('M63 96 V67 Q81 29 107 64 V96Z', _shadow);
      s.at(90, 81, () => _head(s, RabbitPose.earsFlat), scale: .74);
    default:
      _sitting(s, pose);
  }
}

void _gaze(Sketch s) {
  s.arrow('M0 0 H33 M25 -8 L33 0 25 8');
  s.oval(46, 0, 6, 6, Sketch.accent);
}

void _ears(Sketch s, RabbitPose pose) {
  final up = pose == RabbitPose.forward;
  final flat = [
    RabbitPose.earsFlat,
    RabbitPose.flat,
    RabbitPose.tense,
    RabbitPose.run,
    RabbitPose.twist,
  ].contains(pose);
  for (final far in [true, false]) {
    final rotation = up
        ? .54
        : flat
        ? -1.5
        : pose == RabbitPose.resting || pose == RabbitPose.loaf
        ? -1.07
        : -.64;
    s.at(far ? -4 : -11, -11, () {
      s.path('M-3 2 Q-15 -28 -4 -38 Q7 -44 7 -20 L4 1Z', far ? _shadow : _fur);
      s.path(
        'M-1 -3 Q-8 -21 -3 -32 Q3 -37 3 -21 L2 -4Z',
        Sketch.rose,
        width: 0,
      );
    }, angle: rotation + (far ? 0.22 : 0));
  }
}

void _head(Sketch s, RabbitPose pose) {
  _ears(s, pose);
  s.path(
    'M-18 -9 Q-11 -22 5 -17 Q18 -14 22 -2 L26 4 Q28 8 21 9 Q17 20 1 17 Q-13 18 -20 9',
    _fur,
  );
  s.path('M-5 15 Q8 2 23 5 L20 9 Q15 18 -5 15Z', _light, width: 0);
  if (pose == RabbitPose.flop ||
      pose == RabbitPose.relaxed ||
      pose == RabbitPose.loaf) {
    s.line('M0 0 Q4 5 10 0');
  } else {
    s.oval(5, -3, 4, 4.7, _ink);
    s.oval(6, -5, 1.3, 1.3, _light);
  }
  s.oval(24, 5, 2.5, 2, Sketch.rose, border: 1.2);
  s.line('M18 10 Q22 12 23 7 M13 7 L0 5 M13 9 L-1 11 M13 11 L5 15', width: 1.1);
}

void _sitting(Sketch s, RabbitPose pose) {
  s.shadow();
  final down =
      pose == RabbitPose.flat ||
      pose == RabbitPose.tense ||
      pose == RabbitPose.hay ||
      pose == RabbitPose.dig;
  final loaf = pose == RabbitPose.tucked || pose == RabbitPose.loaf;
  final low = down || loaf;
  s.oval(39, 77, 13, 11, _light, border: 2);
  s.path(
    low
        ? 'M39 78 Q36 45 70 46 Q85 44 106 60 L129 77 Q125 97 88 95 H58 Q37 93 39 78Z'
        : 'M39 78 Q35 50 61 41 Q79 35 97 45 L114 42 L123 61 Q123 80 110 86 L116 91 Q124 94 117 97 H59 Q38 95 39 78Z',
    _fur,
  );
  if (!loaf) {
    s.path('M97 70 Q101 91 112 89 Q129 88 129 96 H102 L92 90', _light);
    s.path(
      pose == RabbitPose.thump
          ? 'M51 78 Q53 58 75 57 Q97 58 85 77 L102 80 Q108 83 105 87 H62 Q54 86 51 78Z'
          : 'M51 84 Q50 62 70 61 Q92 61 81 86 Q98 88 94 96 H63 Q54 95 51 84Z',
      _fur,
    );
  } else {
    s.line('M56 86 Q42 59 69 59 Q91 61 79 82', color: _shadow);
  }
  s.at(
    119,
    down
        ? 74
        : loaf
        ? 61
        : 49,
    () => _head(s, pose),
    angle: down ? 0.23 : 0,
  );
  switch (pose) {
    case RabbitPose.thump:
      s.arrow('M84 94 V102 M75 93 L69 100 M94 93 L100 100');
    case RabbitPose.tense:
      s.arrow('M50 34 L56 39 M67 28 V37 M85 33 L80 39');
    case RabbitPose.freeze:
      s.arrow('M18 28 V48 M27 28 V48');
    case RabbitPose.toss:
      s.oval(157, 27, 10, 10, Sketch.rose, border: 2);
      s.arrow('M151 61 L156 44 M149 49 L156 44 160 51');
    case RabbitPose.dig:
      s.line(
        'M138 100 L156 92 M124 103 L135 95 M144 100 L151 99',
        color: _shadow,
      );
      s.arrow('M157 79 Q164 98 144 97 M152 91 L144 97 151 104');
    case RabbitPose.hay:
      s.line(
        'M123 101 L149 89 M130 90 L150 98 M147 101 L166 82 M146 94 L168 97 M156 100 L159 88',
        color: const Color(0xff758234),
        width: 3,
      );
    default:
      break;
  }
}

void _standing(Sketch s, RabbitPose pose) {
  final toes = pose == RabbitPose.tiptoe;
  final paws = pose == RabbitPose.paw;
  s.shadow(y: 100);
  if (pose == RabbitPose.watch) {
    s.path('M75 81 L93 85 Q113 84 114 94 H75Z', _shadow);
    s.at(123, 30, () => _gaze(s), scale: .88, angle: -.28);
  }
  if (pose == RabbitPose.alert) {
    s.at(121, 34, () => _gaze(s), scale: .9, angle: -.13);
  }
  s.oval(54, 79, 10, 10, _light, border: 2);
  s.path(
    toes
        ? 'M52 72 Q57 50 77 30 L107 36 Q119 59 97 72 L84 82 L93 95 L104 99 H84 L66 84 Q51 84 52 72Z'
        : 'M54 77 Q55 55 77 36 L107 43 Q111 67 91 80 L81 90 Q104 90 104 98 H67 Q50 96 54 77Z',
    _fur,
  );
  s.path(
    toes
        ? 'M81 63 Q96 54 92 38 L104 41 Q111 55 93 70Z'
        : 'M83 72 Q95 60 92 44 L107 44 Q109 69 90 77Z',
    _light,
    width: 0,
  );
  s.line('M61 74 Q66 59 78 66 Q87 72 76 82', color: _shadow);
  final head = pose == RabbitPose.alert ? RabbitPose.forward : pose;
  s.at(100, toes ? 34 : 40, () => _head(s, head), scale: .73, angle: -.33);
  s.path(
    paws
        ? 'M90 55 L128 48 Q140 50 129 56 L97 66'
        : 'M91 53 L110 61 Q116 69 107 69 L88 63',
    _fur,
  );
  if (paws) s.arrow('M133 36 L145 29 M139 48 L151 46');
  if (toes) s.arrow('M56 99 L63 88 M55 90 L63 88 65 96');
  if (pose == RabbitPose.watch || pose == RabbitPose.standing) {
    s.arrow('M65 103 H104');
  }
}

void _long(Sketch s, RabbitPose pose) {
  final flop = pose == RabbitPose.flop;
  final leap = pose == RabbitPose.run || pose == RabbitPose.twist;
  s.shadow();
  s.at(0, leap ? -27 : 0, () {
    s.oval(40, 74, 11, 10, _light, border: 2);
    s.path(
      'M41 74 Q46 53 73 61 L108 64 L123 79 L156 89 Q164 96 150 97 L99 91 Q72 99 57 89 L22 96 Q9 90 28 85Z',
      _fur,
    );
    s.path(
      'M53 85 Q76 71 112 84 L135 92 L98 89 Q76 97 53 85Z',
      _light,
      width: 0,
    );
    s.line('M50 75 Q75 63 77 78 Q78 85 58 87', color: _shadow);
    s.at(123, flop ? 79 : 70, () => _head(s, pose), angle: flop ? 0.4 : 0);
  }, angle: pose == RabbitPose.twist ? -.14 : 0);
  if (leap) {
    s.arrow(
      pose == RabbitPose.twist
          ? 'M34 23 C45 3 98 3 103 20 M94 15 L103 20 106 10'
          : 'M26 78 H59 M13 86 H37',
    );
  }
  if (flop) s.arrow('M72 45 Q46 33 45 56 M37 50 L45 56 52 49');
}
