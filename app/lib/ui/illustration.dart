import 'package:flutter/material.dart';
import 'package:path_drawing/path_drawing.dart';

/// The field guide uses a common 180 × 110 drawing surface. Only the paths
/// from the bundled illustrations are cached, never user-supplied values.
class Sketch {
  Sketch(this.canvas);
  final Canvas canvas;
  static const outline = Color(0xff303e4d);
  static const ivory = Color(0xfffffaeb);
  static const rose = Color(0xffe78a86);
  static const accent = Color(0xff096d7b);
  static final _paths = <String, Path>{};

  void path(String data, Color fill, {double width = 2}) {
    final path = _paths.putIfAbsent(data, () => parseSvgPathData(data));
    canvas.drawPath(path, Paint()..color = fill);
    if (width > 0) canvas.drawPath(path, _pen(outline, width));
  }

  Paint _pen(Color color, double width) => Paint()
    ..color = color
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;

  void line(String data, {double width = 2, Color color = outline}) {
    canvas.drawPath(
      _paths.putIfAbsent(data, () => parseSvgPathData(data)),
      _pen(color, width),
    );
  }

  void oval(
    double x,
    double y,
    double rx,
    double ry,
    Color fill, {
    double border = 0,
  }) {
    final rect = Rect.fromCenter(
      center: Offset(x, y),
      width: rx * 2,
      height: ry * 2,
    );
    canvas.drawOval(rect, Paint()..color = fill);
    if (border > 0) canvas.drawOval(rect, _pen(outline, border));
  }

  void shadow({double y = 97}) => oval(90, y, 67, 5, const Color(0x16203946));

  void arrow(String data) => line(data, color: accent, width: 3);

  void at(
    double x,
    double y,
    VoidCallback draw, {
    double scale = 1,
    double angle = 0,
    bool mirror = false,
  }) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(angle);
    canvas.scale(mirror ? -scale : scale, scale);
    draw();
    canvas.restore();
  }
}

class Illustration<T extends Enum> extends StatelessWidget {
  const Illustration(this.subject, this.draw, {super.key});
  final T subject;
  final void Function(Sketch, T) draw;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Center(
      child: AspectRatio(
        aspectRatio: 180 / 110,
        child: CustomPaint(painter: _Painter(subject, draw)),
      ),
    ),
  );
}

class _Painter<T extends Enum> extends CustomPainter {
  const _Painter(this.subject, this.draw);
  final T subject;
  final void Function(Sketch, T) draw;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 180, size.height / 110);
    draw(Sketch(canvas), subject);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Painter<T> old) =>
      subject != old.subject || draw != old.draw;
}
