import 'package:flutter/material.dart';

import 'illustration.dart';

enum CatPose {
  normal,
  crouch,
  highTail,
  tucked,
  puffed,
  flick,
  sweep,
  wiggle,
  pounce,
  earsUp,
  earsFlat,
  sleepy,
  wide,
  blink,
  whiskers,
  forward,
  watch,
  knead,
  nudge,
  rub,
  chatter,
  chase,
  reverse,
  pause,
  swat,
  approach,
  retreat,
  follows,
  hides,
  bowl,
  greeting,
  lounging,
  stalking,
  arch,
  behindChair,
}

const _coat = Color(0xff9caabf);
const _shade = Color(0xff697e9d);
const _stripe = Color(0xff53657d);
const _white = Sketch.ivory;
const _ink = Sketch.outline;

void drawCat(Sketch s, CatPose pose) {
  switch (pose) {
    case CatPose.behindChair:
      s.shadow();
      s.path(
        'M105 69 Q137 62 136 29 Q132 7 151 7 Q158 12 150 19 Q143 20 146 32 Q151 72 112 80Z',
        _coat,
      );
      s.line(
        'M138 28 L144 26 M138 37 L145 36 M136 46 L144 46',
        color: _stripe,
        width: 3,
      );
      s.path('M42 80 H56 L51 98 H43Z M104 80 H118 L116 98 H108Z', _ink);
      s.path('M40 77 L35 35 Q33 20 51 18 H109 Q127 20 125 35 L120 77Z', _shade);
      s.path(
        'M31 49 Q25 35 38 36 Q53 35 53 57 H108 Q108 35 122 36 Q136 36 130 49 L124 78 Q123 87 111 87 H50 Q38 87 36 78Z',
        const Color(0xff79bbc0),
      );
      s.line(
        'M54 57 L51 70 H110 L108 57 M65 33 L70 38 M70 33 L65 38 M90 33 L95 38 M95 33 L90 38',
        width: 1.55,
      );
    case CatPose.greeting:
      s.at(-6, 9, () => _body(s, CatPose.highTail), scale: .9);
      s.arrow('M48 27 H86 M78 20 L86 27 78 34');
      s.path('M143 12 H168 L165 82 H146Z', _shade);
      s.path('M146 82 H165 L167 96 H132 Q126 89 146 82Z', _white);
      s.line('M146 74 H165', color: _stripe);
    case CatPose.lounging:
      _lounge(s);
    case CatPose.stalking:
      s.at(1, 7, () => _body(s, pose), scale: .9);
      s.arrow('M8 26 Q27 13 46 26 M9 17 L8 26 17 27 M37 27 L46 26 45 17');
      s.line('M145 70 L148 72 M153 75 L156 77', color: Sketch.accent);
      s.oval(166, 84, 7, 7, Sketch.rose, border: 1.8);
    case CatPose.arch:
      _arch(s);
    case CatPose.earsFlat ||
        CatPose.earsUp ||
        CatPose.sleepy ||
        CatPose.wide ||
        CatPose.blink ||
        CatPose.watch:
      s.at(90, 60, () => _face(s, pose), scale: 1.75);
    case CatPose.whiskers ||
        CatPose.forward ||
        CatPose.chatter ||
        CatPose.nudge ||
        CatPose.rub:
      s.at(
        70,
        62,
        () => _profile(s, pose),
        scale: 1.65,
        angle: pose == CatPose.nudge ? -.4 : 0,
      );
      if (pose == CatPose.nudge) {
        s.path(
          'M115 18 L137 12 L172 8 V33 L135 31 L104 38 Q95 39 96 34 L107 22Z',
          const Color(0xfff0b89b),
        );
        s.arrow('M133 81 V48 M125 56 L133 48 141 56');
      }
      if (pose == CatPose.rub) {
        s.path(
          'M122 9 H152 L142 86 L147 98 H118 Q102 97 113 88 L123 83Z',
          _shade,
        );
        s.arrow('M105 34 Q122 46 112 74 M109 64 L112 74 123 67');
      }
    case CatPose.follows || CatPose.bowl:
      s.at(0, 20, () => _body(s, CatPose.approach), scale: .79);
      if (pose == CatPose.bowl) {
        s.path('M132 78 H171 L165 95 H139Z', Sketch.accent);
        s.line('M135 83 H168', color: _white);
      } else {
        s.path('M149 27 L153 88 Q166 86 170 96 H143 L136 27', _shade);
        s.arrow('M134 16 H168 M159 9 L168 16 159 23');
      }
    case CatPose.hides:
      s.path('M24 96 V38 L79 10 L146 38 V96Z', _coat);
      s.path('M62 96 V67 Q81 29 107 64 V96Z', _shade);
      s.at(91, 78, () => _face(s, CatPose.earsFlat), scale: .65);
    case CatPose.knead:
      s.path(
        'M16 79 Q71 64 153 77 Q171 86 158 97 H20 Q8 94 16 79Z',
        const Color(0xffdfad89),
      );
      s.path('M43 13 L45 69 Q30 74 35 85 Q46 90 66 85 L72 13', _coat);
      s.path('M108 12 L103 53 Q92 56 94 65 Q102 71 123 66 L132 12', _coat);
      s.line(
        'M42 86 L43 79 M51 87 L52 80 M103 67 L104 61 M111 68 L112 62',
        width: 1.7,
      );
      s.arrow(
        'M22 30 V64 M15 55 L22 64 29 55 M151 59 V23 M144 32 L151 23 158 32',
      );
    case CatPose.reverse || CatPose.pause || CatPose.swat:
      final upright = pose == CatPose.swat;
      s.at(
        2,
        15,
        () => _body(s, upright ? CatPose.swat : CatPose.normal),
        scale: .5,
      );
      s.at(
        upright ? 179 : 92,
        15,
        () => _body(s, upright ? CatPose.swat : CatPose.normal),
        scale: .5,
        mirror: upright,
      );
      if (pose == CatPose.reverse) {
        s.arrow(
          'M56 19 H116 L108 12 M116 19 L108 26 M118 81 H56 L65 73 M56 81 L65 89',
        );
      }
      if (pose == CatPose.pause) s.arrow('M85 11 V27 M95 11 V27');
      if (upright) s.arrow('M82 34 L97 27 M96 64 L84 72');
    default:
      s.at(
        pose == CatPose.retreat ? 180 : 0,
        0,
        () => _body(s, pose),
        mirror: pose == CatPose.retreat,
      );
  }
}

