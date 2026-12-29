import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';

import '../../app/style/geo_look.dart';
import '../settings/app_preferences.dart';
import 'catalog.dart';
import 'continent.dart';

/// Offline relief tiles (tools/data_pipeline/build_relief.py): one shared
/// set for unshifted maps, one for Oceania's 180°-shifted coordinates.
String reliefTileTemplate(Continent continent) =>
    'assets/maps/styles/relief/tiles/'
    '${continent == Continent.oceania ? 'oceania' : 'world'}_{z}_{x}_{y}.webp';

class MapPalette {
  const MapPalette(this.appearance, {this.night = false});
  final MapAppearance appearance;

  /// Colours for the dark app style: dark sea, muted land, bright answers.
  final bool night;

  /// Multiplied with the relief tiles at night; turns their sea into [ocean].
  static const nightTiles = Color(0xFF576B80);

  Color get ocean => switch (appearance) {
    MapAppearance.atlas =>
      night ? const Color(0xFF14293C) : const Color(0xFFBCE0F1),
    MapAppearance.paper =>
      night ? const Color(0xFF23251E) : const Color(0xFFD9DCC4),
    // Matches the lightened Natural Earth water around the relief tiles.
    MapAppearance.relief =>
      night ? const Color(0xFF32516F) : const Color(0xFF93C0DE),
    MapAppearance.outline =>
      night ? const Color(0xFF12212C) : const Color(0xFFEAF4FA),
  };

  /// Country borders: darker and thicker than before so neighbours read
  /// clearly at a glance, while staying calmer than answer colours.
  Color get boundary => switch (appearance) {
    MapAppearance.atlas =>
      night ? const Color(0xFF0A131B) : const Color(0xFF4F6470),
    MapAppearance.paper =>
      night ? const Color(0xFF100E08) : const Color(0xFF6B5A3E),
    MapAppearance.relief =>
      night ? const Color(0xFF101B24) : const Color(0xFF4F6352),
    // At night chalk on a blackboard.
    MapAppearance.outline =>
      night ? const Color(0xFFB9C6CB) : const Color(0xFF2B3A44),
  };

  /// Strokes drawn under the land, outermost first; the fills cover their
  /// inner half, so only the sea side shows. Paper: engraved water lines
  /// along every coast; modern atlas: a soft shadow; relief: none;
  /// outline map: a blue pencil line.
  List<(double, Color)> coastRings(double zoom) {
    final scale = ((zoom - 1) / 3.5).clamp(.35, 1.0);
    final water = night ? const Color(0xFFA8976B) : const Color(0xFF6B5A3E);
    final shadow = night ? const Color(0xFF6FA3C7) : const Color(0xFF1F4E66);
    final rings = switch (appearance) {
      // Each ink stroke is followed by a slightly narrower sea stroke, leaving
      // a thin engraved line 2, 4.5 and 7.5 px off the coast.
      MapAppearance.paper => [
        (15.0, water.withValues(alpha: .35)),
        (13.6, ocean),
        (9.0, water.withValues(alpha: .45)),
        (7.8, ocean),
        (4.0, water.withValues(alpha: .55)),
      ],
      MapAppearance.atlas => [
        (9.0, shadow.withValues(alpha: .06)),
        (6.0, shadow.withValues(alpha: .08)),
        (3.5, shadow.withValues(alpha: .12)),
      ],
      MapAppearance.relief => const <(double, Color)>[],
      // The blue pencil along the coast.
      MapAppearance.outline => const [
        (9.0, Color(0x3373B4DA)),
        (5.0, Color(0x8073B4DA)),
      ],
    };
    // A small map keeps only the line next to the coast.
    return [
      for (final (width, color) in scale < .5 ? rings.reversed.take(1) : rings)
        (width * scale, color),
    ];
  }

  /// Relief style: fill of moved insets, where the tiles show only sea.
  Color get insetLand =>
      night ? const Color(0xFF66705F) : const Color(0xFFE6E2C6);

  /// Edge and caption of an inset.
  Color get insetInk => night ? const Color(0xFFD3DADC) : boundary;

  /// Relief style: over the tiles; at night it lifts the land off the sea.
  Color get reliefLand => night ? const Color(0x33E8D9A8) : Colors.transparent;

  /// Ink of the paper atlas frame, compass rose and vignette.
  Color get ink => night ? const Color(0xFF14110B) : const Color(0xFF5B4A31);
  Color get paperLight =>
      night ? const Color(0xFFB5A67F) : const Color(0xFFF4ECD6);

