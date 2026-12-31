import 'package:flutter/material.dart';

import 'illustration.dart';

enum DogPose {
  bow,
  relaxed,
  stiff,
  retreat,
  belly,
  bellyResting,
  sniff,
  block,
  bounce,
  wag,
  lowWag,
  neutralTail,
  tucked,
  softEyes,
  stare,
  eyesClosed,
  softFace,
  teeth,
  earsBack,
  earsForward,
  earsRest,
  lick,
  yawn,
  facing,
  chase,
  pause,
  offer,
  nudge,
  turn,
  approach,
  away,
  drool,
  howl,
}

const _coat = Color(0xffe9ad67);
const _shade = Color(0xffb96e3e);
const _dark = Color(0xff8a4c34);
const _white = Sketch.ivory;
const _ink = Sketch.outline;

void drawDog(Sketch s, DogPose pose) {
  switch (pose) {
    case DogPose.softEyes ||
        DogPose.stare ||
        DogPose.eyesClosed ||
        DogPose.softFace ||
        DogPose.teeth ||
        DogPose.earsBack ||
        DogPose.earsForward ||
        DogPose.earsRest ||
        DogPose.lick ||
        DogPose.yawn:
      s.at(88, 47, () => _head(s, pose), scale: 2.45);
    case DogPose.howl:
      s.path('M36 98 Q49 74 53 51 L91 39 Q95 70 122 98', _coat);
      s.line('M42 67 Q71 83 105 67', color: Sketch.accent, width: 7);
      s.at(74, 48, () => _head(s, pose), angle: -.73, scale: 1.65);
      s.arrow(
        'M122 22 Q130 23 132 32 M128 12 Q141 15 144 28 M135 4 Q151 8 155 23',
      );
    case DogPose.drool:
      s.at(80, 40, () => _head(s, DogPose.softEyes), scale: 2);
      s.path('M115 65 Q99 87 115 89 Q130 87 115 65Z', const Color(0xff84d7ec));
      s.oval(130, 92, 3.8, 4.7, const Color(0xff84d7ec), border: 1.6);
    case DogPose.facing || DogPose.chase || DogPose.pause:
      s.at(1, 21, () => drawDog(s, DogPose.relaxed), scale: .48);
      final chasing = pose == DogPose.chase;
      s.at(
        chasing ? 94 : 179,
        21,
        () => drawDog(
          s,
          pose == DogPose.pause ? DogPose.relaxed : DogPose.bounce,
        ),
        scale: .48,
        mirror: !chasing,
      );
      if (chasing) s.arrow('M67 20 H112 M105 13 L112 20 105 27');
      if (pose == DogPose.pause) s.arrow('M85 17 V30 M95 17 V30');
    case DogPose.turn || DogPose.nudge:
      s.at(
        69,
        51,
        () => _head(s, DogPose.earsRest),
        scale: 1.65,
        angle: pose == DogPose.turn ? -.55 : 0,
      );
      if (pose == DogPose.turn) {
        s.arrow('M121 71 Q141 49 126 21 M122 33 L126 21 138 29');
      } else {
        s.path(
          'M143 13 L140 46 Q128 61 131 69 Q135 73 141 66 L139 84 Q144 94 156 82 L161 54 160 13',
          const Color(0xffefb995),
        );
        s.arrow('M114 42 L123 38 M116 51 H125 M115 60 L124 63');
      }
    case DogPose.approach || DogPose.away:
      final away = pose == DogPose.away;
      s.at(
        away ? 173 : 7,
        18,
        () => drawDog(s, DogPose.relaxed),
        scale: .8,
        mirror: away,
      );
      s.arrow(
        away
            ? 'M114 16 H56 L64 8 M56 16 L64 24'
            : 'M62 16 H120 L112 8 M120 16 L112 24',
      );
      s.line('M163 32 V88 H149 Q145 96 153 96 H171 V32');
    default:
      s.shadow();
      if (pose == DogPose.belly || pose == DogPose.bellyResting) {
        _belly(s, eyesClosed: pose == DogPose.bellyResting);
      } else if (pose == DogPose.retreat) {
        _retreat(s);
      } else {
        _standing(s, pose);
      }
  }
}

