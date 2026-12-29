import 'package:material_ui/material_ui.dart';

import '../../../app/style/atlas_parts.dart';
import '../../../app/style/geo_look.dart';
import '../../../app/style/style_parts.dart';
import '../../../l10n/l10n.dart';
import '../../home/today.dart' show mapMilestones;
import '../../learning/learning_types.dart';
import '../progress_map.dart';
import '../region_progress.dart';

/// An area as a map sheet: framed map with degrees, its legend, the scale bar
/// of progress and an index of the reviews.
class AtlasRegion extends StatelessWidget {
  const AtlasRegion(this.progress, {super.key});
  final RegionProgress progress;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    final l10n = context.l10n;
    final region = progress.region;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RegionMap(progress),
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                ExcludeSemantics(
                  child: Wrap(
                    spacing: 14,
                    runSpacing: 4,
                    children: [
                      for (final (count, name, state) in progress.legend(l10n))
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 6,
                          children: [
                            CustomPaint(
                              size: const Size(20, 12),
                              painter: _SwatchPainter(state),
                            ),
                            Flexible(
                              child: Text.rich(
                                TextSpan(
                                  text: '$name ',
                                  children: [
                                    TextSpan(
                                      text: '$count',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                CategoryTabs(progress, color: look.ink),
                const SizedBox(height: 14),
                ExcludeSemantics(
                  child: ScaleBar(
                    mapMilestones(
                      l10n,
                      region,
                      value: progress.count(AreaState.qualified),
                      learning: progress.count(AreaState.learning),
                      total: progress.states.length,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  progress.status,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: look.mutedInk),
                ),
                if (progress.started) ...[
                  const SizedBox(height: 14),
                  ReviewHeading(progress),
                  const SizedBox(height: 4),
                  Divider(height: 1, color: look.ink),
                  if (progress.waiting.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(l10n.toReviewNone),
                    ),
                  for (final area in progress.waiting.take(4))
                    DottedRow(
                      name: area.country.name,
                      value: Text(
                        progress.waitingFor(l10n, area),
                        textAlign: TextAlign.end,
                        style: look.italic(16, color: const Color(0xFF2C6A86)),
                      ),
                      onTap: () => progress.openCountry(area.country),
                    ),
                  if (progress.waiting.length > 4)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: progress.openReviews,
                        child: Text(l10n.showAll(progress.waiting.length)),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SwatchPainter extends CustomPainter {
  const _SwatchPainter(this.state);

  /// Null for the review dot.
  final AreaState? state;

  @override
  void paint(Canvas canvas, Size size) {
    const ink = ProgressMapInk.atlas;
    final box = Offset.zero & size;
    if (state == null) {
      canvas.drawCircle(box.center, 5, Paint()..color = ink.due);
      return;
    }
    canvas.drawRect(box, Paint()..color = ink.states[state]!);
    if (state == AreaState.learning) {
      canvas
        ..save()
        ..clipRect(box);
      paintHatching(canvas, box);
      canvas.restore();
    }
    canvas.drawRect(
      box,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = ink.boundary,
    );
  }

  @override
  bool shouldRepaint(_SwatchPainter old) => old.state != state;
}

/// The progress map in its place, also while it is loading.
class RegionMap extends StatelessWidget {
  const RegionMap(this.progress, {super.key});
  final RegionProgress progress;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    image: true,
    label: progress.spoken(context.l10n),
    child: LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        height: ProgressMap.heightFor(progress.region, constraints.maxWidth),
        child: progress.map == null
            ? null
            : ProgressMap(
                catalog: progress.map!.catalog,
                states: progress.states,
                due: progress.due,
                onSelected: progress.openCountry,
              ),
      ),
    ),
  );
}

/// Categories as underlined words.
class CategoryTabs extends StatelessWidget {
  const CategoryTabs(this.progress, {super.key, required this.color});
  final RegionProgress progress;
  final Color color;

  @override
  Widget build(BuildContext context) => UnderlineTabs(
    labels: [
      for (final category in SkillCategory.values)
        categoryLabel(context.l10n, category, progress.region),
    ],
    selected: progress.category.index,
    onSelected: (index) => progress.onCategory(SkillCategory.values[index]),
    color: color,
  );
}

/// „Do powtórki” and, when there are any, the hard ones.
class ReviewHeading extends StatelessWidget {
  const ReviewHeading(this.progress, {super.key, this.size = 20});
  final RegionProgress progress;
  final double size;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    children: [
      Semantics(
        header: true,
        child: Text(
          context.l10n.toReviewTitle,
          style: GeoLook.of(context).title(size),
        ),
      ),
      if (progress.hard > 0)
        TextButton(
          onPressed: progress.openHard,
          child: Text(context.l10n.statusHardCount(progress.hard)),
        ),
    ],
  );
}