  /// Land outside the quiz: neutral, so it reads as "not asked here".
  Color get contextLand => switch (appearance) {
    MapAppearance.atlas =>
      night ? const Color(0xFF2B3842) : const Color(0xFFE9E7E1),
    MapAppearance.paper =>
      night ? const Color(0xFF38372C) : const Color(0xFFE4D8BC),
    MapAppearance.relief =>
      night ? const Color(0x14F2EFE6) : const Color(0x40F2EFE6),
    MapAppearance.outline =>
      night ? const Color(0xFF192A35) : const Color(0xFFEDEEEB),
  };
  double get boundaryWidth => appearance == MapAppearance.relief ? 1.3 : 1.2;
  Color get markerFill =>
      night ? const Color(0xFF2F4F6A) : const Color(0xFFFAF7E9);

  // Answer states, the same in every style: they must beat any land fill.
  Color get correct =>
      night ? const Color(0xFF4CC987) : const Color(0xFF146B3A);
  Color get wrong => night ? const Color(0xFFF2604C) : const Color(0xFFA12626);
  Color get selected =>
      night ? const Color(0xFFF0C36A) : const Color(0xFFD0A751);
  Color get markerBorder =>
      night ? const Color(0xFFF0E9D8) : const Color(0xFF365643);
  Color get correctLabel => const Color(0xFF185B2A);
  Color get wrongLabel => const Color(0xFF8C1D18);
  Color get labelShadow => const Color(0x55000000);

  /// Zoom buttons, in the colours of the map they lie on.
  Color get control => night
      ? const Color(0xFF243F57)
      : appearance == MapAppearance.paper
      ? paperLight
      : const Color(0xFFFBFCF8);
  Color get onControl => night
      ? const Color(0xFFF0E9D8)
      : switch (appearance) {
          MapAppearance.relief => const Color(0xFF2F4A3A),
          MapAppearance.atlas => const Color(0xFF27495C),
          MapAppearance.paper => ink,
          MapAppearance.outline => const Color(0xFF2B3A44),
        };

  /// Fills of the areas; [countryColoring] gives neighbours different ones.
  List<Color> get fills => switch (appearance) {
    MapAppearance.paper when night => const [
      Color(0xFF6B5E3C),
      Color(0xFF585B37),
      Color(0xFF6F5340),
      Color(0xFF615946),
      Color(0xFF505B43),
    ],
    MapAppearance.paper => const [
      Color(0xFFE9D7A6), // ochre
      Color(0xFFD3D5A2), // olive
      Color(0xFFE9C6A2), // light terracotta
      Color(0xFFDCCDB0), // stone
      Color(0xFFCAD5AE), // pale moss
    ],
    // White as paper to write on: here the borders tell areas apart.
    MapAppearance.outline => [
      night ? const Color(0xFF243844) : const Color(0xFFFFFFFF),
    ],
    _ when night => const [
      Color(0xFF6E6440),
      Color(0xFF4B6642),
      Color(0xFF75563F),
      Color(0xFF5C5576),
      Color(0xFF3F675F),
    ],
    _ => const [
      Color(0xFFF6E3A6), // sun
      Color(0xFFC4E5A9), // leaf
      Color(0xFFF8CBA8), // apricot
      Color(0xFFDCCDF0), // lilac
      Color(0xFFAEE0CF), // aqua
    ],
  };
}

/// Builds its layers again only when the map passes a half of a zoom level,
/// not on every frame of a gesture.
class ZoomSteps extends StatefulWidget {
  const ZoomSteps({super.key, required this.builder});
  final Widget Function(double zoom) builder;

  @override
  State<ZoomSteps> createState() => _ZoomStepsState();
}

class _ZoomStepsState extends State<ZoomSteps> {
  double? _step;
  Widget? _child;

  @override
  void didUpdateWidget(ZoomSteps old) {
    super.didUpdateWidget(old);
    _step = null;
  }

  @override
  Widget build(BuildContext context) {
    final step = (MapCamera.of(context).zoom * 2).round() / 2;
    if (step != _step) {
      _step = step;
      _child = widget.builder(step);
    }
    return _child!;
  }
}

final _colorings = Expando<Map<String, int>>();

