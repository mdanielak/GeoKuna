import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';

/// Soft edge of the map data: land cut by the [window] melts into the sea
/// instead of ending in a straight line. The fade keeps out of [core], the
/// part with the quiz areas, except for a narrow strip where they touch.
class MapEdgeFade extends StatelessWidget {
  const MapEdgeFade({
    super.key,
    required this.window,
    required this.core,
    required this.sea,
  });
  final LatLngBounds window, core;
  final Color sea;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    Rect onScreen(LatLngBounds b) => _onScreen(camera, b);
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _EdgeFadePainter(onScreen(window), onScreen(core), sea),
      ),
    );
  }
}

Rect _onScreen(MapCamera camera, LatLngBounds b) => Rect.fromPoints(
  camera.latLngToScreenOffset(LatLng(b.north, b.west)),
  camera.latLngToScreenOffset(LatLng(b.south, b.east)),
);

/// Layers drawn only inside the [window] of the map data. Without it the
/// lines along the coast would also run along the straight cut of the land.
class MapWindowClip extends StatelessWidget {
  const MapWindowClip({
    super.key,
    required this.window,
    required this.children,
  });
  final LatLngBounds window;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ClipRect(
    clipper: _WindowClipper(_onScreen(MapCamera.of(context), window)),
    child: Stack(children: children),
  );
}

class _WindowClipper extends CustomClipper<Rect> {
  const _WindowClipper(this.window);
  final Rect window;

  @override
  Rect getClip(Size size) => window;

  @override
  bool shouldReclip(_WindowClipper old) => old.window != window;
}

class _EdgeFadePainter extends CustomPainter {
  const _EdgeFadePainter(this.window, this.core, this.sea);
  final Rect window, core;
  final Color sea;

  @override
  void paint(Canvas canvas, Size size) {
    // Covers the outlines drawn along the cut itself.
    const overhang = 2.0;
    void fade(Rect strip, Alignment from, Alignment to) => canvas.drawRect(
      strip,
      Paint()
        ..shader = LinearGradient(
          begin: from,
          end: to,
          stops: const [0, .25, .5, .75, 1],
          colors: [
            for (final alpha in const [1.0, .84, .5, .16, .0])
              sea.withValues(alpha: alpha),
          ],
        ).createShader(strip),
    );
    double depth(double margin, double side) =>
        margin.clamp(side * .04, side * .08) + overhang;
    final outer = window.inflate(overhang);
    final Rect(:left, :top, :right, :bottom) = outer;
    final width = window.width, height = window.height;
    fade(
      Rect.fromLTWH(
        left,
        top,
        depth(core.left - window.left, width),
        outer.height,
      ),
      Alignment.centerLeft,
      Alignment.centerRight,
    );
    fade(
      Rect.fromLTRB(
        right - depth(window.right - core.right, width),
        top,
        right,
        bottom,
      ),
      Alignment.centerRight,
      Alignment.centerLeft,
    );
    fade(
      Rect.fromLTWH(
        left,
        top,
        outer.width,
        depth(core.top - window.top, height),
      ),
      Alignment.topCenter,
      Alignment.bottomCenter,
    );
    fade(
      Rect.fromLTRB(
        left,
        bottom - depth(window.bottom - core.bottom, height),
        right,
        bottom,
      ),
      Alignment.bottomCenter,
      Alignment.topCenter,
    );
  }

  @override
  bool shouldRepaint(_EdgeFadePainter old) =>
      old.window != window || old.core != core || old.sea != sea;
}
