import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/style/app_style.dart';
import '../../app/style/geo_look.dart';
import '../../app/theme.dart';
import '../../l10n/l10n.dart';
import '../atlas/continent.dart';
import '../atlas/continent_chips.dart';
import '../learning/session_repository.dart';
import '../learning/token_icon.dart';
import '../settings/app_preferences.dart';
import '../settings/difficulty_sheet.dart';
import 'seasonal_art.dart';
import 'styles/atlas_today.dart';
import 'styles/postcard_today.dart';
import 'styles/trail_today.dart';
import 'today.dart';

/// Today. The classic style is drawn here: continent chips, a full-height portrait region banner with
/// the day's call to start, map progress and streak, the region's difficulty
/// row and three illustrated training tiles anchored above the bottom bar.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = GeoLook.of(context).style;
    if (style != AppStyle.classic) {
      final data = TodayData.watch(context, ref);
      return switch (style) {
        AppStyle.trail => TrailToday(data),
        AppStyle.postcard => PostcardToday(data),
        _ => AtlasToday(data),
      };
    }
    final continent = ref.watch(selectedContinentProvider);
    final localDay = ref.watch(localDayProvider);
    final daily = ref.watch(dailyOverviewProvider);
    final overview = daily.asData?.value;
    final streakRescue = ref.watch(streakProvider).asData?.value.rescue != null;

    return Scaffold(
      appBar: todayAppBar(context),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final side = constraints.maxWidth >= 600 ? 32.0 : 18.0;
            final maxContentWidth = math.min(constraints.maxWidth, 720.0);
            final innerWidth = (maxContentWidth - 2 * side).clamp(180.0, 680.0);
            final textScale = MediaQuery.textScalerOf(context).scale(1.0);
            final landscape =
                constraints.maxWidth > constraints.maxHeight &&
                constraints.maxHeight < 520;
            final maxTile = landscape ? 72.0 : 146.0;
            final compact =
                constraints.maxHeight < 560 || textScale > 1.25 || streakRescue;
            final compactBannerHeight = landscape
                ? 104.0
                : (innerWidth * 0.85).clamp(210.0, 320.0);

            Widget buildExpedition({required bool expandBanner}) {
              final content = daily.when(
                loading: () => const TodayCardShell(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
                error: (_, _) => LoadFailed(ref: ref),
                data: (data) => _Expedition(
                  continent: continent,
                  overview: data,
                  localDay: localDay,
                  expandBanner: expandBanner,
                  landscape: landscape,
                  bannerHeight: compactBannerHeight,
                  bannerWidth: innerWidth,
                ),
              );
              if (!expandBanner) return content;
              return Expanded(
                child: daily.hasValue
                    ? content
                    : Align(alignment: Alignment.topCenter, child: content),
              );
            }

            final pageColumn = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ContinentChips(continent: continent),
                const SizedBox(height: 8),
                const StorageWarning(),
                StreakRescueCard(continent: continent),
                buildExpedition(expandBanner: !compact),
                const SizedBox(height: 4),
                _TrainingRow(maxTile: maxTile),
                const SizedBox(height: 2),
                _LevelRow(
                  continent: continent,
                  activeSession: overview?.activeSession != null,
                ),
              ],
            );

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: SingleChildScrollView(
                  child: compact
                      ? Padding(
                          padding: EdgeInsets.fromLTRB(side, 2, side, 6),
                          child: pageColumn,
                        )
                      : SizedBox(
                          height: constraints.maxHeight,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(side, 2, side, 6),
                            child: pageColumn,
                          ),
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The calm paper pill on the Today banner once the plan is done.
class _SecondaryStart extends StatelessWidget {
  const _SecondaryStart({
    required this.icon,
    required this.label,
    required this.onPressed,
  });
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.tonalIcon(
    style: FilledButton.styleFrom(
      backgroundColor: GeoTheme.paper.withValues(alpha: .94),
      minimumSize: const Size.fromHeight(48),
      shape: const StadiumBorder(),
    ),
    onPressed: onPressed,
    icon: Icon(icon),
    label: Text(label),
  );
}

/// „Gotowy na wyprawę?”: the day's plan in one line and the main button.
class _Expedition extends ConsumerWidget {
  const _Expedition({
    required this.continent,
    required this.overview,
    required this.localDay,
    required this.expandBanner,
    required this.landscape,
    required this.bannerHeight,
    required this.bannerWidth,
  });
  final Continent continent;
  final MemoryOverview overview;
  final DateTime localDay;
  final bool expandBanner;
  final bool landscape;
  final double bannerHeight;
  final double bannerWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final plan = TodayPlan.of(context, overview);
    final action = plan.action;
    final banner = _Banner(
      continent: continent,
      localDay: localDay,
      headline: plan.headline,
      subtitle: '${continent.label(l10n)} · ${plan.note}',
      landscape: landscape,
      expandImage: expandBanner,
      height: bannerHeight,
      width: bannerWidth,
      onSwipe: (area) =>
          ref.read(selectedContinentProvider.notifier).select(area),
      action: action == null
          ? null
          : action.calmIcon == null
          ? _StartButton(
              label: action.label,
              onPressed: () => openAndRefresh(context, ref, action.path),
            )
          : _SecondaryStart(
              icon: action.calmIcon!,
              label: action.label,
              onPressed: () => openAndRefresh(context, ref, action.path),
            ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (expandBanner) Expanded(child: banner) else banner,
        _MapBadge(continent: continent),
        if (plan.canSkipPlacement)
          Align(
            child: TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => openAndRefresh(context, ref, '/daily'),
              child: Text(l10n.skipPlacement, textAlign: TextAlign.center),
            ),
          ),
        if (plan.otherDue > 0) ...[
          const SizedBox(height: 6),
          Text(
            l10n.otherLevelsDue(plan.otherDue),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

/// The daily portrait carries the action in portrait mode. In landscape,
/// a thumbnail leaves the action free to wrap alongside it.
class _Banner extends StatelessWidget {
  const _Banner({
    required this.continent,
    required this.localDay,
    required this.headline,
    required this.subtitle,
    required this.landscape,
    required this.expandImage,
    required this.height,
    required this.width,
    required this.onSwipe,
    this.action,
  });
  final Continent continent;
  final DateTime localDay;
  final String headline, subtitle;
  final bool landscape;
  final bool expandImage;
  final double height, width;
  final ValueChanged<Continent> onSwipe;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final artWidth = landscape ? height : width;
    // Tall portrait frames show the full illustration from sky to meadow;
    // compact frames keep the kuna's face clear of the bottom CTA.
    final alignment = Alignment(0, landscape ? -.32 : -.14);
    final imageCard = ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Stack(
        fit: StackFit.expand,
        children: [
          RegionPicture(
            continent: continent,
            localDay: localDay,
            width: artWidth,
            alignment: alignment,
          ),
          if (!landscape)
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [.58, 1],
                    colors: [Colors.transparent, GeoTheme.bannerScrim],
                  ),
                ),
              ),
            ),
          if (!landscape)
            Positioned(
              top: 12,
              right: 12,
              child: _StreakBadge(continent: continent),
            ),
          if (action != null && !landscape)
            Positioned(left: 14, right: 14, bottom: 14, child: action!),
        ],
      ),
    );

    return HorizontalSwipe(
      continent: continent,
      onSwipe: onSwipe,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              headline,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontSize: 26,
                height: 1.2,
                color: GeoTheme.ink,
              ),
            ),
          ),
          Text(
            subtitle,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          if (landscape)
            Row(
              children: [
                SizedBox.square(dimension: height, child: imageCard),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(child: _StreakBadge(continent: continent)),
                      if (action != null) ...[
                        const SizedBox(height: 4),
                        action!,
                      ],
                    ],
                  ),
                ),
              ],
            )
          else if (expandImage)
            Expanded(child: imageCard)
          else
            SizedBox(height: height, child: imageCard),
        ],
      ),
    );
  }
}

