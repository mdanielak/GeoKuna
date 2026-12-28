import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'catalog.dart';
import 'continent.dart';
import 'map_style.dart';
import 'quiz_map_frame.dart';
import 'region_bounds.dart';
import '../../l10n/l10n.dart';
import '../settings/app_preferences.dart';

// The offline regional map needs one Mercator world, without repeated copies.
class _RegionalMercator extends Epsg3857 {
  const _RegionalMercator();
  @override
  bool get replicatesWorldLongitude => false;
}

const _revealZoomGain = 1.5;

/// log2(1.03): the atlas focus zooms in by about 3%.
const _focusZoomGain = 0.0426;

class CountryMap extends StatefulWidget {
  const CountryMap({
    super.key,
    required this.catalog,
    required this.onSelected,
    this.selectedId,
    this.correctId,
    this.focusId,
    this.revealId,
    this.wrongCountryIds = const {},
    this.targetId,
    this.supportLevel = 'normal',
    this.questionSeed = '',
    this.quizMode = false,
    this.appearance = MapAppearance.relief,
    this.locked = false,
    this.revealBottomInset = 0,
  });
  final Catalog catalog;
  final ValueChanged<String> onSelected;
  final String? selectedId;
  final String? correctId;
  final String? focusId;
  final String? revealId;
  final Set<String> wrongCountryIds;
  final String? targetId;
  final String supportLevel;
  final String questionSeed;
  final bool quizMode;
  final MapAppearance appearance;
  final bool locked;
  final double revealBottomInset;

  @override
  State<CountryMap> createState() => _CountryMapState();
}

class _CountryMapState extends State<CountryMap> {
  final _controller = MapController();
  bool _hasKeyboardFocus = false;
  final LayerHitNotifier<String> _hits = ValueNotifier(null);
  bool _initialQuizFrameApplied = false;
  String? _handledRevealId;

  /// Wrong-answer labels: true while shown, false while fading out. A label
  /// lives ~2 s, so it never hides the map for long; the red fill stays.
  final _labels = <String, bool>{};
  final _labelTimers = <String, Timer>{};
  late Set<String> _insetAreaIds;
  static const _labelVisible = Duration(milliseconds: 1500);
  static const _labelStyle = TextStyle(
    color: Colors.white,
    fontWeight: FontWeight.w700,
    fontSize: 14,
  );
  static const _labelFade = Duration(milliseconds: 400);

