import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../../features/atlas/continent.dart';
import '../../features/atlas/continent_chips.dart';
import '../../l10n/l10n.dart';
import 'geo_look.dart';
import 'style_parts.dart';

/// Map neatline: a thin double frame with black and white bars.
class NeatFrame extends StatelessWidget {
  const NeatFrame({super.key, required this.child});
  final Widget child;

  static const width = 7.0;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _NeatFramePainter(GeoLook.of(context)),
    child: Padding(
      padding: const EdgeInsets.all(width),
      child: ClipRect(child: child),
    ),
  );
}

class _NeatFramePainter extends CustomPainter {
  const _NeatFramePainter(this.look);
  final GeoLook look;

  @override
  void paint(Canvas canvas, Size size) {
    int parts(double length) => math.max(2, (length / 44).round()) ~/ 2 * 2 + 1;
    final columns = parts(size.width), rows = parts(size.height);
    paintNeatline(
      canvas,
      Offset.zero & size,
      look,
      columns: [for (var i = 0; i <= columns; i++) size.width * i / columns],
      rows: [for (var i = 0; i <= rows; i++) size.height * i / rows],
    );
  }

  @override
  bool shouldRepaint(_NeatFramePainter old) => old.look != look;
}

/// Frame around [outer], [NeatFrame.width] thick, whose bars change colour at
/// the given distances from its left and top edge.
void paintNeatline(
  Canvas canvas,
  Rect outer,
  GeoLook look, {
  required List<double> columns,
  required List<double> rows,
}) {
  final ink = Paint()..color = look.ink;
  final inner = outer.deflate(NeatFrame.width);
  const bar = NeatFrame.width - 1.5;
  canvas
    ..save()
    ..clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(outer)
        ..addRect(inner),
    )
    ..drawRect(outer, Paint()..color = look.surface);
  for (var i = 0; i + 1 < columns.length; i += 2) {
    for (final top in [outer.top, outer.bottom - bar]) {
      canvas.drawRect(
        Rect.fromLTRB(
          outer.left + columns[i],
          top,
          outer.left + columns[i + 1],
          top + bar,
        ),
        ink,
      );
    }
  }
  for (var i = 0; i + 1 < rows.length; i += 2) {
    for (final left in [outer.left, outer.right - bar]) {
      canvas.drawRect(
        Rect.fromLTRB(
          left,
          outer.top + rows[i],
          left + bar,
          outer.top + rows[i + 1],
        ),
        ink,
      );
    }
  }
  canvas.restore();
  final line = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1
    ..color = look.ink;
  canvas
    ..drawRect(outer.deflate(.5), line)
    ..drawRect(outer.deflate(bar), line)
    ..drawRect(inner.inflate(.2), line);
}

