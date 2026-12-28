import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart' show LatLngBounds;
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../atlas/catalog.dart';
import '../atlas/continent.dart';
import '../atlas/region_bounds.dart';

/// What the learner has reached in one area, in one category.
enum AreaState {
  qualified(GeoTheme.seed),
  learning(Color(0xFFA5CF86)),
  fresh(GeoTheme.ivory);

  const AreaState(this.color);
  final Color color;
}

/// Still picture of a region that turns green as its areas are learned. No
/// zoom or panning, so it never traps the scrolling of the page; a tap opens
/// the area. The list below the map offers the same to a screen reader.
class ProgressMap extends StatefulWidget {
  const ProgressMap({
    super.key,
    required this.catalog,
    required this.states,
    required this.due,
    required this.onSelected,
  });
  final Catalog catalog;
  final Map<String, AreaState> states;

  /// Areas with a review waiting: marked with a dot.
  final Set<String> due;
  final ValueChanged<Country> onSelected;

  static const dueColor = Color(0xFFF2B441);

  /// Height of the map at [width]; the same before the shapes are loaded.
  static double heightFor(Continent area, double width) {
    final frame = _frame(_boundsFor(area));
    return (width * frame.height / frame.width).clamp(
      200.0,
      math.max(420.0, width * .9),
    );
  }

  @override
  State<ProgressMap> createState() => _ProgressMapState();
}

/// Every area is in view, unlike in [portraitBoundsFor]: Iceland, the
/// islands around Africa and the atolls of Oceania count as well.
LatLngBounds _boundsFor(Continent area) => switch (area) {
  Continent.europe => LatLngBounds(
    const LatLng(33.8, -25),
    const LatLng(71.3, 48),
  ),
  Continent.africa => LatLngBounds(
    const LatLng(-35.5, -26),
    const LatLng(37.7, 60),
  ),
  Continent.oceania => LatLngBounds(
    const LatLng(-48, -69),
    const LatLng(14, 25),
  ),
  _ => portraitBoundsFor(area),
};

/// Web Mercator in radians, north up.
Offset _project(LatLng p) => Offset(
  p.longitude * math.pi / 180,
  -math.log(
    math.tan(math.pi / 4 + p.latitude.clamp(-84.0, 84.0) * math.pi / 360),
  ),
);

Rect _frame(LatLngBounds b) => Rect.fromPoints(
  _project(LatLng(b.north, b.west)),
  _project(LatLng(b.south, b.east)),
);

class _ProgressMapState extends State<ProgressMap> {
  Size? _size;
  late _Geometry _geometry;

  @override
  void didUpdateWidget(ProgressMap old) {
    super.didUpdateWidget(old);
    if (old.catalog != widget.catalog) _size = null;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      if (size != _size) {
        _size = size;
        _geometry = _Geometry(widget.catalog, size);
      }
      return GestureDetector(
        excludeFromSemantics: true,
        onTapUp: (details) {
          final id = _geometry.areaAt(details.localPosition);
          if (id != null) widget.onSelected(widget.catalog.country(id));
        },
        child: CustomPaint(
          size: size,
          painter: _ProgressMapPainter(_geometry, widget.states, widget.due),
        ),
      );
    },
  );
}

/// Shapes in screen coordinates; rebuilt only for another region or size.
class _Geometry {
  _Geometry(Catalog catalog, Size size) {
    final frame = _frame(_boundsFor(catalog.continent));
    final scale = math.min(
      size.width / frame.width,
      size.height / frame.height,
    );
    Offset place(LatLng p) =>
        (_project(p) - frame.center) * scale + size.center(Offset.zero);
    void add(Path path, List<List<LatLng>> rings) {
      for (final ring in rings) {
        path.addPolygon([for (final p in ring) place(p)], true);
      }
    }

    for (final rings in catalog.context) {
      add(context, rings);
    }
    for (final shape in catalog.shapes) {
      add(
        areas.putIfAbsent(
          shape.countryId,
          () => Path()..fillType = PathFillType.evenOdd,
        ),
        shape.rings,
      );
    }
    for (final country in catalog.countries) {
      centers[country.id] = place(country.center);
      if (country.small) small.add(country.id);
    }
    for (final inset in catalog.insetFrames) {
      final b = inset.bounds;
      insets.add(
        Rect.fromPoints(
          place(LatLng(b.north, b.west)),
          place(LatLng(b.south, b.east)),
        ),
      );
    }
  }

  final context = Path()..fillType = PathFillType.evenOdd;
  final areas = <String, Path>{};
  final centers = <String, Offset>{};
  final small = <String>{};
  final insets = <Rect>[];

  /// Small areas first: their markers lie on top of their neighbours.
  String? areaAt(Offset point) {
    String? nearest;
    var distance = 18.0;
    for (final id in small) {
      final d = (centers[id]! - point).distance;
      if (d < distance) (nearest, distance) = (id, d);
    }
    return nearest ??
        areas.entries
            .where((area) => area.value.contains(point))
            .firstOrNull
            ?.key;
  }
}

class _ProgressMapPainter extends CustomPainter {
  const _ProgressMapPainter(this.geometry, this.states, this.due);
  final _Geometry geometry;
  final Map<String, AreaState> states;
  final Set<String> due;

  static const _sea = Color(0xFFCFE6EA);
  static const _contextLand = Color(0xFFEFEBDD);
  static const _boundary = Color(0xFF5E7A66);

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint();
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..strokeJoin = StrokeJoin.round
      ..color = _boundary;
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, fill..color = _sea)
      ..drawPath(geometry.context, fill..color = _contextLand);
    Color colorOf(String id) => (states[id] ?? AreaState.fresh).color;
    for (final MapEntry(key: id, value: path) in geometry.areas.entries) {
      canvas
        ..drawPath(path, fill..color = colorOf(id))
        ..drawPath(path, line);
    }
    for (final inset in geometry.insets) {
      canvas.drawRect(inset, line);
    }
    void dot(Offset center, double radius, Color color, Color edge) => canvas
      ..drawCircle(center, radius + 1.5, fill..color = edge)
      ..drawCircle(center, radius, fill..color = color);
    for (final id in geometry.small) {
      dot(geometry.centers[id]!, 4, colorOf(id), GeoTheme.ink);
    }
    for (final id in due) {
      final center = geometry.centers[id];
      if (center == null) continue;
      dot(center, 4, ProgressMap.dueColor, GeoTheme.ink);
    }
  }

  @override
  bool shouldRepaint(_ProgressMapPainter old) =>
      old.geometry != geometry || old.states != states || old.due != due;
}
