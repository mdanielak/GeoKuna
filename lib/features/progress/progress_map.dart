import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart' show LatLngBounds;
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';

import '../../app/style/app_style.dart';
import '../../app/style/atlas_parts.dart';
import '../../app/style/geo_look.dart';
import '../../app/style/style_parts.dart';
import '../../app/style/trail_parts.dart';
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

  /// In the classic style; the others: [ProgressMapInk].
  final Color color;
}

/// Colours and signs of the map in one app style.
class ProgressMapInk {
  const ProgressMapInk({
    required this.sea,
    required this.land,
    required this.boundary,
    required this.lineWidth,
    required this.states,
    required this.due,
    required this.edge,
  });

  static final classic = ProgressMapInk(
    sea: const Color(0xFFCFE6EA),
    land: const Color(0xFFEFEBDD),
    boundary: const Color(0xFF5E7A66),
    lineWidth: .8,
    states: {for (final state in AreaState.values) state: state.color},
    due: ProgressMap.dueColor,
    edge: GeoTheme.ink,
  );

  static const atlas = ProgressMapInk(
    sea: Color(0xFFCFE2EA),
    land: Color(0xFFECEEE9),
    boundary: Color(0xFF1B2730),
    lineWidth: .6,
    states: {
      AreaState.qualified: Color(0xFF6FA868),
      // Under the hatching.
      AreaState.learning: Color(0xFFF3F6EC),
      AreaState.fresh: Color(0xFFFFFFFF),
    },
    due: Color(0xFFA62B63),
    edge: Color(0xFFFFFFFF),
  );

  static const trail = ProgressMapInk(
    sea: Color(0xFFBBDDE8),
    land: Color(0xFFEDEDE4),
    boundary: Color(0xFF161A17),
    lineWidth: .8,
    states: {
      AreaState.qualified: Color(0xFF8DBB6B),
      AreaState.learning: Color(0xFFD3E3B4),
      AreaState.fresh: Color(0xFFFBFBF6),
    },
    due: TrailColors.red,
    edge: Color(0xFF161A17),
  );

  static ProgressMapInk of(AppStyle style) => switch (style) {
    AppStyle.atlas => atlas,
    AppStyle.trail => trail,
    _ => classic,
  };

  final Color sea, land, boundary, due, edge;
  final double lineWidth;
  final Map<AreaState, Color> states;
}

/// Slanted lines of „w nauce” in the atlas, on the map and in its legend.
void paintHatching(Canvas canvas, Rect rect) {
  final paint = Paint()
    ..strokeWidth = 1.7
    ..color = const Color(0xFF7FB07A);
  for (var x = rect.left - rect.height; x < rect.right; x += 5) {
    canvas.drawLine(
      Offset(x, rect.bottom),
      Offset(x + rect.height, rect.top),
      paint,
    );
  }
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

/// Width of the margin with the degrees of the atlas map.
const _degrees = 15.0;

class _ProgressMapState extends State<ProgressMap> {
  Size? _size;
  AppStyle? _style;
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
      final look = GeoLook.of(context);
      if (size != _size || look.style != _style) {
        _size = size;
        _style = look.style;
        // Room for the frame and the degrees written along two edges.
        _geometry = _Geometry(
          widget.catalog,
          look.style == AppStyle.atlas
              ? Rect.fromLTRB(
                  _degrees + NeatFrame.width,
                  _degrees + NeatFrame.width,
                  size.width - NeatFrame.width,
                  size.height - NeatFrame.width,
                )
              : Offset.zero & size,
        );
      }
      return GestureDetector(
        excludeFromSemantics: true,
        onTapUp: (details) {
          final id = _geometry.areaAt(details.localPosition);
          if (id != null) widget.onSelected(widget.catalog.country(id));
        },
        child: CustomPaint(
          size: size,
          painter: _ProgressMapPainter(
            _geometry,
            widget.states,
            widget.due,
            look,
          ),
        ),
      );
    },
  );
}