/// Name and value joined by dots, as in an index or a map legend.
class DottedRow extends StatelessWidget {
  const DottedRow({
    super.key,
    this.symbol,
    required this.name,
    required this.value,
    required this.onTap,
    this.semanticLabel,
  });
  final Widget? symbol;
  final String name;
  final Widget value;
  final VoidCallback onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    onTap: onTap,
    label: semanticLabel,
    excludeSemantics: semanticLabel != null,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 46),
        child: Row(
          children: [
            if (symbol != null) ...[symbol!, const SizedBox(width: 10)],
            Expanded(
              child: CustomPaint(
                painter: _DotsPainter(GeoLook.of(context).outline),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: _onPaper(
                        context,
                        Text(
                          name,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w500),
                        ),
                        const EdgeInsets.only(right: 6),
                      ),
                    ),
                    Flexible(
                      child: _onPaper(
                        context,
                        value,
                        const EdgeInsets.only(left: 6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  /// The dots run behind the words, so that both ends can wrap.
  Widget _onPaper(BuildContext context, Widget child, EdgeInsets padding) =>
      ColoredBox(
        color: GeoLook.of(context).paper,
        child: Padding(padding: padding, child: child),
      );
}

class _DotsPainter extends CustomPainter {
  const _DotsPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var x = 1.0; x < size.width; x += 4.5) {
      canvas.drawCircle(Offset(x, size.height / 2 + 5), .9, paint);
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => old.color != color;
}

/// Legend symbols of the three trainings: route, capital, flag or shield.
class MapSymbol extends StatelessWidget {
  const MapSymbol(this.topic, {super.key, this.shield = false});
  final String topic;
  final bool shield;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(34, 22),
    painter: _MapSymbolPainter(topic, shield, GeoLook.of(context)),
  );
}

class _MapSymbolPainter extends CustomPainter {
  const _MapSymbolPainter(this.topic, this.shield, this.look);
  final String topic;
  final bool shield;
  final GeoLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = look.ink;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = look.ink;
    final accent = Paint()..color = look.accent;
    switch (topic) {
      case 'map':
        canvas.drawRect(
          Offset.zero & size,
          Paint()..color = const Color(0xFFDCE8C8),
        );
        final border = Path()
          ..moveTo(0, 14)
          ..cubicTo(9, 6, 13, 19, 20, 11)
          ..quadraticBezierTo(27, 4, 34, 8);
        canvas
          ..drawPath(
            border,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5
              ..color = look.accent.withValues(alpha: .35),
          )
          ..drawPath(border, line);
      case 'capitals':
        canvas
          ..drawCircle(const Offset(17, 11), 8, line)
          ..drawCircle(const Offset(17, 11), 3.8, fill);
      default:
        if (shield) {
          canvas.drawPath(
            Path()
              ..moveTo(9, 2)
              ..lineTo(25, 2)
              ..lineTo(25, 11)
              ..quadraticBezierTo(24, 18, 17, 21)
              ..quadraticBezierTo(10, 18, 9, 11)
              ..close(),
            accent,
          );
        } else {
          canvas
            ..drawRect(const Rect.fromLTWH(9.5, 1, 1.7, 21), fill)
            ..drawPath(
              Path()
                ..moveTo(12, 2)
                ..lineTo(27, 2)
                ..lineTo(23, 7)
                ..lineTo(27, 12)
                ..lineTo(12, 12)
                ..close(),
              accent,
            );
        }
    }
  }

  @override
  bool shouldRepaint(_MapSymbolPainter old) =>
      old.topic != topic || old.shield != shield || old.look != look;
}

/// Map scale bar that measures the areas qualified, with the medals on it.
class ScaleBar extends StatelessWidget {
  const ScaleBar(this.milestones, {super.key});
  final Milestones milestones;

  @override
  Widget build(BuildContext context) {
    final scaler = drawingScaler(context);
    return CustomPaint(
      size: Size(double.infinity, 20 + scaler.scale(34)),
      painter: _ScaleBarPainter(milestones, GeoLook.of(context), scaler),
    );
  }
}

class _ScaleBarPainter extends CustomPainter {
  const _ScaleBarPainter(this.data, this.look, this.scaler);
  final Milestones data;
  final GeoLook look;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width - 2;
    double at(num value) => 1 + width * value / math.max(1, data.total);
    final top = scaler.scale(17) + 4;
    final bar = Rect.fromLTRB(1, top, 1 + width, top + 10);
    final ink = Paint()..color = look.ink;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = look.ink;
    canvas.drawRect(bar, Paint()..color = look.surface);
    // Two rows of bars, each half as long as the way to the first medal.
    final stops = [0, for (final (step, _) in data.steps) step];
    var dark = true;
    for (var i = 0; i + 1 < stops.length; i++) {
      final half = (stops[i] + stops[i + 1]) / 2;
      for (final (from, to) in [(stops[i], half), (half, stops[i + 1])]) {
        final y = dark ? bar.top : bar.top + 5;
        canvas.drawRect(Rect.fromLTRB(at(from), y, at(to), y + 5), ink);
        dark = !dark;
      }
    }
    canvas.drawRect(bar, line);
    final reached = at(data.value);
    if (data.learning > 0) {
      canvas.drawRect(
        Rect.fromLTRB(
          reached,
          bar.top - 1,
          at(math.min(data.total, data.value + data.learning)),
          bar.bottom + 1,
        ),
        Paint()..color = Color.lerp(look.accent, look.surface, .68)!,
      );
    }
    if (data.value > 0) {
      canvas.drawRect(
        Rect.fromLTRB(1, bar.top - 2, reached, bar.bottom + 2),
        Paint()..color = look.accent,
      );
    }

    final number = TextStyle(
      fontFamily: look.bodyFamily,
      fontFamilyFallback: GeoLook.fontFallback,
      fontSize: 14,
      height: 1.1,
      color: look.ink,
    );
    final value = paintedText(
      '${data.value}',
      look.title(18, color: look.accent),
      scaler: scaler,
    );
    final valueLeft = (reached - value.width / 2).clamp(
      0.0,
      size.width - value.width,
    );
    value.paint(canvas, Offset(valueLeft, bar.top - 4 - value.height));
    final taken = Rect.fromLTWH(valueLeft - 4, 0, value.width + 8, bar.top);
    // From gold back to zero: a label too close to the next one moves left.
    var numberEnd = size.width, nameEnd = size.width;
    for (final (step, name) in [(0, ''), ...data.steps].reversed) {
      final x = at(step);
      if (name.isNotEmpty) {
        canvas.drawLine(
          Offset(x, bar.top - 3),
          Offset(x, bar.bottom + 3),
          line,
        );
        final label = paintedText(name, look.italic(14.5), scaler: scaler);
        final left = math.min(x - label.width / 2, nameEnd - label.width);
        label.paint(canvas, Offset(left, bar.bottom + 4));
        nameEnd = left - 9;
      }
      final text = paintedText('$step', number, scaler: scaler);
      final left = math.max(
        0.0,
        math.min(x - text.width / 2, numberEnd - text.width),
      );
      if (left < taken.right && left + text.width > taken.left) continue;
      text.paint(canvas, Offset(left, bar.top - 5 - text.height));
      numberEnd = left - 6;
    }
    // A little smaller when it would meet the first medal.
    final wide = paintedText(data.caption, look.italic(14.5), scaler: scaler);
    paintedText(
      data.caption,
      look.italic(14.5 * (nameEnd / wide.width).clamp(.8, 1)),
      scaler: scaler,
      maxWidth: nameEnd,
    ).paint(canvas, Offset(0, bar.bottom + 4));
  }

  @override
  bool shouldRepaint(_ScaleBarPainter old) =>
      old.data != data || old.look != look || old.scaler != scaler;
}

/// Page with the thumb index of a school atlas on its right edge. On a low
/// screen or with large letters the areas stay in a row above the page.
class AtlasIndex extends StatelessWidget {
  const AtlasIndex({
    super.key,
    required this.continent,
    required this.onSelected,
    required this.child,
  });
  final Continent continent;
  final ValueChanged<Continent> onSelected;
  final Widget child;

  static const _colors = {
    Continent.europe: Color(0xFFB9D3DD),
    Continent.africa: Color(0xFFE7C46A),
    Continent.asia: Color(0xFFDDA08A),
    Continent.northAmerica: Color(0xFFA9C79A),
    Continent.southAmerica: Color(0xFFC6CF86),
    Continent.oceania: Color(0xFF9CC5D3),
    Continent.poland: Color(0xFFD9A9BE),
    Continent.usa: Color(0xFFB9B4D0),
  };

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final large = MediaQuery.textScalerOf(context).scale(10) > 13;
      if (large || constraints.maxHeight < 440) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ContinentChips(
                continent: continent,
                onSelected: onSelected,
              ),
            ),
            Expanded(child: child),
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: child),
          Semantics(
            container: true,
            label: context.l10n.chooseRegion,
            child: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 42,
                height: math.min(constraints.maxHeight - 16, 620),
                child: _tabs(context),
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _tabs(BuildContext context) {
    final look = GeoLook.of(context);
    final l10n = context.l10n;
    return Column(
      children: [
        for (final area in Continent.values)
          Expanded(
            // Longer names get a taller tab.
            flex: 6 + l10n.regionShort(area.name).length,
            child: Semantics(
              button: true,
              selected: area == continent,
              label: area.label(l10n),
              excludeSemantics: true,
              onTap: () => onSelected(area),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (area == continent) return;
                  HapticFeedback.selectionClick();
                  onSelected(area);
                },
                child: Container(
                  margin: EdgeInsets.only(
                    left: area == continent ? 2 : 9,
                    bottom: 1,
                  ),
                  alignment: Alignment.center,
                  color: area == continent ? look.accent : _colors[area],
                  child: RotatedBox(
                    quarterTurns: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          l10n.regionShort(area.name),
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                fontSize: 15,
                                color: area == continent
                                    ? Colors.white
                                    : look.ink,
                                fontWeight: area == continent
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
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
  }
}