void _head(Sketch s, DogPose pose) {
  final back = pose == DogPose.earsBack || pose == DogPose.retreat;
  final alert = pose == DogPose.earsForward || pose == DogPose.stiff;
  final open = [
    DogPose.relaxed,
    DogPose.softFace,
    DogPose.bow,
    DogPose.bounce,
  ].contains(pose);
  final yawn = pose == DogPose.yawn;
  final teeth = pose == DogPose.teeth;
  s.path(
    'M-16 -7 Q-11 -22 5 -16 Q13 -14 14 -5 L25 -3 Q30 -1 26 6 L22 11 Q14 16 6 13 Q-8 19 -17 9 Z',
    _coat,
  );
  s.path(
    'M1 -15 Q9 -10 8 -4 Q8 2 -1 7 Q2 14 12 13 L23 10 L27 4 L25 -2 L13 -4 Q12 -13 1 -15Z',
    _white,
    width: 0,
  );
  if (back) {
    s.path('M-9 -11 Q-19 -15 -33 -7 Q-37 -2 -32 2 Q-18 7 -9 -4', _dark);
    s.line('M-13 -8 L-27 -4', color: _shade);
  } else if (alert) {
    s.path('M-16 0 Q-17 -12 -7 -23 Q-3 -23 -5 -8', _dark);
    s.line('M-12 -7 L-9 -14', color: _coat);
  } else {
    s.path('M-8 -12 Q-20 -15 -22 2 L-22 8 Q-20 15 -13 13 Q-7 11 -7 -5', _dark);
    s.line('M-18 7 Q-19 -2 -14 -7', color: _shade);
  }
  if (pose == DogPose.eyesClosed || pose == DogPose.howl || yawn) {
    s.line('M-1 -2 Q3 2 7 -2');
  } else {
    final fixed = pose == DogPose.stare || pose == DogPose.stiff || teeth;
    if (fixed) {
      s.path(
        'M-2 -2 Q2 -8 8 -4 Q10 2 3 2 Q0 2 -2 -2',
        Colors.white,
        width: 1.35,
      );
      s.line('M-2 -10 L7 -7', width: 1.7);
    } else {
      s.line('M-2 -8 Q1 -10 5 -9', width: 1.3, color: _dark);
    }
    s.oval(fixed ? 5 : 3, -2, 2.65, 3, _ink);
    s.oval(fixed ? 5.8 : 3.6, -3.15, .85, .85, Colors.white);
  }
  if (pose == DogPose.howl) {
    s.path('M9 10 L24 6 Q17 17 10 15Z', _dark, width: 1.25);
  } else if (yawn) {
    s.path('M5 8 Q10 3 22 7 L16 18 Q9 24 6 13Z', _dark);
    s.path('M8 16 Q11 11 16 15 Q13 22 8 16Z', Sketch.rose, width: 0);
  } else if (teeth) {
    s.path('M5 9 Q14 2 24 5 L21 10 Q12 14 5 9Z', Colors.white, width: 1.4);
    s.line('M12 6 L14 10 16 5 M18 5 L19 8 21 5 M14 1 L17 -1', width: 1.2);
  } else if (open) {
    s.path('M4 6 Q11 10 22 7 Q14 18 7 11 Z', _ink, width: 1);
    s.path(
      'M10 10 Q17 9 18 12 Q18 18 14 18 Q10 18 10 10Z',
      Sketch.rose,
      width: 1.2,
    );
  } else {
    s.line('M8 8 Q14 10 24 7', width: 1.55);
  }
  if (pose == DogPose.lick) {
    s.path(
      'M15 8 Q25 4 22 -6 Q24 -12 27 -6 Q33 5 20 9Z',
      Sketch.rose,
      width: 1,
    );
  }
  s.path('M21 -3 Q28 -6 28 -1 Q27 3 24 3 Q21 2 21 -3Z', _ink, width: 1);
  s.oval(25, -1.8, 1, .6, Colors.white);
}