void _lounge(Sketch s) {
  s.shadow(y: 94);
  s.path(
    'M26 75 Q25 44 61 39 Q80 36 109 43 L135 56 Q149 82 128 91 '
    'Q101 96 53 92 Q30 92 26 75Z',
    _coat,
  );
  s.path('M99 77 Q115 82 130 78 Q123 93 107 92Z', _white, width: 0);
  s.line('M51 44 L56 53 M63 41 L66 49 M78 41 L79 48', color: _stripe, width: 4);
  s.line('M43 69 Q49 53 65 61 Q75 65 73 78', color: _stripe);
  s.path(
    'M32 64 Q13 86 43 94 Q61 99 97 94 Q105 92 101 86 '
    'Q99 82 85 85 Q28 90 38 70',
    _coat,
  );
  s.line('M49 85 L47 93 M61 87 L60 94 M73 88 L73 94', color: _stripe, width: 3);
  s.at(116, 54, () => _face(s, CatPose.lounging), scale: 1.16);
}

void _arch(Sketch s) {
  s.shadow();
  s.path(_bushyTail, _coat);
  s.path(
    'M58 48 L80 47 L68 88 Q80 89 79 96 H59Z '
    'M91 46 L103 53 L116 88 Q127 90 125 96 H108Z',
    _shade,
  );
  s.path(
    'M39 54 Q41 21 79 17 Q109 13 125 41 L136 56 L147 88 '
    'Q158 90 156 97 H139 L120 73 Q110 57 93 54 Q71 48 59 65 '
    'L42 89 Q54 91 52 97 H31 L39 75Z',
    _coat,
  );
  s.line('M61 39 Q68 48 57 63 M114 55 L120 73', color: _stripe);
  s.line(
    'M53 30 L60 36 M70 21 L73 31 M81 19 V30 M95 19 L92 28',
    color: _stripe,
    width: 4,
  );
  s.at(132, 49, () => _face(s, CatPose.earsFlat), scale: .94);
}