/// Small cream pill on the banner picture.
class _Pill extends StatelessWidget {
  const _Pill({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: GeoTheme.paper.withValues(alpha: .92),
    shape: StadiumBorder(
      side: BorderSide(color: Colors.white.withValues(alpha: .75)),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: child,
      ),
    ),
  );
}

/// „Passa nauki” on the banner: the flame and the day count.
class _StreakBadge extends ConsumerWidget {
  const _StreakBadge({required this.continent});
  final Continent continent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = GeoColors.of(context);
    final streak = ref.watch(streakProvider).asData?.value;
    final current = streak?.current ?? 0;
    final tokens = streak?.tokens ?? 0;
    final lit = current > 0 && streak!.practisedToday;
    final text = Theme.of(context).textTheme.labelLarge?.copyWith(
      fontWeight: current > 0 ? FontWeight.w800 : FontWeight.w700,
      color: current > 0 ? GeoTheme.ink : GeoTheme.mutedInk,
    );
    return Semantics(
      button: true,
      onTap: () => context.push('/learning/${continent.name}'),
      label: streakLabel(l10n, streak),
      excludeSemantics: true,
      child: _Pill(
        onTap: () => context.push('/learning/${continent.name}'),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Lit only once today's practice is done; otherwise a pale outline.
            Icon(
              lit
                  ? Icons.local_fire_department
                  : Icons.local_fire_department_outlined,
              size: lit ? 20 : 19,
              color: lit ? colors.streak : GeoTheme.mutedInk,
            ),
            const SizedBox(width: 2),
            Text(l10n.daysCount(current), style: text),
            if (tokens > 0) ...[
              const SizedBox(width: 8),
              const TokenIcon(size: 16),
              Text(' $tokens', style: text),
            ],
          ],
        ),
      ),
    );
  }
}