void _tail(Sketch s, DogPose pose) {
  switch (pose) {
    case DogPose.bow || DogPose.wag || DogPose.bounce:
      s.path(
        'M57 44 Q29 40 22 17 Q18 4 11 11 Q8 15 13 27 Q20 48 52 54Z',
        _coat,
      );
      s.path('M22 18 Q17 6 12 12 Q10 14 13 23Z', _white, width: 0);
      s.arrow('M8 40 Q13 54 30 59 M26 50 L30 59 20 62');
      if (pose == DogPose.wag) s.arrow('M31 30 Q37 18 32 9 M27 17 L32 9 41 13');
    case DogPose.stiff:
      s.path('M58 39 L16 30 Q5 29 10 36 L52 49Z', _coat);
      s.path('M20 32 L12 31 Q7 32 12 36 L19 38Z', _white, width: 0);
    case DogPose.tucked:
      s.path('M49 49 C16 88 47 100 85 86 Q94 79 83 76 Q37 89 56 50Z', _shade);
    default:
      s.path(
        'M57 46 Q35 43 23 62 Q14 76 9 73 Q4 83 17 81 Q27 82 35 65 Q43 54 55 56Z',
        _coat,
      );
      s.path('M22 66 Q14 77 10 75 Q6 81 17 80 Q22 80 26 75Z', _white, width: 0);
      if (pose == DogPose.lowWag) {
        s.arrow('M9 89 Q22 97 30 88 M24 86 L30 88 30 95');
      }
  }
}

void _standing(Sketch s, DogPose pose) {
  final bow = pose == DogPose.bow;
  final still = pose == DogPose.stiff;
  final sniff = pose == DogPose.sniff || pose == DogPose.block;
  final bounce = pose == DogPose.bounce;
  _tail(s, pose);
  s.path('M55 56 L75 62 L67 78 L69 88 Q80 91 76 96 H60 L56 80Z', _shade);
  if (bow) {
    s.path('M94 69 Q116 75 131 86 Q145 83 146 92 H120 L97 85Z', _shade);
    s.path(
      'M42 54 Q38 30 63 34 Q75 35 88 51 L110 66 Q123 63 132 58 L137 74 Q123 88 115 89 L132 91 Q140 91 139 98 H109 Q101 98 92 80 L61 58 L52 75 L48 90 Q58 90 55 97 H37 L40 77 Q33 63 42 54Z',
      _coat,
    );
    s.path('M111 67 Q118 75 115 84 L133 74 L129 64Z', _white, width: 0);
    s.line('M64 43 Q74 55 55 68 M90 64 Q92 75 99 83', color: _shade);
    s.line('M119 65 L127 79', width: 5, color: Sketch.accent);
    s.at(141, 65, () => _head(s, pose), angle: .15);
    return;
  }
  if (!bounce) {
    s.path('M107 53 H118 L121 87 Q132 89 128 95 H113 L106 75Z', _shade);
  }
  final front = still
      ? 'M44 50 Q44 34 61 35 L100 35 Q110 35 117 20 L132 36 L119 65 L111 71 L109 90 Q121 91 117 97 H100 L99 69'
      : bounce
      ? 'M44 50 Q42 33 60 35 Q87 41 111 19 L131 35 Q120 55 103 55 L130 58 Q142 58 137 65 L123 68 L100 65'
      : sniff
      ? 'M44 50 Q41 36 61 40 Q80 47 105 43 Q119 43 131 62 L135 78 L114 65 Q115 75 107 77 L104 89 Q116 91 111 97 H94 L95 73'
      : 'M44 50 Q43 37 62 40 Q93 47 110 33 L119 21 L134 39 Q126 59 114 66 L107 69 L102 89 Q114 91 109 97 H92 L96 70';
  final rear = still
      ? ' Q77 63 61 61 L50 81 V90 Q61 92 57 97 H41 L40 78 Q36 67 44 50Z'
      : ' Q81 70 60 59 Q58 71 46 79 L40 90 Q51 91 48 97 H30 L36 77 Q32 67 44 50Z';
  s.path(front + rear, _coat);
  s.line('M65 47 Q71 58 59 66', color: _shade, width: 1.65);
  if (sniff) {
    s.line('M117 66 L128 58', color: Sketch.accent, width: 5);
    s.at(134, 68, () => _head(s, pose), angle: 1.05);
    if (pose == DogPose.sniff) {
      s.line(
        'M148 100 L144 91 M151 100 L155 96 M161 100 Q160 92 166 89 M159 100 L156 91',
        color: Sketch.accent,
      );
    } else {
      s.path('M121 86 H157 L151 99 H125Z', Sketch.accent);
      s.line('M124 90 H154', color: _white);
    }
  } else {
    if (bounce) {
      s.path('M99 62 L111 66 121 77 Q129 85 120 86 L108 78 L95 72', _coat);
      s.arrow('M151 89 V62 M144 69 L151 62 158 69');
    } else {
      s.path(
        'M109 37 Q113 48 102 66 Q121 63 129 40 L118 29Z',
        _white,
        width: 0,
      );
    }
    s.line(
      bounce ? 'M108 23 L126 40' : 'M113 28 L130 41',
      color: Sketch.accent,
      width: 5,
    );
    s.at(133, 27, () => _head(s, pose), angle: still ? 0 : .1);
    if (pose == DogPose.offer) {
      s.oval(149, 48, 10, 10, const Color(0xffdd7658), border: 2);
      s.line('M142 42 Q151 45 150 56', color: _white);
    }
  }
  if (still) {
    s.line(
      'M58 24 H98 M107 14 L103 21 M51 23 L44 17',
      color: Sketch.accent,
      width: 2.7,
    );
  }
}