void _face(Sketch s, CatPose pose) {
  final flat = pose == CatPose.earsFlat;
  for (final m in [true, false]) {
    s.at(0, 0, () {
      s.path(
        flat
            ? 'M10 -15 Q19 -19 33 -13 Q36 -8 19 -3Z'
            : 'M6 -11 Q15 -27 22 -28 Q25 -24 21 -3Z',
        _coat,
      );
      s.path(
        flat ? 'M14 -14 Q26 -14 30 -11 L19 -7Z' : 'M10 -12 L20 -23 L18 -6Z',
        Sketch.rose,
        width: 0,
      );
    }, mirror: m);
  }
  s.path(
    'M-20 -9 Q-15 -19 0 -18 Q16 -19 21 -7 L26 5 L23 6 Q17 19 0 22 Q-17 19 -23 6 L-26 5Z',
    _coat,
  );
  s.path(
    'M-17 9 Q-10 5 0 7 Q10 5 17 9 Q13 18 0 21 Q-13 18 -17 9Z',
    _white,
    width: 0,
  );
  s.line(
    'M0 -16 V-9 M-7 -16 L-5 -11 M7 -16 L5 -11',
    color: _stripe,
    width: 2.6,
  );
  for (final m in [true, false]) {
    s.at(0, 0, () {
      if (pose == CatPose.blink) {
        s.line('M5 0 Q11 5 17 -1');
      } else {
        final half = pose == CatPose.sleepy || pose == CatPose.lounging;
        s.path(
          half ? 'M5 1 Q11 2 17 0 Q12 6 5 1Z' : 'M5 1 Q7 -7 17 -3 Q15 6 5 1Z',
          const Color(0xffc7d994),
          width: 1.25,
        );
        s.oval(
          11,
          half ? 2 : -.5,
          pose == CatPose.wide ? 4.4 : 1.4,
          half ? 1.3 : 3.5,
          _ink,
        );
        if (!half) s.oval(12, -2, .85, .85, _white);
      }
      s.line(
        pose == CatPose.lounging
            ? 'M6 9 Q22 9 28 14 M7 11 Q20 13 25 19 M7 13 L19 20 M0 10 Q2 14 5 12'
            : 'M6 9 L29 6 M7 11 L30 13 M7 13 L24 18 M0 10 Q2 14 5 12',
        width: 1.1,
      );
    }, mirror: m);
  }
  s.path('M-3 7 Q0 5 3 7 L0 10Z', Sketch.rose, width: 1);
  if (pose == CatPose.watch) s.arrow('M26 -2 H41 M36 -7 L41 -2 36 3');
}

void _profile(Sketch s, CatPose pose) {
  s.path(
    'M-19 -3 L-21 -31 Q-18 -34 -8 -21 Q1 -24 9 -20 L14 -30 Q18 -30 16 -14 Q23 -9 24 -4 L31 1 L28 5 Q29 13 18 17 Q0 26 -18 13 Q-24 7 -19 -3Z',
    _coat,
  );
  s.path('M-16 -23 L-5 -16 L-15 -10Z', Sketch.rose, width: 0);
  s.line('M-14 -1 L-6 2 M-16 5 L-7 7 M3 -19 L8 -14', color: _stripe, width: 3);
  s.path('M5 11 Q9 2 28 3 L26 10 Q20 16 11 17Z', _white, width: 0);
  s.oval(15, -5, 3.8, 4.6, _ink);
  s.oval(16, -7, 1.3, 1.3, _white);
  s.oval(29, 2, 2.4, 2, Sketch.rose, border: 1.2);
  if (pose == CatPose.chatter) {
    s.path('M17 11 L28 8 L25 15Z', _darkMouth);
    s.arrow('M34 10 L42 7 M34 14 L42 17');
  } else {
    s.line('M21 9 Q25 11 27 7', width: 1.3);
  }
  if (pose == CatPose.forward) {
    s.line(
      'M15 5 L50 -5 M16 7 L54 6 M15 9 L49 17',
      width: 1.85,
      color: Sketch.accent,
    );
  } else {
    s.line(
      'M14 6 Q-5 5 -19 12 M15 8 Q-1 10 -14 19 M15 10 L-3 20',
      width: 1.55,
      color: pose == CatPose.whiskers ? Sketch.accent : _ink,
    );
  }
}