  void _showLabels(Iterable<String> ids) {
    for (final id in ids) {
      _labelTimers.remove(id)?.cancel();
      _labels[id] = true;
      _labelTimers[id] = Timer(_labelVisible, () {
        if (!mounted || _labels[id] != true) return;
        setState(() => _labels[id] = false);
        _labelTimers[id] = Timer(_labelFade, () {
          _labelTimers.remove(id);
          if (mounted) setState(() => _labels.remove(id));
        });
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _insetAreaIds = {for (final f in widget.catalog.insetFrames) f.areaId};
    _showLabels(widget.wrongCountryIds);
  }

  LatLngBounds get _bounds => regionBoundsFor(widget.catalog.continent);

  LatLngBounds get _portraitBounds =>
      portraitBoundsFor(widget.catalog.continent);

  Size? _viewport;
  LatLngBounds get _frameBounds =>
      widget.quizMode && _viewport != null && _viewport!.aspectRatio < 1
      ? _portraitBounds
      : _bounds;

  double get _minZoom => 1;

  // A tiny scale difference only; framing never depends on the answer.
  EdgeInsets get _initialPadding => EdgeInsets.all(widget.quizMode ? 16 : 24);

  @override
  void didUpdateWidget(CountryMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.catalog != oldWidget.catalog) {
      _insetAreaIds = {for (final f in widget.catalog.insetFrames) f.areaId};
    }
    for (final removed
        in _labels.keys
            .where((id) => !widget.wrongCountryIds.contains(id))
            .toList()) {
      _labelTimers.remove(removed)?.cancel();
      _labels.remove(removed);
    }
    _showLabels(widget.wrongCountryIds.difference(oldWidget.wrongCountryIds));
    if (widget.catalog.continent != oldWidget.catalog.continent) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _resetView();
      });
    } else if (widget.focusId != oldWidget.focusId && widget.focusId != null) {
      // Centre the chosen country with a barely noticeable zoom (~3%), so
      // its neighbours stay in view.
      final camera = _controller.camera;
      _controller.move(
        widget.catalog.country(widget.focusId!).center,
        (camera.zoom + _focusZoomGain).clamp(_minZoom, 10),
      );
    }
    // Again when the panel changes height, e.g. its fact loaded late.
    final panelResized =
        widget.revealBottomInset != oldWidget.revealBottomInset;
    if (panelResized) _handledRevealId = null;
    if (widget.revealId != null &&
        (widget.revealId != oldWidget.revealId || panelResized)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _revealCountry(widget.revealId!);
      });
    }
  }

  void _applyQuizFrame() {
    final shouldApplyHint =
        widget.quizMode &&
        widget.supportLevel != 'normal' &&
        widget.questionSeed.isNotEmpty &&
        widget.targetId != null &&
        widget.revealId == null &&
        !_initialQuizFrameApplied;
    if (shouldApplyHint) {
      _initialQuizFrameApplied = true;
      final camera = _controller.camera;
      final frame = QuizMapFrame.forTarget(
        continentCenter: camera.center,
        target: widget.catalog.country(widget.targetId!).center,
        continentZoom: camera.zoom,
        viewport: camera.size,
        supportLevel: widget.supportLevel,
        seed: widget.questionSeed,
      );
      _controller.move(frame.center, frame.zoom);
    }
    if (widget.revealId != null) _revealCountry(widget.revealId!);
  }

  void _revealCountry(String id) {
    if (_handledRevealId == id) return;
    _handledRevealId = id;
    final allCountryPoints = widget.catalog.shapes
        .where((shape) => shape.countryId == id)
        .expand((shape) => shape.rings)
        .expand((ring) => ring)
        .toList();
    if (allCountryPoints.isEmpty) {
      _controller.move(widget.catalog.country(id).center, 5);
      return;
    }
    final target = widget.catalog.country(id).center;
    final nearbyPoints = allCountryPoints.where((point) {
      var longitudeDelta = (point.longitude - target.longitude).abs();
      if (longitudeDelta > 180) longitudeDelta = 360 - longitudeDelta;
      return (point.latitude - target.latitude).abs() <= 14 &&
          longitudeDelta <= 20;
    }).toList();
    // Show the answer within its region, not a close-up: at most
    // [_revealZoomGain] above the continent overview.
    final height = _controller.camera.size.height;
    final overviewZoom = CameraFit.bounds(
      bounds: _frameBounds,
      padding: _initialPadding,
    ).fit(_controller.camera).zoom;
    _controller.fitCamera(
      CameraFit.coordinates(
        coordinates: [
          ...nearbyPoints.length >= 3 ? nearbyPoints : allCountryPoints,
          // The guesses too, so the learner sees where they lie.
          for (final wrong in widget.wrongCountryIds)
            widget.catalog.country(wrong).center,
        ],
        // Room for the labels above; at least 40 dp of map stays usable.
        padding: EdgeInsets.fromLTRB(
          72,
          56,
          64,
          24 +
              widget.revealBottomInset.clamp(
                0.0,
                height > 120 ? height - 120 : 0.0,
              ),
        ),
        maxZoom: overviewZoom + _revealZoomGain,
        minZoom: _minZoom,
      ),
    );
  }

  void _selectMarker(Country country) {
    if (widget.locked) return;
    final camera = _controller.camera;
    final position = camera.latLngToScreenOffset(country.center);
    final overlaps = widget.catalog.countries.any(
      (other) =>
          other.small &&
          other.id != country.id &&
          (camera.latLngToScreenOffset(other.center) - position).distance < 48,
    );
    if (overlaps && camera.zoom < 10) {
      _zoomArea(country);
      return;
    }
    _select(country.id);
  }

  MapPalette get _palette => MapPalette(widget.appearance);

  Color _color(String id) {
    final palette = _palette;
    if (id == widget.correctId) return palette.correct;
    if (widget.wrongCountryIds.contains(id)) return palette.wrong;
    if (id == widget.selectedId) {
      return widget.correctId == null ? palette.selected : palette.wrong;
    }
    // Relief tiles show sea under the moved insets: they need a fill.
    return widget.appearance == MapAppearance.relief &&
            !_insetAreaIds.contains(id)
        ? Colors.transparent
        : widget.appearance == MapAppearance.relief
        ? _palette.insetLand
        : _palette.fills[countryColoring(
            widget.catalog,
            _palette.fills.length,
          )[id]!];
  }

  void _select(String id) {
    if (!widget.locked) widget.onSelected(id);
  }

  void _pan(double latitude, double longitude) {
    final camera = _controller.camera;
    final step = 12 / camera.zoom;
    _controller.move(
      LatLng(
        (camera.center.latitude + latitude * step).clamp(-80, 80),
        camera.center.longitude + longitude * step,
      ),
      camera.zoom,
    );
  }

  void _zoom(double amount) => _controller.move(
    _controller.camera.center,
    (_controller.camera.zoom + amount).clamp(_minZoom, 10),
  );

  void _zoomArea(Country country) => _controller.move(
    country.center,
    (_controller.camera.zoom + 2).clamp(_minZoom, 10),
  );

  String _areaLabel(Country country) {
    if (!widget.quizMode) return country.name;
    final l10n = context.l10n;
    final bounds = _bounds;
    final x =
        100 *
        (country.center.longitude - bounds.west) /
        (bounds.east - bounds.west);
    final y =
        100 *
        (bounds.north - country.center.latitude) /
        (bounds.north - bounds.south);
    final kind = country.small
        ? widget.catalog.continent.smallAreaMarkerLabel(l10n)
        : l10n.areaOnMap(widget.catalog.continent.name);
    return l10n.mapAreaPosition(kind, x.round(), y.round());
  }

  void _resetView() => _controller.fitCamera(
    CameraFit.bounds(bounds: _frameBounds, padding: _initialPadding),
  );

  @override
  void dispose() {
    for (final timer in _labelTimers.values) {
      timer.cancel();
    }
    _labelTimers.clear();
    _hits.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.arrowUp): () => _pan(1, 0),
      const SingleActivator(LogicalKeyboardKey.arrowDown): () => _pan(-1, 0),
      const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _pan(0, -1),
      const SingleActivator(LogicalKeyboardKey.arrowRight): () => _pan(0, 1),
      const SingleActivator(LogicalKeyboardKey.add): () => _zoom(1),
      const SingleActivator(LogicalKeyboardKey.equal): () => _zoom(1),
      const SingleActivator(LogicalKeyboardKey.equal, shift: true): () =>
          _zoom(1),
      const SingleActivator(LogicalKeyboardKey.numpadAdd): () => _zoom(1),
      const SingleActivator(LogicalKeyboardKey.minus): () => _zoom(-1),
      const SingleActivator(LogicalKeyboardKey.numpadSubtract): () => _zoom(-1),
      const SingleActivator(LogicalKeyboardKey.digit0): _resetView,
      const SingleActivator(LogicalKeyboardKey.numpad0): _resetView,
    },
    child: Focus(
      onFocusChange: (focused) {
        if (_hasKeyboardFocus != focused) {
          setState(() => _hasKeyboardFocus = focused);
        }
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: _hasKeyboardFocus
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 3,
                )
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            focusable: true,
            label: context.l10n.mapLabel,
            hint: context.l10n.mapHint,
            customSemanticsActions: {
              CustomSemanticsAction(label: context.l10n.panNorth): () =>
                  _pan(1, 0),
              CustomSemanticsAction(label: context.l10n.panSouth): () =>
                  _pan(-1, 0),
              CustomSemanticsAction(label: context.l10n.panWest): () =>
                  _pan(0, -1),
              CustomSemanticsAction(label: context.l10n.panEast): () =>
                  _pan(0, 1),
            },
            child: Stack(
              children: [
                Positioned.fill(
                  child: MapSurface(appearance: widget.appearance),
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    _viewport = constraints.biggest;
                    return _map();
                  },
                ),
                if (widget.appearance == MapAppearance.paper)
                  const Positioned(left: 12, top: 12, child: CompassRose()),
                Positioned(
                  right: 8,
                  // In a quiz the top and bottom belong to the question and
                  // the feedback panel; keep the controls mid-height, above
                  // the panel once the answer is shown.
                  top: widget.quizMode ? 0 : 8,
                  bottom: !widget.quizMode
                      ? null
                      : widget.correctId != null
                      ? widget.revealBottomInset
                      : 0,
                  // Shrinks when large text leaves little map above the panel.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _control(
                          Icons.add,
                          context.l10n.zoomIn,
                          () => _zoom(1),
                        ),
                        _control(
                          Icons.remove,
                          context.l10n.zoomOut,
                          () => _zoom(-1),
                        ),
                        _control(
                          Icons.fit_screen,
                          context.l10n.zoomReset,
                          _resetView,
                        ),
                      ],
                    ),
                  ),
                ),
                if (!widget.quizMode)
                  Positioned(
                    left: 10,
                    bottom: 8,
                    child: IgnorePointer(
                      child: Text(
                        context.l10n.mapFootnote(
                          widget.catalog.countries.length,
                          widget.catalog.continent.name,
                        ),
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _map() => FlutterMap(
    mapController: _controller,
    options: MapOptions(
      crs: const _RegionalMercator(),
      initialCameraFit: CameraFit.bounds(
        bounds: _frameBounds,
        padding: _initialPadding,
      ),
      minZoom: _minZoom,
      maxZoom: 10,
      backgroundColor: Colors.transparent,
      // initialCameraFit is applied after onMapReady; frame the
      // question once the continent fit is in place.
      onMapReady: () => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applyQuizFrame();
      }),
      interactionOptions: const InteractionOptions(
        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
      ),
    ),
    children: [
      if (widget.appearance == MapAppearance.relief)
        IgnorePointer(
          child: ExcludeSemantics(
            child: TileLayer(
              urlTemplate: reliefTileTemplate(widget.catalog.continent),
              tileProvider: AssetTileProvider(),
              minNativeZoom: 2,
              // Sharper ETOPO hillshade tiles exist for the subdivision maps
              // (tools/data_pipeline/build_relief_hd.py).
              maxNativeZoom: switch (widget.catalog.continent) {
                Continent.poland => 8,
                Continent.usa => 7,
                _ => 6,
              },
              tileBounds: _bounds,
            ),
          ),
        ),
      // Tiles overhang the window; outside it the map is plain sea again.
      if (widget.appearance == MapAppearance.relief)
        IgnorePointer(
          child: PolygonLayer(
            polygons: [
              for (final band in _outsideWindow())
                Polygon(
                  points: band,
                  color: _palette.ocean,
                  borderStrokeWidth: 0,
                ),
            ],
          ),
        ),
      if (widget.appearance == MapAppearance.paper) const MapGraticule(),
      ..._coastRingLayers([
        ...widget.catalog.context,
        for (final shape in widget.catalog.shapes)
          if (!_insetAreaIds.contains(shape.countryId)) shape.rings,
      ]),
      if (widget.catalog.context.isNotEmpty)
        IgnorePointer(
          child: PolygonLayer(
            polygons: [
              for (final polygon in widget.catalog.context)
                Polygon(
                  points: polygon.first,
                  holePointsList: polygon.skip(1).toList(),
                  color: _palette.contextLand,
                  borderColor: _palette.boundary.withValues(alpha: .35),
                  borderStrokeWidth: .6,
                ),
            ],
          ),
        ),
      if (widget.catalog.insetFrames.isNotEmpty) _insetFillLayer(),
      if (widget.catalog.insetFrames.isNotEmpty)
        ..._coastRingLayers([
          for (final shape in widget.catalog.shapes)
            if (_insetAreaIds.contains(shape.countryId)) shape.rings,
        ]),
      GestureDetector(
        excludeFromSemantics: true,
        onTap: () {
          final hits = _hits.value?.hitValues;
          if (hits != null && hits.isNotEmpty) {
            _select(hits.first);
          }
        },
        child: PolygonLayer<String>(
          hitNotifier: _hits,
          polygons: [
            for (final frame in widget.catalog.insetFrames)
              Polygon<String>(
                points: [
                  frame.bounds.northWest,
                  frame.bounds.northEast,
                  frame.bounds.southEast,
                  frame.bounds.southWest,
                ],
                hitValue: frame.areaId,
                color: Colors.transparent,
                borderStrokeWidth: 0,
              ),
            for (final shape in widget.catalog.shapes)
              Polygon<String>(
                points: shape.rings.first,
                holePointsList: shape.rings.skip(1).toList(),
                hitValue: shape.countryId,
                color: _color(shape.countryId),
                borderColor: _palette.boundary,
                borderStrokeWidth: _palette.boundaryWidth,
              ),
          ],
        ),
      ),
      IgnorePointer(child: PolygonLayer(polygons: _edgeFade())),
      if (widget.catalog.insetFrames.isNotEmpty) ...[
        _insetBorderLayer(),
        _insetLabels(),
      ],
      if (widget.appearance == MapAppearance.paper) const PaperAtlasFrame(),
      MarkerLayer(
        markers: [
          for (final country in widget.catalog.countries.where((c) => c.small))
            Marker(
              point: country.center,
              width: 48,
              height: 48,
              child: GestureDetector(
                key: ValueKey('country-marker-${country.id}'),
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: () => _selectMarker(country),
                child: Container(
                  // A small dot inside a 48 dp touch target, so microstates
                  // do not hide their larger neighbours.
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _color(country.id) == Colors.transparent
                        ? _palette.markerFill
                        : _color(country.id),
                    shape: BoxShape.circle,
                    border: Border.all(color: _palette.markerBorder, width: 2),
                  ),
                ),
              ),
            ),
        ],
      ),
      MarkerLayer(
        markers: [
          for (final country in widget.catalog.countries)
            Marker(
              key: ValueKey('map-area-${country.id}'),
              point: country.center,
              width: 48,
              height: 48,
              child: _MapAreaTarget(
                label: _areaLabel(country),
                onZoom: () => _zoomArea(country),
                onConfirm: widget.locked ? null : () => _select(country.id),
              ),
            ),
        ],
      ),
      Builder(
        builder: (context) {
          // Once the answer is shown, it and the guesses stay labelled.
          final revealed = widget.revealId != null;
          final labelled = revealed
              ? [
                  for (final id in {
                    widget.revealId!,
                    ...widget.wrongCountryIds,
                  })
                    widget.catalog.country(id),
                ]
              : widget.catalog.countries
                    .where((country) => _labels.containsKey(country.id))
                    .toList();
          final points = revealed
              ? _revealLabelPoints(
                  MapCamera.of(context),
                  labelled,
                  DefaultTextStyle.of(context).style.merge(_labelStyle),
                  MediaQuery.textScalerOf(context),
                )
              : _labelPoints(MapCamera.of(context), labelled);
          return MarkerLayer(
            markers: [
              for (final country in labelled)
                if (points[country.id] case final point?)
                  Marker(
                    point: point,
                    width: revealed ? 190 : 150,
                    height: revealed ? 96 : 48,
                    child: IgnorePointer(
                      child: AnimatedOpacity(
                        opacity: revealed || _labels[country.id] == true
                            ? 1
                            : 0,
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : _labelFade,
                        child: Semantics(
                          container: true,
                          // After the reveal the answer panel announces it.
                          liveRegion: !revealed,
                          excludeSemantics: true,
                          label: country.id == widget.revealId
                              ? context.l10n.mapCorrectAnswer(country.name)
                              : context.l10n.mapWrongAnswer(country.name),
                          child: Align(
                            alignment: revealed
                                ? Alignment.center
                                : Alignment.topCenter,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: country.id == widget.revealId
                                    ? _palette.correctLabel
                                    : _palette.wrongLabel,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: _palette.labelShadow,
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (revealed) ...[
                                      Icon(
                                        country.id == widget.revealId
                                            ? Icons.check
                                            : Icons.close,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 4),
                                    ],
                                    Flexible(
                                      child: Text(
                                        country.name,
                                        maxLines: 2,
                                        textAlign: TextAlign.center,
                                        overflow: TextOverflow.ellipsis,
                                        style: _labelStyle,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    ],
  );

  /// Places wrong-answer labels on screen: clamped inside the map with room
  /// for the zoom controls, and pushed apart when two would overlap.
  Map<String, LatLng> _labelPoints(MapCamera camera, List<Country> countries) {
    const halfWidth = 75.0, halfHeight = 24.0, margin = 8.0, step = 44.0;
    final size = camera.size;
    final right = size.width - halfWidth - margin - 64;
    final left = halfWidth + margin;
    final top = halfHeight + margin, bottom = size.height - halfHeight - margin;
    if (right <= left || bottom <= top) {
      return {for (final c in countries) c.id: c.center};
    }
    final placed = <Offset>[];
    final result = <String, LatLng>{};
    for (final country in countries) {
      final raw = camera.latLngToScreenOffset(country.center);
      var offset = Offset(raw.dx.clamp(left, right), raw.dy.clamp(top, bottom));
      for (var tries = 0; tries < 6; tries++) {
        final clash = placed.any(
          (p) =>
              (p.dx - offset.dx).abs() < 2 * halfWidth &&
              (p.dy - offset.dy).abs() < step,
        );
        if (!clash) break;
        final down = offset.dy + step;
        offset = Offset(offset.dx, down <= bottom ? down : offset.dy - step);
      }
      placed.add(offset);
      result[country.id] = offset == raw
          ? country.center
          : camera.screenOffsetToLatLng(offset);
    }
    return result;
  }

  /// Labels after the reveal, the answer first: beside their country, clear of
  /// each other, of the labelled countries, the controls and the answer panel.
  /// A guess without a free spot gets no label: it is red and in the panel.
  Map<String, LatLng> _revealLabelPoints(
    MapCamera camera,
    List<Country> countries,
    TextStyle style,
    TextScaler scaler,
  ) {
    const margin = 8.0, controls = 56.0;
    final centers = {
      for (final c in countries) c: camera.latLngToScreenOffset(c.center),
    };
    // East to west, so neighbours get labels on their outer sides.
    final guesses = countries.skip(1).toList()
      ..sort((a, b) => centers[b]!.dx.compareTo(centers[a]!.dx));
    final visible =
        Offset.zero &
        Size(
          camera.size.width,
          math.max(0, camera.size.height - widget.revealBottomInset),
        );
    final placed = <Rect>[];
    final result = <String, LatLng>{};
    for (final country in [countries.first, ...guesses]) {
      // Panned away: a label held at the edge would name the wrong country.
      if (!visible.contains(centers[country]!)) continue;
      final text = TextPainter(
        text: TextSpan(text: country.name, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 2,
      )..layout(maxWidth: 144);
      // Icon, padding and border around the name; at most the marker's 190.
      final width = text.width + 46;
      final height = text.height + 16;
      text.dispose();
      final area = Rect.fromLTRB(
        margin + width / 2,
        margin + height / 2,
        camera.size.width - margin - controls - width / 2,
        camera.size.height - widget.revealBottomInset - margin - height / 2,
      );
      if (area.width <= 0 || area.height <= 0) {
        continue;
      }
      final side = width / 2 + 14;
      Rect at(Offset shift) {
        final p = centers[country]! + shift;
        return Rect.fromCenter(
          center: Offset(
            p.dx.clamp(area.left, area.right),
            p.dy.clamp(area.top, area.bottom),
          ),
          width: width,
          height: height,
        );
      }

      final candidates = [
        for (final far in const [0.0, 40.0]) ...[
          at(Offset(0, -32 - far)),
          at(Offset(0, 32 + far)),
          at(Offset(side + far, 0)),
          at(Offset(-side - far, 0)),
          at(Offset(side, -20 - far)),
          at(Offset(-side, -20 - far)),
          at(Offset(side, 20 + far)),
          at(Offset(-side, 20 + far)),
        ],
      ];
      final box = candidates
          .where(
            (b) => !placed.any(b.overlaps) && !centers.values.any(b.contains),
          )
          .firstOrNull;
      if (box == null) continue;
      placed.add(box);
      result[country.id] = camera.screenOffsetToLatLng(box.center);
    }
    return result;
  }

  List<Widget> _coastRingLayers(Iterable<List<List<LatLng>>> polygons) => [
    for (final (width, color) in _palette.coastRings)
      IgnorePointer(
        child: PolygonLayer(
          polygons: [
            for (final rings in polygons)
              Polygon(
                points: rings.first,
                color: Colors.transparent,
                borderColor: color,
                borderStrokeWidth: width,
              ),
          ],
        ),
      ),
  ];

  /// Ocean background fills for moved insets (Alaska, Hawaii).
  Widget _insetFillLayer() => IgnorePointer(
    child: PolygonLayer(
      polygons: [
        for (final frame in widget.catalog.insetFrames)
          Polygon(
            points: [
              frame.bounds.northWest,
              frame.bounds.northEast,
              frame.bounds.southEast,
              frame.bounds.southWest,
            ],
            color: _palette.ocean,
            borderStrokeWidth: 0,
          ),
      ],
    ),
  );

  /// Frame borders drawn above edge fade so inset edges stay crisp.
  Widget _insetBorderLayer() => IgnorePointer(
    child: PolygonLayer(
      polygons: [
        for (final frame in widget.catalog.insetFrames)
          Polygon(
            points: [
              frame.bounds.northWest,
              frame.bounds.northEast,
              frame.bounds.southEast,
              frame.bounds.southWest,
            ],
            color: Colors.transparent,
            borderColor: _palette.boundary.withValues(alpha: .7),
            borderStrokeWidth: 1.2,
          ),
      ],
    ),
  );

  /// Scale labels inside inset boxes. Quiz mode hides area names (no spoilers)
  /// and omits the label entirely when the box is too narrow to fit cleanly.
  Widget _insetLabels() => IgnorePointer(
    child: Builder(
      builder: (context) {
        final camera = MapCamera.of(context);
        final markers = <Marker>[];
        for (final frame in widget.catalog.insetFrames) {
          final nw = camera.latLngToScreenOffset(frame.bounds.northWest);
          final se = camera.latLngToScreenOffset(frame.bounds.southEast);
          final boxWidth = (se.dx - nw.dx).abs();
          final boxHeight = (se.dy - nw.dy).abs();
          if (boxHeight < 14) continue;
          final scale = context.l10n.otherScale;
          final text = widget.quizMode
              ? (boxWidth >= 46 ? scale : null)
              : '${widget.catalog.country(frame.areaId).name} — $scale';
          if (text == null) continue;
          markers.add(
            Marker(
              point: frame.bounds.northWest,
              width: boxWidth.clamp(1.0, 220.0),
              height: 16,
              alignment: Alignment.bottomRight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    text,
                    style: TextStyle(fontSize: 10, color: _palette.boundary),
                  ),
                ),
              ),
            ),
          );
        }
        return MarkerLayer(markers: markers);
      },
    ),
  );

  /// Sea around the data window, up to the edge of the world. Boxes stay
  /// under 180° wide: flutter_map unwraps wider ones as antimeridian-crossing.
  List<List<LatLng>> _outsideWindow() {
    final b = _bounds;
    final boxes = <List<LatLng>>[];
    void box(double s, double w, double n, double e) {
      for (var west = w; west < e; west += 60) {
        // Half a degree of overlap hides anti-aliasing seams.
        final east = west + 60 < e ? west + 60.5 : e;
        boxes.add([
          LatLng(n, west),
          LatLng(n, east),
          LatLng(s, east),
          LatLng(s, west),
        ]);
      }
    }

    box(b.north, -180, 85, 180);
    box(-85, -180, b.south, 180);
    box(b.south, -180, b.north, b.west);
    box(b.south, b.east, b.north, 180);
    return boxes;
  }

  /// Soft edge of the data window: stacked translucent sea bands so land cut
  /// by the window fades into the sea instead of ending in a straight line.
  List<Polygon> _edgeFade() {
    final b = _bounds;
    final latStep = (b.north - b.south) * .012;
    final lngStep = (b.east - b.west) * .01;
    final sea = _palette.ocean.withValues(alpha: .3);
    LatLng at(double lat, double lng) =>
        LatLng(lat.clamp(-90, 90), lng.clamp(-180, 180));
    List<LatLng> rect(double inset) => [
      at(b.north - inset * latStep, b.west + inset * lngStep),
      at(b.north - inset * latStep, b.east - inset * lngStep),
      at(b.south + inset * latStep, b.east - inset * lngStep),
      at(b.south + inset * latStep, b.west + inset * lngStep),
    ];
    return [
      for (var band = 1; band <= 4; band++)
        Polygon(
          points: rect(-.5),
          holePointsList: [rect(band.toDouble())],
          color: sea,
          borderStrokeWidth: 0,
        ),
    ];
  }

  Widget _control(IconData icon, String tooltip, VoidCallback action) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: IconButton.filledTonal(
          onPressed: action,
          tooltip: tooltip,
          icon: Icon(icon),
        ),
      );
}

/// A spatial focus target sharing the original map location. Pointer taps
/// pass through to the polygon or the small-area marker below it.
class _MapAreaTarget extends StatefulWidget {
  const _MapAreaTarget({
    required this.label,
    required this.onZoom,
    required this.onConfirm,
  });

  final String label;
  final VoidCallback onZoom;
  final VoidCallback? onConfirm;

  @override
  State<_MapAreaTarget> createState() => _MapAreaTargetState();
}

class _MapAreaTargetState extends State<_MapAreaTarget> {
  bool _keyboardFocus = false;
  bool _accessibilityFocus = false;

  @override
  Widget build(BuildContext context) {
    final confirm = widget.onConfirm;
    final focused = _keyboardFocus || _accessibilityFocus;
    return Semantics(
      container: true,
      label: widget.label,
      focusable: true,
      focused: _keyboardFocus,
      button: confirm != null,
      onTap: confirm,
      onTapHint: confirm != null ? context.l10n.confirmPoint : null,
      onDidGainAccessibilityFocus: () =>
          setState(() => _accessibilityFocus = true),
      onDidLoseAccessibilityFocus: () =>
          setState(() => _accessibilityFocus = false),
      customSemanticsActions: {
        CustomSemanticsAction(label: context.l10n.zoomToArea): widget.onZoom,
      },
      child: IgnorePointer(
        child: CallbackShortcuts(
          bindings: {
            if (confirm != null) ...{
              const SingleActivator(
                LogicalKeyboardKey.enter,
                includeRepeats: false,
              ): confirm,
              const SingleActivator(
                LogicalKeyboardKey.space,
                includeRepeats: false,
              ): confirm,
            },
            const SingleActivator(LogicalKeyboardKey.keyZ): widget.onZoom,
          },
          child: Focus(
            includeSemantics: false,
            onFocusChange: (focused) =>
                setState(() => _keyboardFocus = focused),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: focused
                    ? Border.all(
                        color: Theme.of(context).colorScheme.primary,
                        width: 3,
                      )
                    : null,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}