/// Map progress of the area at its current level, toward the next medal.
class _MapBadge extends ConsumerWidget {
  const _MapBadge({required this.continent});
  final Continent continent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level =
        ref
            .watch(appPreferencesProvider)
            .asData
            ?.value
            .difficultyFor(continent) ??
        LearningDifficulty.auto;
    final map = ref
        .watch(achievementsProvider)
        .asData
        ?.value
        .where((a) => a.topic == 'map' && a.level == level.effectiveFixed)
        .firstOrNull;
    if (map == null || map.totalCount == 0) return const SizedBox.shrink();
    final l10n = context.l10n;
    final label = l10n.regionQualified(
      continent.label(l10n),
      map.qualifiedCount,
      map.totalCount,
      continent.name,
    );
    final qualifiedRatio = (map.qualifiedCount / map.totalCount).clamp(
      0.0,
      1.0,
    );
    final activeRatio =
        ((map.qualifiedCount + map.learningCount) / map.totalCount).clamp(
          0.0,
          1.0,
        );
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Semantics(
        button: true,
        onTap: () => context.push('/learning/${continent.name}'),
        label: mapProgressLabel(l10n, continent, map),
        excludeSemantics: true,
        child: Material(
          color: GeoTheme.ivory,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: GeoTheme.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push('/learning/${continent.name}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              label,
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: GeoTheme.ink,
                                  ),
                            ),
                            if (map.learningCount > 0)
                              Text(
                                l10n.inLearning(map.learningCount),
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: GeoTheme.mutedInk,
                                    ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: GeoTheme.mutedInk,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      height: 8,
                      width: double.infinity,
                      foregroundDecoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: GeoTheme.fieldBorder),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          const ColoredBox(color: GeoTheme.progressTrack),
                          if (activeRatio > qualifiedRatio)
                            FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: activeRatio,
                              child: const ColoredBox(color: Color(0xFF83BE5E)),
                            ),
                          if (qualifiedRatio > 0)
                            FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: qualifiedRatio,
                              child: ColoredBox(color: scheme.primary),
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
}

/// The main call to action: a tall green pill with a white rim and a play
/// sign, like the v2 component sheet.
class _StartButton extends StatelessWidget {
  const _StartButton({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(54),
      shape: const StadiumBorder(
        side: BorderSide(color: Colors.white, width: 2.5),
      ),
      textStyle: Theme.of(context).textTheme.titleLarge,
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.play_arrow_rounded, size: 34),
        const SizedBox(width: 8),
        Flexible(
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
        ),
      ],
    ),
  );
}

/// Training tiles: a picture on a plain cream card, the name as real text.
class _TrainingRow extends ConsumerWidget {
  const _TrainingRow({required this.maxTile});
  final double maxTile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final area = ref.watch(selectedContinentProvider);
    final label = GeoLook.classic
        .heading(Theme.of(context).textTheme.titleMedium)
        ?.copyWith(color: GeoTheme.ink);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final TrainingItem(:name, :art, :path) in trainingItems(
          l10n,
          area,
        ))
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxTile),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Semantics(
                  button: true,
                  onTap: () => openAndRefresh(context, ref, path),
                  label: l10n.trainingLabel(name),
                  excludeSemantics: true,
                  child: Material(
                    color: GeoTheme.creamCard,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: const BorderSide(color: GeoTheme.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => openAndRefresh(context, ref, path),
                      child: AspectRatio(
                        aspectRatio: 1.08,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
                          child: Column(
                            children: [
                              Expanded(
                                child: Image.asset(art, fit: BoxFit.contain),
                              ),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(name, style: label),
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
          ),
      ],
    );
  }
}

class _LevelRow extends ConsumerWidget {
  const _LevelRow({required this.continent, required this.activeSession});
  final Continent continent;
  final bool activeSession;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current =
        ref
            .watch(appPreferencesProvider)
            .asData
            ?.value
            .difficultyFor(continent) ??
        LearningDifficulty.auto;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      visualDensity: VisualDensity.compact,
      dense: true,
      leading: const Icon(Icons.tune, size: 20),
      title: Text(
        context.l10n.levelForRegion(
          continent.name,
          current.label(context.l10n),
        ),
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(current.description(context.l10n)),
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: () => showDifficultySheet(
        context,
        ref,
        continent: continent,
        current: current,
        activeSession: activeSession,
      ),
    );
  }
}

/// The day's plan in one line, without a closing full stop.
