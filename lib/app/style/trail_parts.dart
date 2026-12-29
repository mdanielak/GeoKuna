import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'geo_look.dart';
import 'style_parts.dart';

/// Colours of Polish trail marks; one per category.
abstract final class TrailColors {
  static const red = Color(0xFFC4161C);
  static const green = Color(0xFF1E7B3A);
  static const blue = Color(0xFF1D5FA8);
  static const yellow = Color(0xFFF2C200);
  static const black = Color(0xFF161A17);

  static Color ofTopic(String topic) => switch (topic) {
    'map' => green,
    'capitals' => blue,
    'flags' => yellow,
    _ => black,
  };
}

/// Trail mark: a coloured stripe between two white ones.
class Blaze extends StatelessWidget {
  const Blaze(this.color, {super.key, this.size = 26});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      border: Border.all(color: const Color(0xFF7C857E), width: .8),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: const [.32, .32, .68, .68],
        colors: [Colors.white, color, color, Colors.white],
      ),
    ),
  );
}

/// Board of a signpost with one pointed end.
class SignBorder extends OutlinedBorder {
  const SignBorder({super.side, this.toRight = true});
  final bool toRight;

  static const point = 22.0;

  Path _path(Rect r) {
    final p = math.min(point, r.width / 3);
    return Path()..addPolygon(
      toRight
          ? [
              r.topLeft,
              Offset(r.right - p, r.top),
              r.centerRight,
              Offset(r.right - p, r.bottom),
              r.bottomLeft,
            ]
          : [
              Offset(r.left + p, r.top),
              r.topRight,
              r.bottomRight,
              Offset(r.left + p, r.bottom),
              r.centerLeft,
            ],
      true,
    );
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(side.width / 2));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawPath(
      _path(rect.deflate(side.width / 2)),
      side.toPaint()..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  SignBorder copyWith({BorderSide? side}) =>
      SignBorder(side: side ?? this.side, toRight: toRight);

  @override
  SignBorder scale(double t) =>
      SignBorder(side: side.scale(t), toRight: toRight);
}

/// One arm of the signpost: a slightly tilted board that is a button.
class SignBoard extends StatelessWidget {
  const SignBoard({
    super.key,
    required this.child,
    required this.onTap,
    this.color = Colors.white,
    this.toRight = true,
    this.degrees = 0,
    this.minHeight = 48,
    this.semanticLabel,
  });
  final Widget child;
  final VoidCallback onTap;
  final Color color;
  final bool toRight;
  final double degrees, minHeight;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: degrees * math.pi / 180,
    child: Semantics(
      button: true,
      onTap: onTap,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: Material(
        color: color,
        elevation: 2,
        clipBehavior: Clip.antiAlias,
        shape: SignBorder(side: GeoLook.of(context).line, toRight: toRight),
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: minHeight),
            padding: EdgeInsets.fromLTRB(
              toRight ? 14 : SignBorder.point + 14,
              5,
              toRight ? SignBorder.point + 12 : 14,
              5,
            ),
            alignment: Alignment.centerLeft,
            child: child,
          ),
        ),
      ),
    ),
  );
}

/// Wooden post behind the boards.
class SignPost extends StatelessWidget {
  const SignPost({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: 16,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        stops: [0, .3, .3, .36, .36, .64, .64, .7, .7],
        colors: [
          Color(0xFF8A6A4A),
          Color(0xFF8A6A4A),
          Color(0xFF6B4F35),
          Color(0xFF6B4F35),
          Color(0xFF8A6A4A),
          Color(0xFF8A6A4A),
          Color(0xFF6B4F35),
          Color(0xFF6B4F35),
          Color(0xFF8A6A4A),
        ],
      ),
      border: Border.all(color: GeoLook.of(context).ink, width: 1.4),
    ),
  );
}

/// Elevation profile of the trail to gold; the medals are mountain huts.
class TrailProfile extends StatelessWidget {
  const TrailProfile(this.milestones, {super.key, this.height = 70});
  final Milestones milestones;

  /// Height of the terrain above the axis.
  final double height;

  @override
  Widget build(BuildContext context) {
    final scaler = drawingScaler(context);
    return CustomPaint(
      size: Size(double.infinity, height + scaler.scale(36)),
      painter: _ProfilePainter(milestones, GeoLook.of(context), scaler),
    );
  }
}

class _ProfilePainter extends CustomPainter {
  const _ProfilePainter(this.data, this.look, this.scaler);
  final Milestones data;
  final GeoLook look;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final base = size.height - scaler.scale(36);
    final width = size.width - 20;
    final total = math.max(1, data.total);
    double x(double t) => 8 + width * t;
    double y(double t) {
      final h =
          .1 + .5 * t + .09 * math.sin(t * 17) + .05 * math.sin(t * 41 + 1);
      return base - h * (base - scaler.scale(8));
    }

