import 'package:flutter/material.dart';

import '../ui/cat_picture.dart';
import '../ui/dog_picture.dart';
import '../ui/illustration.dart';
import '../ui/paper.dart';
import '../ui/rabbit_picture.dart';
import '../ui/sound_picture.dart';
import 'guide_examples.dart';

/// Small inline comparisons stay visible while the user chooses the answer.
/// Enlarge the drawings without recording or changing an observation.
class SignalGuide extends StatelessWidget {
  const SignalGuide({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    if (dogGuides[id] case final pair?) return _Comparison(id, pair, drawDog);
    if (catGuides[id] case final pair?) return _Comparison(id, pair, drawCat);
    if (rabbitGuides[id] case final pair?) {
      return _Comparison(id, pair, drawRabbit);
    }
    if (soundGuides[id] case final pair?) {
      return _Comparison(id, pair, drawSound);
    }
    return const SizedBox.shrink();
  }
}

class _Comparison<T extends Enum> extends StatelessWidget {
  const _Comparison(this.id, this.pair, this.draw);
  final String id;
  final Comparison<T> pair;
  final void Function(Sketch, T) draw;

  Widget _side(
    BuildContext context,
    T picture,
    String caption,
    bool seen,
    bool large,
  ) {
    final color = seen ? context.accent : muted;
    final sound = picture is SoundCue;
    return Container(
      padding: EdgeInsets.fromLTRB(8, large ? 12 : 6, 8, large ? 14 : 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: seen
            ? Color.lerp(Colors.white, context.tint, .65)
            : const Color(0xfff3f5f7),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                seen
                    ? Icons.check_circle_outline_rounded
                    : Icons.remove_circle_outline_rounded,
                color: color,
                size: 16,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  seen ? 'Да, если' : 'Нет, если',
                  style: detail.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (!large && !seen)
                const Icon(Icons.zoom_in_rounded, color: muted, size: 17),
            ],
          ),
          SizedBox(
            height: large
                ? 145
                : sound
                ? 48
                : 76,
            child: Illustration(picture, draw),
          ),
          Text(
            caption,
            textAlign: TextAlign.center,
            style: large
                ? body
                : detail.copyWith(color: ink, fontSize: 13, height: 1.28),
          ),
        ],
      ),
    );
  }

  Widget _pair(BuildContext context, {required bool large}) {
    final (yes, seen, no, absent) = pair;
    final left = _side(context, yes, seen, true, large);
    final right = _side(context, no, absent, false, large);
    return LayoutBuilder(
      builder: (context, constraints) {
        final units =
            constraints.maxWidth / MediaQuery.textScalerOf(context).scale(1);
        if (units < (large ? 410 : 237)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [left, const SizedBox(height: 8), right],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: left),
              const SizedBox(width: 8),
              Expanded(child: right),
            ],
          ),
        );
      },
    );
  }

  String get _hint {
    final note = switch (id) {
      'dog.stiff' || 'dog.loose' => 'Понаблюдайте за собакой в движении. По прямой спине на одном снимке трудно отличить напряжение от обычной стойки.',
      'rabbit.tense' || 'rabbit.loose' => 'Сравните с привычной позой кролика в покое. Одной неподвижности недостаточно для оценки мышечного напряжения.',
      'rabbit.ears_flat' || 'rabbit.ears_rest' || 'rabbit.ears_forward' => 'У вислоухого кролика положение ушей может быть трудно различить. Сравнивайте с его обычным положением в покое.',
      'dog.neutral_tail' ||
      'dog.neutral_ears' ||
      'dog.ears_forward' ||
      'dog.ears_back' => 'Уши и хвост у разных собак выглядят по-разному. Сравнивайте с тем, как именно эта собака держит их в покое.',
      _ when pair.$1 is SoundCue => 'Схемы условно показывают характер звука.',
      _ => 'На рисунках показаны два примера для сравнения. Отметьте только то, что наблюдали.',
    };
    return '$note Если сомневаетесь, оставьте «Не видно».';
  }

  Future<void> _enlarge(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(14),
      constraints: const BoxConstraints(maxWidth: 620),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    pair.$1 is SoundCue ? 'Как звучит' : 'Как отличить',
                    style: section,
                  ),
                ),
                const CloseButton(),
              ],
            ),
            const SizedBox(height: 6),
            _pair(context, large: true),
            const SizedBox(height: 14),
            Text(_hint, style: detail),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Semantics(
      button: true,
      label: 'Увеличить сравнение. Да — ${pair.$2}. Нет — ${pair.$4}.',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('guide.$id'),
          onTap: () => _enlarge(context),
          borderRadius: BorderRadius.circular(14),
          child: _pair(context, large: false),
        ),
      ),
    ),
  );
}
