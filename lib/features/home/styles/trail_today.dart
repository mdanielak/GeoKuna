import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/style/geo_look.dart';
import '../../../app/style/style_parts.dart';
import '../../../app/style/trail_parts.dart';
import '../../../l10n/l10n.dart';
import '../today.dart';

/// Today on a hiking trail: the kuna full width, a signpost instead of
/// buttons and the way to gold as an elevation profile.
class TrailToday extends StatelessWidget {
  const TrailToday(this.data, {super.key});
  final TodayData data;

  /// How far the first board covers the picture.
  static const _overlap = 34.0;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    return Scaffold(
      appBar: todayAppBar(context),
      body: ContourPage(
        child: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: stylePageWidth(context)),
              child: FillingPage(
                children: [
                  const StorageWarning(),
                  StreakRescueCard(continent: data.continent),
                  Expanded(child: _picture(context)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Stack(
                      children: [
                        const Positioned(
                          left: 36,
                          top: 0,
                          bottom: 0,
                          child: SignPost(),
                        ),
                        LargeWords(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TodayActions(
                                data: data,
                                button: (plan, action) => _MainBoard(
                                  plan: plan,
                                  action: action,
                                  onTap: () => data.open(context, action.path),
                                ),
                              ),
                              for (final (index, item)
                                  in data.trainings.indexed)
                                _TrainingBoard(
                                  index: index,
                                  item: item,
                                  onTap: () => data.open(context, item.path),
                                ),
                              const SizedBox(height: 12),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                    child: Material(
                      color: look.surface,
                      shape: RoundedRectangleBorder(side: look.line),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _StreakRow(data: data),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 0, 10, 2),
                            child: MapProgressLink(
                              data,
                              builder: (m) => TrailProfile(m, height: 66),
                            ),
                          ),
                          const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: LevelLine(data),
                          ),
                        ],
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
  }

  Widget _picture(BuildContext context) {
    final overview = data.daily.asData?.value;
    final done =
        overview != null && TodayPlan.of(context, overview).action == null;
    return HorizontalSwipe(
      continent: data.continent,
      onSwipe: data.select,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const SizedBox(height: 230, width: double.infinity),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            bottom: -_overlap,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: Border(
                  top: GeoLook.of(context).line,
                  bottom: GeoLook.of(context).line,
                ),
              ),
              child: RegionPicture(
                continent: data.continent,
                localDay: data.localDay,
                width: MediaQuery.sizeOf(context).width.clamp(180, 720),
                alignment: const Alignment(0, -.45),
              ),
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            top: 12,
            child: Align(
              alignment: Alignment.topLeft,
              child: RegionPlate(data),
            ),
          ),
          // Nothing to start: the message stands where the board would be.
          if (done)
            Positioned(
              left: 14,
              right: 14,
              bottom: 8,
              child: _Notice(plan: TodayPlan.of(context, overview)),
            ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.plan});
  final TodayPlan plan;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    return Material(
      color: look.surface,
      shape: RoundedRectangleBorder(side: look.line),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(plan.headline, style: look.title(24)),
            Text(plan.note),
          ],
        ),
      ),
    );
  }
}

class _MainBoard extends StatelessWidget {
  const _MainBoard({
    required this.plan,
    required this.action,
    required this.onTap,
  });
  final TodayPlan plan;
  final TodayAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    final calm = action.calmIcon != null;
    final color = calm ? look.ink : Colors.white;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: SignBoard(
        onTap: onTap,
        color: calm ? look.surface : look.accent,
        degrees: -1,
        minHeight: 74,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(action.label, style: look.title(29, color: color)),
            const SizedBox(height: 2),
            Text(
              plan.ready ? plan.note : '${plan.headline} · ${plan.note}',
              style: look.title(17, color: color, weight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrainingBoard extends StatelessWidget {
  const _TrainingBoard({
    required this.index,
    required this.item,
    required this.onTap,
  });
  final int index;
  final TrainingItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    final l10n = context.l10n;
    final left = index == 1;
    final progress = item.progress;
    return Padding(
      padding: EdgeInsets.only(
        left: left ? 0 : 16,
        right: left ? 76 : 60,
        bottom: 9,
      ),
      child: SignBoard(
        onTap: onTap,
        toRight: !left,
        degrees: const [.8, -.6, .5][index],
        semanticLabel: l10n.trainingLabel(item.name),
        child: Row(
          children: [
            Blaze(TrailColors.ofTopic(item.topic), size: 24),
            const SizedBox(width: 11),
            Expanded(
              flex: 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(item.name, style: look.title(24)),
              ),
            ),
            if (progress != null)
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    l10n.tokensOf(progress.qualifiedCount, progress.totalCount),
                    style: look.title(19, weight: FontWeight.w600),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StreakRow extends StatelessWidget {
  const _StreakRow({required this.data});
  final TodayData data;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    final l10n = context.l10n;
    void open() => context.push('/learning/${data.continent.name}');
    return Semantics(
      button: true,
      onTap: open,
      label: streakLabel(l10n, data.streak),
      excludeSemantics: true,
      child: InkWell(
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 2),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Text(
                l10n.qualifiedAreas(data.continent.name),
                style: look.title(20),
              ),
              Text(
                l10n.streakLine(l10n.daysCount(data.streak?.current ?? 0)),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