/// Greedy colouring of the land-border graph (countries sharing border
/// vertices), so adjacent countries never share a fill. Cached per catalog.
Map<String, int> countryColoring(Catalog catalog, int colors) =>
    _colorings[catalog] ??= () {
      final owners = <int, Set<String>>{};
      for (final shape in catalog.shapes) {
        for (final ring in shape.rings) {
          for (final point in ring) {
            final key =
                (point.latitude * 1e4).round() * 4000000 +
                (point.longitude * 1e4).round();
            (owners[key] ??= {}).add(shape.countryId);
          }
        }
      }
      final shared = <String, Map<String, int>>{};
      for (final ids in owners.values.where((ids) => ids.length > 1)) {
        for (final a in ids) {
          for (final b in ids.where((b) => b != a)) {
            final counts = shared[a] ??= {};
            counts[b] = (counts[b] ?? 0) + 1;
          }
        }
      }
      final neighbours = {
        for (final c in catalog.countries)
          c.id: {
            for (final MapEntry(:key, :value) in (shared[c.id] ?? {}).entries)
              if (value >= 2) key,
          },
      };
      final order = [...catalog.countries.map((c) => c.id)]
        ..sort((a, b) {
          final degree = neighbours[b]!.length.compareTo(neighbours[a]!.length);
          return degree != 0 ? degree : a.compareTo(b);
        });
      final result = <String, int>{};
      for (final id in order) {
        final used = {for (final n in neighbours[id]!) result[n]};
        var color = 0;
        while (used.contains(color) && color < colors - 1) {
          color++;
        }
        result[id] = color;
      }
      return result;
    }();

/// Purely decorative surface; it cannot receive a map gesture or an answer.
class MapSurface extends StatelessWidget {
  const MapSurface({super.key, required this.appearance});
  final MapAppearance appearance;
  @override
  Widget build(BuildContext context) {
    final night = GeoLook.of(context).night;
    // The relief sea is darkened together with the tiles.
    final palette = MapPalette(
      appearance,
      night: night && appearance != MapAppearance.relief,
    );
    return IgnorePointer(
      child: RepaintBoundary(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: appearance == MapAppearance.paper
                ? RadialGradient(
                    radius: 1.1,
                    colors: [
                      Color.lerp(
                        palette.ocean,
                        palette.paperLight,
                        night ? .12 : .45,
                      )!,
                      palette.ocean,
                    ],
                  )
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      palette.ocean,
                      Color.lerp(
                        palette.ocean,
                        Colors.white,
                        palette.night ? .04 : .14,
                      )!,
                    ],
                  ),
          ),
          child: appearance == MapAppearance.paper
              ? CustomPaint(painter: _PaperGrain(palette.ink))
              : null,
        ),
      ),
    );
  }
}

/// Speckles and short fibres of old paper, fixed by a seed.
class _PaperGrain extends CustomPainter {
  const _PaperGrain(this.ink);
  final Color ink;
  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(41);
    final dot = Paint()..color = ink.withValues(alpha: .09);
    final fibre = Paint()
      ..color = ink.withValues(alpha: .07)
      ..strokeWidth = .6;
    final area = size.width * size.height;
    for (var i = 0; i < area / 90; i++) {
      canvas.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        ),
        .3 + random.nextDouble() * .4,
        dot,
      );
    }
    for (var i = 0; i < area / 2600; i++) {
      final start = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height,
      );
      final angle = random.nextDouble() * math.pi;
      final length = 3 + random.nextDouble() * 7;
      canvas.drawLine(
        start,
        start + Offset(math.cos(angle), math.sin(angle)) * length,
        fibre,
      );
    }
  }

  @override
  bool shouldRepaint(_PaperGrain oldDelegate) => oldDelegate.ink != ink;
}

/// Paper atlas over the map: darker edges and a double neatline whose band
/// alternates ink and paper every 5° of the real graticule.
class PaperAtlasFrame extends StatelessWidget {
  const PaperAtlasFrame({super.key});
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: CustomPaint(
        size: Size.infinite,
        painter: _FramePainter(
          MapCamera.of(context),
          night: GeoLook.of(context).night,
        ),
      ),
    ),
  );
}

