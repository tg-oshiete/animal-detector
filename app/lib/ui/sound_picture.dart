import 'illustration.dart';

/// Schematic marks for duration and rhythm, never recorded audio.
enum SoundCue {
  bark,
  high,
  low,
  long,
  silence,
  click,
  grind,
  hum,
  hiss,
  trill,
  meow,
  stopped,
  continues,
}

void drawSound(Sketch s, SoundCue sound) {
  s.path('M9 49 H19 L33 36 V74 L19 61 H9Z', Sketch.outline);
  if (sound == SoundCue.silence) {
    s.line('M44 48 L58 62 M44 62 L58 48', width: 4);
    s.line('M79 55 H159', color: Sketch.accent, width: 4);
    return;
  }
  s.line('M41 47 Q49 55 41 63', width: 3);
  if (sound == SoundCue.stopped || sound == SoundCue.continues) {
    s.line('M59 37 H112 L117 41 H166', width: 3);
    s.arrow(
      sound == SoundCue.stopped ? 'M59 74 H111 M116 63 V84' : 'M59 74 H166',
    );
    return;
  }
  final bars = switch (sound) {
    SoundCue.bark => [12, 47, 18, 6, 0, 0, 17, 50, 12, 4, 0, 0, 12, 42, 12],
    SoundCue.click => [0, 20, 0, 0, 20, 0, 0, 20, 0, 0, 20, 0, 0, 20, 0],
    SoundCue.grind => [
      27,
      18,
      43,
      23,
      56,
      36,
      23,
      45,
      38,
      53,
      24,
      46,
      16,
      23,
      29,
    ],
    SoundCue.hum => [5, 13, 16, 16, 12, 4, 0, 0, 0, 5, 14, 16, 16, 13, 4],
    SoundCue.hiss => [9, 20, 47, 40, 44, 32, 28, 30, 21, 24, 16, 11, 8, 7, 5],
    _ => null,
  };
  if (bars != null) {
    for (final (i, h) in bars.indexed) {
      if (h > 0) {
        s.line(
          'M${60 + i * 7} ${55 - h / 2} v$h',
          color: Sketch.accent,
          width: 4.7,
        );
      }
    }
    return;
  }
  final line = switch (sound) {
    SoundCue.trill => 'M60 68 Q66 39 74 59 T89 52 T104 46 T119 41 L125 33',
    SoundCue.high => 'M60 58 Q74 22 92 38 T129 31 T164 44',
    SoundCue.low => 'M60 74 Q65 64 70 74 T80 74 T90 74 T100 74 T110 74 T120 74 T130 74 T140 74 T150 74 T160 74',
    SoundCue.meow => 'M60 71 Q86 18 105 50 T152 63',
    _ => 'M60 66 Q69 41 91 45 T135 45 T165 52',
  };
  s.line(line, color: Sketch.accent, width: 5);
}
