import 'package:flutter/material.dart';

import '../domain/observation.dart';
import 'animal.dart';
import 'appearance.dart';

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
    final palette = Appearance.of(context).palette;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height > 200 ? 28 : 20),
      child: CustomPaint(
        painter: _Backdrop(palette),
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
  const _Backdrop(this.palette);
  final Palette palette;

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
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.tint, const Color(0xfffff9e9)],
        ).createShader(sky),
    );
    canvas.drawCircle(
      Offset(.20 * w, .25 * h),
      .135 * r,
      paint..color = palette.sun,
    );
    final accent = palette.accent;
    void hill(double y, double bend, Color color) {
      final path = Path()
        ..moveTo(0, y * h)
        ..cubicTo(w * .4, (y + bend) * h, w * .6, (y - bend) * h, w, y * h)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(path, paint..color = color);
    }

    switch (palette) {
      case Palette.coast:
        final pen = Paint()
          ..color = accent.withValues(alpha: .6)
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
      case Palette.grove:
        for (final (x, y) in [(.08, .45), (.17, .56), (.95, .38), (.84, .48)]) {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(x * w, y * h),
              width: r * .23,
              height: h * .5,
            ),
            paint..color = accent.withValues(alpha: .18),
          );
          canvas.drawLine(
            Offset(x * w, y * h),
            Offset(x * w, h * .8),
            Paint()
              ..strokeWidth = 2
              ..color = accent.withValues(alpha: .4),
          );
        }
        hill(.65, -.26, const Color(0xffb7d8b8));
      case Palette.clay:
        for (final (x, y) in [(.92, .23), (.79, .37), (.04, .45)]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x * w - r * .15, y * h, r * .30, h),
              Radius.circular(r * .15),
            ),
            paint..color = accent.withValues(alpha: .13),
          );
        }
        hill(.68, .28, const Color(0xfff0bba0));
    }
    hill(.77, -.12, const Color(0xfff7edce));
    hill(.90, .10, accent.withValues(alpha: .09));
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
  bool shouldRepaint(_Backdrop oldDelegate) => oldDelegate.palette != palette;
}