const _darkMouth = Color(0xff9b5051);
const _bushyTail =
    'M46 66 L31 61 L33 58 L14 53 L19 50 L6 44 L10 41 L5 32 L10 32 '
    'L9 17 L15 21 L19 8 L21 14 L29 8 L26 19 L31 16 L28 27 L33 24 '
    'L32 34 L43 34 L39 39 L52 41Z';

void _body(Sketch s, CatPose pose) {
  s.shadow();
  final crouch =
      pose == CatPose.crouch ||
      pose == CatPose.wiggle ||
      pose == CatPose.stalking;
  final leap = pose == CatPose.pounce || pose == CatPose.swat;
  s.path(switch (pose) {
    CatPose.tucked => 'M44 55 Q12 98 88 85 Q94 78 85 77 Q42 83 53 60Z',
    CatPose.highTail =>
      'M47 61 Q20 45 26 15 Q28 5 34 10 Q36 13 35 20 Q34 43 51 49Z',
    CatPose.puffed => _bushyTail,
    CatPose.stalking => 'M47 61 Q17 82 21 36 Q26 28 31 35 Q27 60 48 49Z',
    _ => 'M48 51 Q23 48 19 27 Q14 18 10 25 Q10 60 49 61Z',
  }, _coat);
  if (pose == CatPose.flick) s.arrow('M9 10 H31 M24 5 L31 10 24 16');
  if (pose == CatPose.sweep) {
    s.arrow('M7 72 Q24 95 39 76 M6 82 L7 72 16 73 M31 75 L39 76 41 85');
  }
  if (pose == CatPose.approach ||
      pose == CatPose.retreat ||
      pose == CatPose.chase) {
    s.arrow('M56 23 H106 L98 15 M106 23 L98 31');
  }
  if (crouch) {
    s.path(
      'M42 50 Q55 37 78 51 L121 63 L130 80 L124 87 Q148 87 147 96 L88 96 L68 87 L44 96 Q28 89 42 50Z',
      _coat,
    );
    s.line(
      'M60 59 Q84 69 60 86 L72 89 Q80 91 78 96 H49 M111 80 L105 91 H130',
      color: _stripe,
    );
    if (pose == CatPose.wiggle) {
      s.arrow('M33 31 H72 M64 24 L72 31 64 38 M41 24 L33 31 41 38');
    }
  } else if (leap) {
    s.path(
      'M40 55 Q48 44 66 45 Q84 45 111 33 L131 48 L157 55 Q166 56 160 62 L126 61 L148 69 Q158 74 150 77 L104 65 Q91 69 63 68 L38 94 L23 95 Q21 89 30 88 L40 70Z',
      _coat,
    );
  } else {
    s.path(
      'M53 62 L68 67 L64 88 Q75 89 73 96 H57Z M111 65 L123 54 L126 88 Q137 91 134 96 H119Z',
      _shade,
    );
    s.path(
      'M42 54 Q51 39 76 47 Q105 52 117 35 L137 50 L119 70 L111 89 Q121 91 118 97 H101 L103 71 Q86 76 66 67 L50 88 Q61 90 58 97 H37 L43 80 Q35 65 42 54Z',
      _coat,
    );
    s.line('M66 56 Q70 65 56 75 M106 60 L103 71', color: _stripe);
  }
  s.line(
    crouch
        ? 'M56 49 V55 M80 54 L77 63 M90 57 L88 66'
        : leap
        ? 'M58 48 L57 56 M78 46 L79 55 M87 44 L89 53'
        : 'M56 47 L57 54 M78 49 L75 58 M87 50 L85 59',
    color: _stripe,
    width: 4,
  );
  s.at(
    132,
    crouch
        ? 66
        : leap
        ? 36
        : 39,
    () => _profile(s, pose),
    scale: .76,
    angle: crouch ? 0.17 : 0,
  );
  if (pose == CatPose.pounce || pose == CatPose.chase) {
    s.oval(160, 93, 9, 9, Sketch.rose, border: 1.8);
    s.line('M154 88 Q161 90 161 100', color: _white);
  }
}
