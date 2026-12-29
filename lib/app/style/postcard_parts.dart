import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'geo_look.dart';
import 'style_parts.dart';

/// Paper that lies on the dark desk: cream in lantern light, not white.
abstract final class PostcardColors {
  static const paper = Color(0xFFE6DCC4);
  static const ink = Color(0xFF1C2B38);

  /// The written side and the ink of the kuna's pen.
  static const letter = Color(0xFFD8CBAC);
  static const pen = Color(0xFF1B3A73);
  static const cream = Color(0xFFF0E9D8);
}

/// Perforated edge of a postage stamp.
class StampBorder extends ShapeBorder {
  const StampBorder();

  static const _hole = 2.7, _pitch = 8.0;

  Path _path(Rect rect) {
    final path = Path()..moveTo(rect.left, rect.top);
    void edge(Offset from, Offset to) {
      final length = (to - from).distance;
      final along = (to - from) / length;
      final holes = math.max(1, (length / _pitch).round());
      final step = length / holes;
      for (var i = 0; i < holes; i++) {
        final center = from + along * (step * (i + .5));
        final start = center - along * _hole, end = center + along * _hole;
        path
          ..lineTo(start.dx, start.dy)
          ..arcToPoint(
            end,
            radius: const Radius.circular(_hole),
            clockwise: false,
          );
      }
      path.lineTo(to.dx, to.dy);
    }

    edge(rect.topLeft, rect.topRight);
    edge(rect.topRight, rect.bottomRight);
    edge(rect.bottomRight, rect.bottomLeft);
    edge(rect.bottomLeft, rect.topLeft);
    return path..close();
  }

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}

/// Round cancellation mark; with texts it carries the place, date and streak.
class Postmark extends StatelessWidget {
  const Postmark({
    super.key,
    required this.size,
    this.top = '',
    this.middle = '',
    this.bottom = '',
    this.color = const Color(0xFFC9D3DA),
  });
  final double size;
  final String top, middle, bottom;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _PostmarkPainter(top, middle, bottom, color),
  );
}

class _PostmarkPainter extends CustomPainter {
  const _PostmarkPainter(this.top, this.middle, this.bottom, this.color);
  final String top, middle, bottom;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, size.width * .022)
      ..color = color;
    canvas
      ..save()
      ..translate(r, r)
      ..drawCircle(Offset.zero, r * .95, line)
      ..drawCircle(Offset.zero, r * .6, line);
    if (middle.isNotEmpty) {
      final style = TextStyle(
        fontFamily: 'Barlow',
        fontFamilyFallback: GeoLook.fontFallback,
        fontWeight: FontWeight.w600,
        fontSize: size.width * .135,
        height: 1,
        color: color,
      );
      final date = paintedText(middle, style);
      date.paint(canvas, Offset(-date.width / 2, -date.height / 2));
      _arc(canvas, top, r * .775, style, upper: true);
      _arc(canvas, bottom, r * .775, style, upper: false);
    }
    canvas.restore();
  }

  /// Letters along a half circle, closer together for a long name.
  void _arc(
    Canvas canvas,
    String text,
    double radius,
    TextStyle style, {
    required bool upper,
  }) {
    final letters = [for (final c in text.characters) paintedText(c, style)];
    if (letters.isEmpty) return;
    const spacing = 1.6;
    final length = letters.fold<double>(0, (sum, l) => sum + l.width + spacing);
    final scale = math.min(1.0, math.pi * .86 * radius / length);
    // Along the lower half the letters read left to right as well.
    final direction = upper ? 1 : -1;
    var angle = -length * scale / radius / 2;
    for (final letter in letters) {
      final half = (letter.width + spacing) * scale / radius / 2;
      angle += half;
      canvas
        ..save()
        ..rotate(angle * direction)
        ..translate(0, upper ? -radius : radius)
        ..scale(scale);
      letter.paint(canvas, Offset(-letter.width / 2, -letter.height / 2));
      canvas.restore();
      angle += half;
    }
  }

  @override
  bool shouldRepaint(_PostmarkPainter old) =>
      old.top != top ||
      old.middle != middle ||
      old.bottom != bottom ||
      old.color != color;
}

/// „28 XII 26”: the date as post offices stamp it.
String postmarkDate(DateTime day) {
  const months = [
    'I', 'II', 'III', 'IV', 'V', 'VI', //
    'VII', 'VIII', 'IX', 'X', 'XI', 'XII',
  ];
  final year = (day.year % 100).toString().padLeft(2, '0');
  return '${day.day} ${months[day.month - 1]} $year';
}
