import 'package:flutter/material.dart';

import '../domain/observation.dart';
import 'paper.dart';

class Animal extends StatelessWidget {
  const Animal(this.species, {super.key, required this.height, this.highlight});
  final Species species;
  final double height;
  final String? highlight;

  // Points on the printed illustrations, measured as fractions of the canvas.
  static const _locations = {
    Species.dog: [
      Offset(.80, .17),
      Offset(.92, .17),
      Offset(.14, .46),
      Offset(.53, .47),
      Offset(.72, .90),
    ],
    Species.cat: [
      Offset(.77, .20),
      Offset(.82, .31),
      Offset(.20, .23),
      Offset(.50, .53),
      Offset(.65, .91),
    ],
    Species.rabbit: [
      Offset(.51, .16),
      Offset(.71, .37),
      Offset(.22, .87),
      Offset(.46, .64),
      Offset(.62, .91),
    ],
  };
  @override
  Widget build(BuildContext context) {
    final index = switch (highlight) {
      'Уши' => 0,
      'Морда' || 'Мордочка' => 1,
      'Звуки' when species != Species.rabbit => 1,
      'Хвост' => 2,
      'Поза' => 3,
      'Движение' || 'Действия' => 4,
      _ => null,
    };
    final point = index == null ? null : _locations[species]![index];
    return ExcludeSemantics(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: height),
          child: AspectRatio(
            aspectRatio: 1.5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/art/${species.name}.webp',
                  fit: BoxFit.contain,
                ),
                if (point != null)
                  FractionalTranslation(
                    translation: point,
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: FractionalTranslation(
                        translation: const Offset(-.5, -.5),
                        child: Container(
                          width: height > 210 ? 48 : 30,
                          height: height > 210 ? 48 : 30,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: context.accent.withValues(alpha: .16),
                            border: Border.all(
                              color: context.accent,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small line drawings use the same stroke as the Material outline controls.
class GroupIcon extends StatelessWidget {
  const GroupIcon(this.group, {super.key});
  final String group;

  @override
  Widget build(BuildContext context) => switch (group) {
    'Движение' ||
    'Действия' => Icon(Icons.pets_outlined, color: context.accent, size: 21),
    'Звуки' => Icon(Icons.graphic_eq_rounded, color: context.accent, size: 22),
    _ => CustomPaint(
      size: const Size.square(24),
      painter: _LineIcon(group, context.accent),
    ),
  };
}

class _LineIcon extends CustomPainter {
  const _LineIcon(this.group, this.color);
  final Color color;
  final String group;
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    final p = Path();
    switch (group) {
      case 'Уши':
        p
          ..moveTo(3, 19)
          ..quadraticBezierTo(3, 8, 7, 3)
          ..quadraticBezierTo(11, 5, 13, 9)
          ..quadraticBezierTo(17, 8, 21, 5)
          ..quadraticBezierTo(22, 16, 18, 20)
          ..moveTo(6.6, 14)
          ..lineTo(8, 8.5)
          ..lineTo(10, 11)
          ..moveTo(15, 13)
          ..lineTo(18, 10.5)
          ..lineTo(17.5, 15);
      case 'Хвост':
        p
          ..moveTo(3, 16)
          ..cubicTo(16, 19, 14, 4, 21, 3)
          ..cubicTo(21, 8, 22, 18, 13, 20)
          ..quadraticBezierTo(7, 22, 3, 19)
          ..moveTo(12, 12)
          ..quadraticBezierTo(14, 14, 17, 13);
      case 'Поза':
        p
          ..moveTo(2, 8)
          ..quadraticBezierTo(4, 8, 5, 12)
          ..lineTo(8, 12)
          ..quadraticBezierTo(13, 10, 16, 6)
          ..quadraticBezierTo(20, 4, 20, 7)
          ..lineTo(21, 18)
          ..lineTo(18, 18)
          ..lineTo(16, 12)
          ..quadraticBezierTo(13, 16, 9, 16)
          ..lineTo(4, 19)
          ..lineTo(2, 18)
          ..lineTo(5, 15)
          ..moveTo(19, 5)
          ..quadraticBezierTo(21, 5, 22, 2);
      default:
        p
          ..moveTo(2, 12)
          ..quadraticBezierTo(12, -1, 22, 12)
          ..quadraticBezierTo(12, 25, 2, 12)
          ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 3.3));
    }
    canvas.drawPath(p, pen);
  }

  @override
  bool shouldRepaint(_LineIcon oldDelegate) =>
      group != oldDelegate.group || color != oldDelegate.color;
}
