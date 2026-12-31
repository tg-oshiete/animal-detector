import 'package:flutter/material.dart';

import '../domain/observation.dart';
import 'animal.dart';
import 'paper.dart';

/// The illustration is always drawn at its original aspect ratio. Only the
/// background extends to fill the available space.
class Landscape extends StatelessWidget {
  const Landscape(
    this.species, {
    super.key,
    required this.height,
    this.highlight,
  });

  final Species species;
  final double height;
  final String? highlight;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height > 200 ? 28 : 20),
      child: CustomPaint(
        painter: const _Backdrop(),
        child: SizedBox(
          width: double.infinity,
          height: height,
          child: Align(
            alignment: const Alignment(0, .28),
            child: SizedBox(
              height: height * .74,
              child: Animal(
                species,
                height: height * .74,
                highlight: highlight,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Backdrop extends CustomPainter {
  const _Backdrop();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final r = size.shortestSide;
    final paint = Paint();
    final sky = Rect.fromLTWH(0, 0, w, h);
    canvas.drawRect(
      sky,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [coastTint, Color(0xfffff9e9)],
        ).createShader(sky),
    );
    canvas.drawCircle(
      Offset(.20 * w, .25 * h),
      .135 * r,
      paint..color = const Color(0xffefad62),
    );
    void hill(double y, double bend, Color color) {
      final path = Path()
        ..moveTo(0, y * h)
        ..cubicTo(w * .4, (y + bend) * h, w * .6, (y - bend) * h, w, y * h)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(path, paint..color = color);
    }

    final pen = Paint()
      ..color = coastAccent.withValues(alpha: .6)
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final (x, y, d) in [
      (.72, .12, .035),
      (.84, .075, .022),
      (.90, .15, .028),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(w * x - r * d, h * y)
          ..relativeQuadraticBezierTo(r * d * .7, 0, r * d, r * d * .55)
          ..relativeQuadraticBezierTo(
            r * d * .4,
            -r * d * .8,
            r * d,
            -r * d * .8,
          ),
        pen,
      );
    }
    hill(.57, -.17, const Color(0xffc9deef));
    hill(.65, .22, const Color(0xffa5c7e4));
    hill(.77, -.12, const Color(0xfff7edce));
    hill(.90, .10, coastAccent.withValues(alpha: .09));
    // Keep the horizon out of the translucent pen strokes.
    canvas.drawRect(
      sky,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, .2),
          radius: .61,
          colors: [Color(0xfffff9ed), Color(0xfafff9ed), Color(0x00fff9ed)],
          stops: [0, .55, 1],
        ).createShader(sky),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * .5, h * .88),
        width: r * .81,
        height: r * .065,
      ),
      paint..color = const Color(0x17142737),
    );
  }

  @override
  bool shouldRepaint(_Backdrop oldDelegate) => false;
}