class _FramePainter extends CustomPainter {
  const _FramePainter(this.camera, {required this.night});
  final MapCamera camera;
  final bool night;
  static const _outer = 4.0, _band = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final palette = MapPalette(MapAppearance.paper, night: night);
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: .95,
          colors: [
            palette.ink.withValues(alpha: 0),
            palette.ink.withValues(alpha: .16),
          ],
          stops: const [.62, 1],
        ).createShader(rect),
    );
    final band = rect.deflate(_outer);
    final inner = band.deflate(_band);
    final light = Paint()..color = palette.paperLight;
    final dark = Paint()..color = palette.ink.withValues(alpha: .85);
    // The band: paper first, then ink cells between alternate 5° lines.
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(band)
        ..addRect(inner),
      light,
    );
    double x(double lon) => camera.latLngToScreenOffset(LatLng(0, lon)).dx;
    double y(double lat) => camera.latLngToScreenOffset(LatLng(lat, 0)).dy;
    for (var lon = -180; lon < 180; lon += 10) {
      final a = x(lon.toDouble()).clamp(band.left, band.right);
      final b = x(lon + 5.0).clamp(band.left, band.right);
      if (b - a < .5) continue;
      canvas
        ..drawRect(Rect.fromLTRB(a, band.top, b, inner.top), dark)
        ..drawRect(Rect.fromLTRB(a, inner.bottom, b, band.bottom), dark);
    }
    for (var lat = -85; lat < 85; lat += 10) {
      final a = y(lat + 5.0).clamp(band.top, band.bottom);
      final b = y(lat.toDouble()).clamp(band.top, band.bottom);
      if (b - a < .5) continue;
      canvas
        ..drawRect(Rect.fromLTRB(band.left, a, inner.left, b), dark)
        ..drawRect(Rect.fromLTRB(inner.right, a, band.right, b), dark);
    }
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = palette.ink
      ..strokeWidth = 1;
    canvas
      ..drawRect(band, line..strokeWidth = 1.4)
      ..drawRect(inner, line..strokeWidth = .8);
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.camera != camera || old.night != night;
}

/// Eight-point compass rose of the paper atlas; north is always up.
class CompassRose extends StatelessWidget {
  const CompassRose({super.key, this.size = 58});
  final double size;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _Rose(night: GeoLook.of(context).night),
      ),
    ),
  );
}

class _Rose extends CustomPainter {
  const _Rose({required this.night});
  final bool night;
  @override
  void paint(Canvas canvas, Size size) {
    final palette = MapPalette(MapAppearance.paper, night: night);
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 7;
    final ink = Paint()..color = palette.ink;
    final paper = Paint()..color = palette.paperLight;
    canvas.drawCircle(
      c,
      r + 5,
      Paint()..color = palette.paperLight.withValues(alpha: .75),
    );
    canvas.drawCircle(
      c,
      r * .62,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = palette.ink.withValues(alpha: .6)
        ..strokeWidth = .8,
    );
    void point(double angle, double length, double width) {
      Offset at(double a, double d) =>
          c + Offset(math.sin(a), -math.cos(a)) * d;
      final tip = at(angle, length);
      final left = at(angle - math.pi / 2, width);
      final right = at(angle + math.pi / 2, width);
      canvas
        ..drawPath(Path()..addPolygon([c, left, tip], true), paper)
        ..drawPath(Path()..addPolygon([c, tip, right], true), ink)
        ..drawPath(
          Path()..addPolygon([left, tip, right, c], true),
          Paint()
            ..style = PaintingStyle.stroke
            ..color = palette.ink
            ..strokeWidth = .6,
        );
    }

    for (var i = 0; i < 4; i++) {
      point(math.pi / 4 + i * math.pi / 2, r * .55, r * .12);
    }
    for (var i = 0; i < 4; i++) {
      point(i * math.pi / 2, r, r * .2);
    }
    final label = TextPainter(
      text: TextSpan(
        text: 'N',
        style: TextStyle(
          color: palette.ink,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          fontFamily: 'Roboto',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, Offset(c.dx - label.width / 2, 0));
  }

  @override
  bool shouldRepaint(_Rose old) => old.night != night;
}

/// A real Web Mercator graticule, projected by the same camera as the countries.
class MapGraticule extends StatelessWidget {
  const MapGraticule({super.key});
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      size: Size.infinite,
      painter: _GraticulePainter(
        MapCamera.of(context),
        night: GeoLook.of(context).night,
      ),
    ),
  );
}

class _GraticulePainter extends CustomPainter {
  const _GraticulePainter(this.camera, {required this.night});
  final MapCamera camera;
  final bool night;
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = night ? const Color(0x1FF0E9D8) : const Color(0x20827C62)
      ..strokeWidth = .7;
    for (var lon = -180; lon <= 180; lon += 15) {
      final x = camera.latLngToScreenOffset(LatLng(0, lon.toDouble())).dx;
      if (x >= 0 && x <= size.width) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), pen);
      }
    }
    for (var lat = -80; lat <= 80; lat += 10) {
      final y = camera.latLngToScreenOffset(LatLng(lat.toDouble(), 0)).dy;
      if (y >= 0 && y <= size.height) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), pen);
      }
    }
  }

  @override
  bool shouldRepaint(_GraticulePainter old) =>
      old.camera != camera || old.night != night;
}
