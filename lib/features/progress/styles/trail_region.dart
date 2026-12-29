import 'package:material_ui/material_ui.dart';

import '../../../app/style/geo_look.dart';
import '../../../app/style/trail_parts.dart';
import '../../../l10n/l10n.dart';
import '../../atlas/continent.dart';
import '../../home/today.dart' show mapMilestones;
import '../../learning/learning_types.dart';
import '../area_symbol.dart';
import '../progress_map.dart';
import '../region_progress.dart';
import 'atlas_region.dart' show RegionMap, ReviewHeading;

/// An area as a hiking map: contour lines, trail marks for the categories and
/// the reviews, and the way to gold as an elevation profile.
class TrailRegion extends StatelessWidget {
  const TrailRegion(this.progress, {super.key});
  final RegionProgress progress;

  static Color _mark(SkillCategory category) =>
      TrailColors.ofTopic(category.name);

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    final l10n = context.l10n;
    final region = progress.region;
    final board = RoundedRectangleBorder(side: look.line);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border(top: look.line, bottom: look.line),
          ),
          child: RegionMap(progress),
        ),
        ExcludeSemantics(
          child: Container(
            decoration: BoxDecoration(
              color: look.surface,
              border: Border(bottom: look.line),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 10,
              runSpacing: 6,
              children: [
                for (final (count, name, state) in progress.legend(l10n))
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 5,
                    children: [
                      if (state == null)
                        const Blaze(TrailColors.red, size: 16)
                      else
                        Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: ProgressMapInk.trail.states[state],
                            border: Border.all(color: look.ink, width: 1.2),
                          ),
                        ),
                      Flexible(
                        child: Text(
                          name,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      Text('$count', style: look.title(18)),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            spacing: 7,
            children: [
              for (final category in SkillCategory.values)
                Semantics(
                  button: true,
                  selected: category == progress.category,
                  child: Material(
                    color: look.surface,
                    shape: RoundedRectangleBorder(
                      side: BorderSide(
                        color: look.ink,
                        width: category == progress.category ? 3 : 1.2,
                      ),
                    ),
                    child: InkWell(
                      onTap: () => progress.onCategory(category),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(horizontal: 11),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 7,
                          children: [
                            Blaze(_mark(category), size: 18),
                            Text(
                              categoryLabel(l10n, category, region),
                              style: look.title(19),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                color: look.surface,
                shape: board,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.qualifiedAreas(region.name),
                        style: look.title(20),
                      ),
                      ExcludeSemantics(
                        child: TrailProfile(
                          mapMilestones(
                            l10n,
                            region,
                            value: progress.count(AreaState.qualified),
                            learning: progress.count(AreaState.learning),
                            total: progress.states.length,
                          ),
                          height: 74,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        progress.status,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              if (progress.started) ...[
                const SizedBox(height: 12),
                Material(
                  color: look.surface,
                  shape: board,
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 9, 12, 6),
                        child: ReviewHeading(progress, size: 22),
                      ),
                      if (progress.waiting.isEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                          child: Text(l10n.toReviewNone),
                        ),
                      for (final area in progress.waiting.take(4))
                        _ReviewRow(progress: progress, area: area),
                      if (progress.waiting.length > 4) ...[
                        const Divider(height: 1),
                        TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          onPressed: progress.openReviews,
                          child: Text(l10n.showAll(progress.waiting.length)),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.progress, required this.area});
  final RegionProgress progress;
  final WaitingArea area;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => progress.openCountry(area.country),
    child: Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(vertical: 6),
      margin: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFB9C1B4))),
      ),
      child: Row(
        spacing: 8,
        children: [
          AreaSymbol(
            progress.map?.flags[area.country.id],
            framed: progress.region != Continent.poland,
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(area.country.name, style: GeoLook.of(context).title(21)),
                Text(
                  progress.waitingFor(context.l10n, area),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          for (final category in area.categories)
            Blaze(TrailRegion._mark(category), size: 18),
        ],
      ),
    ),
  );
}
