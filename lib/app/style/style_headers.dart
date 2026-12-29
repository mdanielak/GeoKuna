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

var tmpHeader = 0;

/// Trail sign with the title: the board of a signpost in front of the area.
class TrailHeader extends StatelessWidget {
  const TrailHeader(this.continent, {super.key, required this.mark});
  final Continent continent;
  final Color mark;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(border: Border(bottom: look.line)),
      child: tmpHeader == 0
          ? Image.asset(
              'assets/v2/quiz_header_${continent.artId}.webp',
              fit: BoxFit.cover,
              alignment: Alignment.bottomRight,
              cacheWidth: 1080,
            )
          : ColoredBox(color: mark),
    );
  }
}

class TrailTitle extends StatelessWidget {
  const TrailTitle(this.title, {super.key, required this.mark});
  final String title;
  final Color mark;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    if (tmpHeader == 1) {
      final light = mark.computeLuminance() < .4;
      return Row(
        spacing: 10,
        children: [
          Blaze(mark, size: 22),
          Expanded(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: look.title(21, color: light ? Colors.white : look.ink),
            ),
          ),
        ],
      );
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: look.surface,
          shape: SignBorder(side: look.line),
          shadows: const [
            BoxShadow(
              color: Color(0x40000000),
              blurRadius: 3,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(9, 6, SignBorder.point + 4, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 9,
            children: [
              Blaze(mark, size: 20),
              Flexible(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: look.title(20),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