/// Shapes in screen coordinates; rebuilt only for another region or size.
class _Geometry {
  _Geometry(Catalog catalog, this.view)
    : area = catalog.continent,
      frame = _frame(_boundsFor(catalog.continent)) {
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

  /// Where the map lies in the widget.
  final Rect view;
  final Continent area;
  final Rect frame;

  late final double scale = math.min(
    view.width / frame.width,
    view.height / frame.height,
  );

  Offset place(LatLng p) => (_project(p) - frame.center) * scale + view.center;

  /// Meridians and parallels every [step] degrees that cross the view.
  ({int step, List<int> longitudes, List<int> latitudes}) get graticule {
    final west = _longitude(view.left), east = _longitude(view.right);
    final step = [
      1,
      2,
      5,
      10,
      20,
      30,
    ].firstWhere((s) => (east - west) / s < 6.5, orElse: () => 30);
    final north = _latitude(view.top), south = _latitude(view.bottom);
    List<int> between(double from, double to) => [
      for (var k = (from / step).ceil(); k * step < to; k++) k * step,
    ];
    return (
      step: step,
      longitudes: between(west, east),
      latitudes: between(math.max(-80, south), math.min(80, north)),
    );
  }

  double _longitude(double x) =>
      ((x - view.center.dx) / scale + frame.center.dx) * 180 / math.pi;

  double _latitude(double y) {
    final m = -((y - view.center.dy) / scale + frame.center.dy);
    return (2 * math.atan(math.exp(m)) - math.pi / 2) * 180 / math.pi;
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
  const _ProgressMapPainter(this.geometry, this.states, this.due, this.look);
  final _Geometry geometry;
  final Map<String, AreaState> states;
  final Set<String> due;
  final GeoLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = ProgressMapInk.of(look.style);
    final atlas = look.style == AppStyle.atlas;
    final view = geometry.view;
    final fill = Paint();
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = ink.lineWidth
      ..strokeJoin = StrokeJoin.round
      ..color = ink.boundary;
    canvas
      ..save()
      ..clipRect(view)
      ..drawRect(view, fill..color = ink.sea);
    if (atlas) _paintGraticule(canvas);
    canvas.drawPath(geometry.context, fill..color = ink.land);
    Color colorOf(String id) => ink.states[states[id] ?? AreaState.fresh]!;
    if (atlas) {
      for (final inset in geometry.insets) {
        canvas.drawRect(inset, fill..color = ink.sea);
      }
    }
    for (final MapEntry(key: id, value: path) in geometry.areas.entries) {
      canvas.drawPath(path, fill..color = colorOf(id));
      if (atlas && states[id] == AreaState.learning) {
        canvas
          ..save()
          ..clipPath(path);
        paintHatching(canvas, path.getBounds().intersect(view));
        canvas.restore();
      }
    }
    if (look.style == AppStyle.trail) {
      // Contour lines on the land of the quiz only.
      canvas.save();
      final land = Path()..fillType = PathFillType.evenOdd;
      for (final path in geometry.areas.values) {
        land.addPath(path, Offset.zero);
      }
      canvas.clipPath(land);
      ContourPainter.paintOn(canvas, size, opacity: .45, zoom: 1.7);
      canvas.restore();
    }
    for (final path in geometry.areas.values) {
      canvas.drawPath(path, line);
    }
    for (final inset in geometry.insets) {
      canvas.drawRect(inset, line);
    }
    void dot(Offset center, double radius, Color color, Color edge) => canvas
      ..drawCircle(center, radius + 1.5, fill..color = edge)
      ..drawCircle(center, radius, fill..color = color);
    for (final id in geometry.small) {
      dot(
        geometry.centers[id]!,
        4,
        // Hatching would not show on a marker.
        atlas && states[id] == AreaState.learning
            ? const Color(0xFFB9D3B2)
            : colorOf(id),
        look.ink,
      );
    }
    for (final id in due) {
      final center = geometry.centers[id];
      if (center == null) continue;
      if (look.style == AppStyle.trail) {
        final mark = Rect.fromCenter(center: center, width: 13, height: 13);
        canvas
          ..drawRect(mark.inflate(1.2), fill..color = ink.edge)
          ..drawRect(mark, fill..color = Colors.white)
          ..drawRect(
            Rect.fromCenter(center: center, width: 13, height: 4.6),
            fill..color = ink.due,
          );
      } else {
        dot(center, atlas ? 4.6 : 4, ink.due, ink.edge);
      }
    }
    canvas.restore();
    if (atlas) _paintFrame(canvas);
  }

  void _paintGraticule(Canvas canvas) {
    final net = geometry.graticule;
    final view = geometry.view;
    final paint = Paint()
      ..strokeWidth = .7
      ..color = const Color(0xFF8FB4C4);
    for (final longitude in net.longitudes) {
      final x = geometry.place(LatLng(0, longitude.toDouble())).dx;
      canvas.drawLine(Offset(x, view.top), Offset(x, view.bottom), paint);
    }
    for (final latitude in net.latitudes) {
      final y = geometry.place(LatLng(latitude.toDouble(), 0)).dy;
      canvas.drawLine(Offset(view.left, y), Offset(view.right, y), paint);
    }
  }

  /// Bars of the frame end at the lines of the net, as on a printed map.
  void _paintFrame(Canvas canvas) {
    final net = geometry.graticule;
    final outer = geometry.view.inflate(NeatFrame.width);
    final columns = [
      for (final longitude in net.longitudes)
        geometry.place(LatLng(0, longitude.toDouble())).dx - outer.left,
    ];
    final rows = [
      for (final latitude in net.latitudes.reversed)
        geometry.place(LatLng(latitude.toDouble(), 0)).dy - outer.top,
    ];
    // Twice as many bars as lines, so that each line starts one.
    List<double> bars(List<double> lines, double length) => [
      0,
      for (final (index, line) in lines.indexed) ...[
        if (index > 0) (lines[index - 1] + line) / 2,
        line,
      ],
      length,
    ];
    paintNeatline(
      canvas,
      outer,
      look,
      columns: bars(columns, outer.width),
      rows: bars(rows, outer.height),
    );
    final style = TextStyle(
      fontFamily: look.bodyFamily,
      fontFamilyFallback: GeoLook.fontFallback,
      fontSize: 11.5,
      height: 1.1,
      color: look.ink,
    );
    for (final (index, longitude) in net.longitudes.indexed) {
      // Oceania is drawn with longitudes shifted by half the globe.
      final real = geometry.area == Continent.oceania
          ? (longitude + 360) % 360 - 180
          : longitude;
      final text = paintedText(_degree(real, 'E', 'W'), style);
      final x = outer.left + columns[index] - text.width / 2;
      if (x < outer.left || x + text.width > outer.right) continue;
      text.paint(canvas, Offset(x, outer.top - text.height - 1));
    }
    for (final (index, latitude) in net.latitudes.reversed.indexed) {
      final text = paintedText(_degree(latitude, 'N', 'S'), style);
      final y = outer.top + rows[index] + text.width / 2;
      if (y > outer.bottom || y - text.width < outer.top) continue;
      canvas
        ..save()
        ..translate(outer.left - text.height - 1, y)
        ..rotate(-math.pi / 2);
      text.paint(canvas, Offset.zero);
      canvas.restore();
    }
  }

  static String _degree(int value, String positive, String negative) =>
      value == 0 || value.abs() == 180
      ? '${value.abs()}°'
      : '${value.abs()}°${value > 0 ? positive : negative}';

  @override
  bool shouldRepaint(_ProgressMapPainter old) =>
      old.geometry != geometry ||
      old.states != states ||
      old.due != due ||
      old.look != look;
}
