import 'package:material_ui/material_ui.dart';

import '../../features/atlas/continent.dart';
import 'atlas_parts.dart';
import 'geo_look.dart';
import 'trail_parts.dart';

/// Head of an atlas page: the colour of the area's index tab above a neatline.
class AtlasHeader extends StatelessWidget {
  const AtlasHeader(this.continent, {super.key});
  final Continent continent;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AtlasIndex.colors[continent]!,
    child: Align(
      alignment: Alignment.bottomCenter,
      child: CustomPaint(
        size: const Size(double.infinity, 6),
        painter: _NeatStripPainter(GeoLook.of(context)),
      ),
    ),
  );
}

class _NeatStripPainter extends CustomPainter {
  const _NeatStripPainter(this.look);
  final GeoLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = look.ink;
    canvas.drawRect(Offset.zero & size, Paint()..color = look.surface);
    final bars = (size.width / 44).round().clamp(3, 60);
    for (var i = 0; i < bars; i += 2) {
      canvas.drawRect(
        Rect.fromLTWH(size.width * i / bars, 0, size.width / bars, size.height),
        ink,
      );
    }
    for (final y in [.5, size.height - .5]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), ink);
    }
  }

  @override
  bool shouldRepaint(_NeatStripPainter old) => old.look != look;
}

/// Edge of a hiking map: contour lines and the trail mark of the training.
class TrailHeader extends StatelessWidget {
  const TrailHeader(this.mark, {super.key});
  final Color mark;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    return ColoredBox(
      color: look.bar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRect(
              child: CustomPaint(
                painter: const ContourPainter(opacity: .55),
                foregroundPainter: _FadePainter(look.bar),
              ),
            ),
          ),
          Container(height: 5, color: mark),
          const SizedBox(height: 3),
          Container(height: look.lineWidth, color: look.border),
        ],
      ),
    );
  }
}

/// Clears the left side for the title.
class _FadePainter extends CustomPainter {
  const _FadePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Offset.zero & size,
    Paint()
      ..shader = LinearGradient(
        stops: const [.45, .85],
        colors: [color, color.withValues(alpha: 0)],
      ).createShader(Offset.zero & size),
  );

  @override
  bool shouldRepaint(_FadePainter old) => old.color != color;
}