void _retreat(Sketch s) {
  s.path('M45 47 C7 82 47 103 87 84 Q96 73 79 77 Q25 91 53 53Z', _shade);
  s.path('M58 58 L76 74 L67 86 Q79 90 73 95 H54 L57 78Z', _shade);
  s.path('M97 66 L117 70 L137 89 Q147 89 146 96 H130Z', _shade);
  s.path(
    'M37 68 Q29 51 51 46 Q84 48 103 38 L124 53 L112 67 L122 90 Q134 90 132 97 H115 L96 73 L68 69 Q60 72 52 76 L44 89 Q55 91 51 97 H32 L39 75Z',
    _coat,
  );
  s.line('M59 56 Q68 67 54 76 M96 73 L89 62', color: _shade);
  s.line('M102 39 L118 56', color: Sketch.accent, width: 5);
  s.at(124, 42, () => _head(s, DogPose.retreat), angle: .2);
  s.arrow('M82 28 H42 M50 20 L42 28 50 36');
}

void _belly(Sketch s, {required bool eyesClosed}) {
  s.path('M56 77 Q34 75 9 89 Q5 96 15 94 L60 88Z', _coat);
  s.path('M59 70 L39 50 L49 35 Q44 25 36 32 L23 54 L48 81Z', _shade);
  s.path('M99 66 L92 43 Q101 29 107 41 L116 71Z', _shade);
  // The neck and crown rest on the same baseline as the back.
  s.path(
    'M39 79 Q36 63 53 53 L46 38 Q45 28 55 32 L70 54 Q82 63 98 58 '
    'L107 39 Q116 34 119 42 L113 65 Q120 70 130 69 Q135 67 141 66 '
    'Q148 56 160 60 Q168 63 166 70 L158 77 Q158 93 144 96 '
    'Q136 97 126 94 Q116 96 85 95 Q41 98 39 79Z',
    _coat,
  );
  s.path('M59 56 Q80 67 98 60 L118 71 Q89 84 60 68Z', _white, width: 0);
  s.line('M64 72 L53 55 M108 73 L113 63', color: _shade);
  s.line('M122 70 Q118 82 122 93', width: 5, color: Sketch.accent);

  // The chin faces the paws, while the near ear spreads along the floor.
  s.path(
    'M133 69 Q139 68 142 67 Q149 57 160 61 L165 69 L157 77 Q157 87 150 91 '
    'Q154 83 150 77 Q146 72 133 69Z',
    _white,
    width: 0,
  );
  s.line('M143 70 Q149 65 159 64', width: 1.65);
  s.path(
    'M159 68 Q162 62 166 65 Q170 69 164 72 Q161 73 159 68Z',
    _ink,
    width: 1,
  );
  s.oval(164.8, 67, 1, .6, Colors.white);
  if (eyesClosed) {
    s.line('M141 81 Q144 76 149 78');
  } else {
    s.oval(145, 80, 2.65, 3, _ink);
    s.oval(145.8, 78.9, .85, .85, Colors.white);
  }
  s.path(
    'M137 83 Q132 80 125 86 Q117 90 114 92 Q111 97 119 97 '
    'L133 97 Q142 97 141 90 Q141 86 137 83Z',
    _dark,
  );
  s.line('M122 93 Q129 89 135 89', color: _shade);
}