    Path way(double from, double to) {
      final path = Path()..moveTo(x(from), y(from));
      final steps = math.max(1, ((to - from) * 90).ceil());
      for (var i = 1; i <= steps; i++) {
        final t = from + (to - from) * i / steps;
        path.lineTo(x(t), y(t));
      }
      return path;
    }

    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round
      ..color = look.ink;
    canvas
      ..drawPath(
        way(0, 1)
          ..lineTo(x(1), base)
          ..lineTo(x(0), base)
          ..close(),
        Paint()..color = const Color(0xFFB9CF9C),
      )
      ..drawLine(Offset(x(0), base), Offset(x(1), base), ink);
    // Dashes of the way ahead.
    for (final metric in way(0, 1).computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 9) {
        canvas.drawPath(metric.extractPath(d, d + 5), ink);
      }
    }
    final reached = data.value / total;
    if (data.value > 0) {
      canvas.drawPath(
        way(0, reached),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeJoin = StrokeJoin.round
          ..color = look.accent,
      );
    }

    var end = size.width;
    void below(int step, String name, double t) {
      final number = paintedText(
        '$step',
        look.title(15.5, weight: FontWeight.w600),
        scaler: scaler,
      );
      final label = paintedText(
        name,
        look.title(15, weight: FontWeight.w500),
        scaler: scaler,
      );
      // A name too close to the next medal's moves left.
      double left(TextPainter p) =>
          math.max(0, math.min(x(t) - p.width / 2, end - p.width));
      number.paint(canvas, Offset(left(number), base + 2));
      label.paint(canvas, Offset(left(label), base + 2 + number.height));
      end = left(label) - 7;
    }

    final thin = Paint()
      ..strokeWidth = .8
      ..color = look.ink;
    final fill = Paint()..color = look.ink;
    for (final (step, name) in data.steps.reversed) {
      final t = step / total;
      final at = Offset(x(t), y(t));
      canvas
        ..drawLine(at, Offset(at.dx, base), thin)
        ..drawPath(
          Path()..addPolygon([
            at + const Offset(-9, -8),
            at + const Offset(0, -16),
            at + const Offset(9, -8),
          ], true),
          fill,
        )
        ..drawRect(
          Rect.fromLTRB(at.dx - 5.5, at.dy - 8, at.dx + 5.5, at.dy),
          fill,
        );
      below(step, name, t);
    }
    below(0, '', 0);
    final here = Offset(x(reached), y(reached));
    canvas
      ..drawCircle(here, 8, Paint()..color = look.accent)
      ..drawCircle(here, 4.2, Paint()..color = look.surface);
    final value = paintedText(
      '${data.value}',
      look.title(21, color: look.accent),
      scaler: scaler,
    );
    // Beside the mark when a hut stands right there.
    final hut = data.steps.any((s) => (x(s.$1 / total) - here.dx).abs() < 16);
    final dx = hut ? -value.width - 13 : -value.width / 2;
    value.paint(
      canvas,
      Offset(
        (here.dx + dx).clamp(0.0, size.width - value.width),
        here.dy - value.height - (hut ? 4 : 9),
      ),
    );
  }

  @override
  bool shouldRepaint(_ProfilePainter old) =>
      old.data != data || old.look != look || old.scaler != scaler;
}

/// Brown contour lines of a made-up terrain, as on a hiking map.
class ContourPainter extends CustomPainter {
  const ContourPainter({this.opacity = .4});
  final double opacity;

  static final _cache = <(Size, double), (Path, Path)>{};

  /// Thin lines and every fourth, thicker one.
  static (Path, Path) paths(Size size, {double zoom = 1}) {
    final key = (size, zoom);
    if (_cache[key] case final done?) return done;
    if (_cache.length > 6) _cache.clear();
    return _cache[key] = _trace(size, zoom);
  }

  static double _height(double x, double y) =>
      math.sin(x * .011 + y * .006 + .4) +
      .8 * math.sin(y * .013 - x * .007 + 2.1) +
      .55 * math.sin(x * .019 - y * .004 + 1.3) +
      .45 * math.sin(x * .005 + y * .021 + 4);

  /// Marching squares: each cell adds the pieces of the lines crossing it.
  static (Path, Path) _trace(Size size, double zoom) {
    const cell = 9.0, step = .34;
    final thin = Path(), thick = Path();
    final columns = (size.width / cell).ceil(),
        rows = (size.height / cell).ceil();
    var above = <double>[];
    for (var row = 0; row <= rows; row++) {
      final current = [
        for (var c = 0; c <= columns; c++)
          _height(c * cell * zoom, row * cell * zoom),
      ];
      if (row > 0) {
        for (var c = 0; c < columns; c++) {
          final a = above[c], b = above[c + 1];
          final d = current[c], e = current[c + 1];
          final low = math.min(math.min(a, b), math.min(d, e));
          final high = math.max(math.max(a, b), math.max(d, e));
          final x = c * cell, y = (row - 1) * cell;
          for (var k = (low / step).ceil(); k * step < high; k++) {
            final level = k * step;
            double at(double p, double q) => cell * (level - p) / (q - p);
            bool crosses(double p, double q) => (p < level) != (q < level);
            final points = [
              if (crosses(a, b)) Offset(x + at(a, b), y),
              if (crosses(b, e)) Offset(x + cell, y + at(b, e)),
              if (crosses(d, e)) Offset(x + at(d, e), y + cell),
              if (crosses(a, d)) Offset(x, y + at(a, d)),
            ];
            final path = k % 4 == 0 ? thick : thin;
            for (var i = 0; i + 1 < points.length; i += 2) {
              path
                ..moveTo(points[i].dx, points[i].dy)
                ..lineTo(points[i + 1].dx, points[i + 1].dy);
            }
          }
        }
      }
      above = current;
    }
    return (thin, thick);
  }

  @override
  void paint(Canvas canvas, Size size) =>
      paintOn(canvas, size, opacity: opacity);

  static void paintOn(
    Canvas canvas,
    Size size, {
    double opacity = .4,
    double zoom = 1,
  }) {
    final (thin, thick) = paths(size, zoom: zoom);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = .7
      ..color = const Color(0xFFA8703A).withValues(alpha: opacity);
    canvas
      ..drawPath(thin, paint)
      ..drawPath(thick, paint..strokeWidth = 1.4);
  }

  @override
  bool shouldRepaint(ContourPainter old) => old.opacity != opacity;
}

/// Page on a hiking map: the contour lines stay while the page scrolls.
class ContourPage extends StatelessWidget {
  const ContourPage({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const RepaintBoundary(
        child: CustomPaint(painter: ContourPainter(), isComplex: true),
      ),
      child,
    ],
  );
}
