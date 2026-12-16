import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/database/database.dart' show ProgressStorage;
import '../../core/polish_plurals.dart';
import '../atlas/continent.dart';
import '../atlas/continent_chips.dart';
import '../learning/session_repository.dart';
import '../learning/streaks.dart';
import '../learning/token_icon.dart';
import 'seasonal_art.dart';
import '../settings/app_preferences.dart';
import '../settings/difficulty_sheet.dart';

/// Today (look v2): continent chips, a full-height portrait region banner with
/// the day's call to start, map progress and streak, the region's difficulty
/// row and three illustrated training tiles anchored above the bottom bar.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final continent = ref.watch(selectedContinentProvider);
    final localDay = ref.watch(localDayProvider);
    final daily = ref.watch(dailyOverviewProvider);
    final overview = daily.asData?.value;
    final streakRescue = ref.watch(streakProvider).asData?.value.rescue != null;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 46,
        title: const _Wordmark(),
        actions: [
          IconButton(
            tooltip: 'Jak to działa?',
            onPressed: () => context.push('/how-it-works'),
            icon: const Icon(Icons.help_outline),
          ),
          IconButton(
            tooltip: 'Ustawienia',
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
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
                loading: () => const _CardShell(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
                error: (_, _) => _LoadFailed(ref: ref),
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
                const _StorageWarning(),
                _StreakRescueCard(continent: continent),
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

/// The v2 logo: globe, name and the green swoosh in one picture.
class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: 'GeoKuna',
    excludeSemantics: true,
    child: Image.asset(
      'assets/v2/logo_wordmark.webp',
      height: 32,
      cacheHeight: 96,
      fit: BoxFit.contain,
      alignment: Alignment.centerLeft,
    ),
  );
}

Future<void> _openAndRefresh(
  BuildContext context,
  WidgetRef ref,
  String path,
) async {
  await context.push(path);
  if (context.mounted) invalidateProgressProviders(ref.invalidate);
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

/// Shown only when the browser cannot keep progress after the app closes.
class _StorageWarning extends ConsumerWidget {
  const _StorageWarning();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(progressStorageProvider).asData?.value !=
        ProgressStorage.memoryOnly) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card.filled(
        margin: EdgeInsets.zero,
        color: scheme.errorContainer,
        child: ListTile(
          leading: Icon(Icons.warning_amber, color: scheme.onErrorContainer),
          textColor: scheme.onErrorContainer,
          title: const Text('Ta przeglądarka nie zapisuje postępu'),
          subtitle: const Text(
            'Po zamknięciu aplikacji nauka zacznie się od nowa. '
            'Otwórz GeoKunę w innej przeglądarce lub zapisz kopię w Ustawieniach.',
          ),
        ),
      ),
    );
  }
}

/// Light green panel shared by load and error states of Today's expedition.
class _CardShell extends StatelessWidget {
  const _CardShell({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Card.filled(
    margin: EdgeInsets.zero,
    color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: .5),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    child: Padding(padding: const EdgeInsets.all(20), child: child),
  );
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.ref});
  final WidgetRef ref;

  void _retry() {
    if (ref.read(catalogProvider).hasError) ref.invalidate(catalogProvider);
    if (ref.read(capitalsProvider).hasError) ref.invalidate(capitalsProvider);
    if (ref.read(flagsProvider).hasError) ref.invalidate(flagsProvider);
    try {
      ref.read(databaseProvider);
    } catch (_) {
      ref.invalidate(databaseProvider);
    }
    ref.invalidate(dailyOverviewProvider);
  }

  @override
  Widget build(BuildContext context) => _CardShell(
    child: Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Nie udało się wczytać dzisiejszej wyprawy.'),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: _retry, child: const Text('Ponów odczyt')),
        ],
      ),
    ),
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
    final theme = Theme.of(context);
    final active = overview.activeSession;
    final streak = ref.watch(streakProvider).asData?.value;
    final canStart = overview.plannedCount > 0 || active != null;
    final planDone = active == null && overview.plannedCount == 0;
    final errors = planDone ? overview.errorsPending : 0;
    final extra = planDone && errors == 0 && overview.canStartExtra;
    final lastAnswerPending =
        active != null &&
        active.currentAttempt != null &&
        active.index == active.countryIds.length - 1;
    final headline = lastAnswerPending
        ? 'Odpowiedzi zapisane'
        : active != null
        ? 'Wracasz na szlak?'
        : canStart
        ? 'Gotowy na wyprawę?'
        : 'Na dziś wszystko!';
    // First visit of an area: the main button is the placement quiz.
    final placement =
        overview.firstVisit && active == null && overview.newAvailable > 0;
    final subtitle = placement
        ? '${continent.label} · sprawdzimy, co już wiesz'
        : '${continent.label} · '
              '${_planText(context, overview).replaceFirst('Na dziś wszystko. ', '').replaceFirst(RegExp(r'\.$'), '')}';
    final pose = active != null
        ? (streak != null && streak.best > 0 && streak.current == 0
              ? 'assets/v2/pose_wave.webp'
              : 'assets/v2/pose_sign.webp')
        : overview.plannedCount > 0
        ? (streak?.best ?? 0) > 0 && (streak?.current ?? 0) == 0
              ? 'assets/v2/pose_wave.webp'
              : 'assets/v2/pose_pack.webp'
        : errors > 0
        ? 'assets/v2/pose_sign.webp'
        : overview.nextDue != null
        ? 'assets/v2/pose_tea.webp'
        : 'assets/v2/pose_hammock.webp';
    final banner = _Banner(
      continent: continent,
      localDay: localDay,
      headline: headline,
      subtitle: subtitle,
      pose: pose,
      landscape: landscape,
      expandImage: expandBanner,
      height: bannerHeight,
      width: bannerWidth,
      onSwipe: (area) =>
          ref.read(selectedContinentProvider.notifier).select(area),
      action: lastAnswerPending
          ? _StartButton(
              label: 'Wróć do odpowiedzi',
              onPressed: () => _openAndRefresh(context, ref, '/daily'),
            )
          : placement
          ? _StartButton(
              label: 'Sprawdź, co już wiesz',
              onPressed: () =>
                  _openAndRefresh(context, ref, '/daily?mode=placement'),
            )
          : errors > 0
          ? _SecondaryStart(
              icon: Icons.replay,
              label: 'Przećwicz dzisiejsze błędy ($errors)',
              onPressed: () =>
                  _openAndRefresh(context, ref, '/daily?mode=errors'),
            )
          : !(canStart || extra)
          ? null
          : extra
          ? _SecondaryStart(
              icon: Icons.explore_outlined,
              label: 'Nowa wyprawa!',
              onPressed: () =>
                  _openAndRefresh(context, ref, '/daily?mode=extra'),
            )
          : _StartButton(
              label: active == null ? 'Rozpocznij wyprawę' : 'Wznów wyprawę',
              onPressed: () => _openAndRefresh(context, ref, '/daily'),
            ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (expandBanner) Expanded(child: banner) else banner,
        _MapBadge(continent: continent),
        if (placement && overview.plannedCount > 0)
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
              onPressed: () => _openAndRefresh(context, ref, '/daily'),
              child: const Text(
                'Pomiń sprawdzian i zacznij naukę',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        if (overview.otherDueCount > 0) ...[
          const SizedBox(height: 6),
          Text(
            'Na innych poziomach: ${overview.otherDueCount} '
            '${pluralPl(overview.otherDueCount, 'powtórka', 'powtórki', 'powtórek')}.',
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
    required this.pose,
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
  final String pose;
  final bool landscape;
  final bool expandImage;
  final double height, width;
  final ValueChanged<Continent> onSwipe;
  final Widget? action;

  /// [step]: +1 for a swipe to the left (next area), -1 to the right.
  void _swiped(int step) {
    final next = continent.index + step;
    if (next < 0 || next >= Continent.values.length) return;
    onSwipe(Continent.values[next]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final artWidth = landscape ? height : width;
    final decodeWidth = (artWidth * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(1, 1080);
    ImageProvider provider(Continent area) =>
        ResizeImage(AssetImage(bannerArt(area, localDay)), width: decodeWidth);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      for (final step in const [-1, 1]) {
        final i = continent.index + step;
        if (i >= 0 && i < Continent.values.length) {
          precacheImage(provider(Continent.values[i]), context);
        }
      }
    });
    // Tall portrait frames show the full illustration from sky to meadow;
    // compact frames keep the kuna's face clear of the bottom CTA.
    final alignment = Alignment(0, landscape ? -.32 : -.14);
    final imageCard = ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: Image(
              image: provider(continent),
              fit: BoxFit.cover,
              alignment: alignment,
              gaplessPlayback: true,
            ),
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

    return _HorizontalSwipe(
      onSwipe: _swiped,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        headline,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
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
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ExcludeSemantics(
                child: Image.asset(
                  pose,
                  width: 52,
                  height: 56,
                  fit: BoxFit.contain,
                ),
              ),
            ],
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
    final colors = GeoColors.of(context);
    final streak = ref.watch(streakProvider).asData?.value;
    final current = streak?.current ?? 0;
    final tokens = streak?.tokens ?? 0;
    final next = streak?.nextReward;
    final lit = current > 0 && streak!.practisedToday;
    final text = Theme.of(context).textTheme.labelLarge?.copyWith(
      fontWeight: current > 0 ? FontWeight.w800 : FontWeight.w700,
      color: current > 0 ? GeoTheme.ink : GeoTheme.mutedInk,
    );
    final state = current == 0
        ? 'Zacznij dziś i zdobądź pierwsze dni!'
        : streak!.practisedToday
        ? 'Dzisiaj zaliczone.'
        : 'Odpowiedz dziś, aby jej nie stracić.';
    return Semantics(
      button: true,
      onTap: () => context.push('/learning/${continent.name}'),
      label:
          'Passa nauki: ${daysLabel(current)}. $state '
          'Rekord: ${daysLabel(streak?.best ?? 0)}.'
          '${tokens > 0 ? ' Żetony Nieprzykunowanie: $tokens.' : ''}'
          '${next == null ? '' : ' Nagroda za $next dni z rzędu: jeszcze ${daysLabel(streak!.daysToNextReward!)}.'}',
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
            Text(daysLabel(current), style: text),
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
    final next = [(50, 'brązowego'), (80, 'srebrnego'), (100, 'złotego')]
        .where((t) => map.qualifiedCount * 100 < map.totalCount * t.$1)
        .firstOrNull;
    final missing = next == null
        ? 0
        : (map.totalCount * next.$1 + 99) ~/ 100 - map.qualifiedCount;
    final label =
        '${continent.label}: ${map.qualifiedCount}/${map.totalCount} '
        '${continent.areaNoun} zaliczonych';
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
        label:
            'Medale mapy: $label.'
            '${map.learningCount > 0 ? ' W nauce: ${map.learningCount}.' : ''}'
            ' ${next == null ? 'Złoty medal zdobyty.' : 'Do ${next.$2} medalu: jeszcze $missing.'}',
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
                                'W nauce: ${map.learningCount}',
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
                    child: SizedBox(
                      height: 6,
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          const ColoredBox(color: Color(0xFFE5DEC8)),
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

/// Detects a left/right swipe by speed or by distance, so a slow swipe that
/// pauses before the finger lifts (common on phones) still counts.
class _HorizontalSwipe extends StatefulWidget {
  const _HorizontalSwipe({required this.onSwipe, required this.child});
  final ValueChanged<int> onSwipe;
  final Widget child;

  @override
  State<_HorizontalSwipe> createState() => _HorizontalSwipeState();
}

class _HorizontalSwipeState extends State<_HorizontalSwipe> {
  static const _minDistance = 60.0, _minVelocity = 200.0;
  double _dx = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onHorizontalDragStart: (_) => _dx = 0,
    onHorizontalDragUpdate: (details) => _dx += details.delta.dx,
    onHorizontalDragEnd: (details) {
      final velocity = details.primaryVelocity ?? 0;
      final towards = velocity.abs() >= _minVelocity
          ? velocity
          : _dx.abs() >= _minDistance
          ? _dx
          : 0.0;
      if (towards != 0) widget.onSwipe(towards < 0 ? 1 : -1);
    },
    child: widget.child,
  );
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
      textStyle: Theme.of(context).textTheme.titleLarge
          ?.copyWith(fontWeight: FontWeight.w700),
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

/// Training tiles (v2.5 pack): the picture without text, the name as real
/// text on the tile's calm lower band.
class _TrainingRow extends ConsumerWidget {
  const _TrainingRow({required this.maxTile});
  final double maxTile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final area = ref.watch(selectedContinentProvider);
    final items = [
      (
        'Mapa',
        switch (area) {
          Continent.poland => 'mapa_polska',
          Continent.usa => 'mapa_usa',
          _ => 'mapa',
        },
        '/learn',
      ),
      (
        area == Continent.poland ? 'Miasta woj.' : 'Stolice',
        'stolice',
        '/learn?topic=capitals',
      ),
      (
        area.symbolsLabel,
        switch (area) {
          Continent.poland => 'herby',
          Continent.europe => 'flagi_europa',
          Continent.usa => 'flagi_usa',
          _ => 'flagi_swiat',
        },
        '/flags',
      ),
    ];
    final label = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w800, color: GeoTheme.ink);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final (name, art, path) in items)
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxTile),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Semantics(
                  button: true,
                  onTap: () => _openAndRefresh(context, ref, path),
                  label: 'Trening: $name',
                  excludeSemantics: true,
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      customBorder: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      onTap: () => _openAndRefresh(context, ref, path),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              'assets/v2/tile_$art.webp',
                              cacheWidth: 432,
                            ),
                            FractionallySizedBox(
                              alignment: Alignment.bottomCenter,
                              heightFactor: .3,
                              widthFactor: .66,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(name, style: label),
                                ),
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
        'Poziom dla ${continent.genitive}: ${current.label}',
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(current.description),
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

String _planText(BuildContext context, MemoryOverview overview) {
  final active = overview.activeSession;
  if (active != null) {
    final left =
        active.countryIds.length -
        active.index -
        (active.currentAttempt == null ? 0 : 1);
    final verb = pluralPl(left, 'Zostało', 'Zostały', 'Zostało');
    final reservation = overview.reservedNewElsewhere > 0
        ? ' Część dziennego limitu nowych pytań czeka w innej wyprawie.'
        : '';
    if (left == 0 && active.currentAttempt != null) {
      return 'Ostatnia odpowiedź czeka na podsumowanie.';
    }
    return '$verb $left ${pluralPl(left, 'pytanie', 'pytania', 'pytań')} '
        'w rozpoczętej wyprawie.$reservation';
  }
  if (overview.plannedCount == 0) {
    if (overview.reservedNewElsewhere > 0) {
      return 'Nowe pytania czekają w rozpoczętej wyprawie w innym obszarze.';
    }
    return _calmMessage(context, overview.nextDue);
  }
  final parts = [
    if (overview.plannedNewCount > 0)
      '${overview.plannedNewCount} '
          '${pluralPl(overview.plannedNewCount, 'nowe pytanie', 'nowe pytania', 'nowych pytań')}',
    if (overview.dueCount > 0)
      '${overview.dueCount} '
          '${pluralPl(overview.dueCount, 'powtórka', 'powtórki', 'powtórek')}',
  ];
  return '${parts.join(' i ')}.';
}

/// One message for an empty plan: when the next review is due.
String _calmMessage(BuildContext context, DateTime? nextDue) {
  if (nextDue == null) {
    return 'Na dziś wszystko. Nowe pytania pojawią się jutro.';
  }
  final local = nextDue.toLocal();
  final now = DateTime.now();
  final time = MaterialLocalizations.of(
    context,
  ).formatTimeOfDay(TimeOfDay.fromDateTime(local), alwaysUse24HourFormat: true);
  if (local.year == now.year &&
      local.month == now.month &&
      local.day == now.day) {
    return 'Na dziś wszystko. Kolejna powtórka o $time.';
  }
  final date = MaterialLocalizations.of(context).formatMediumDate(local);
  return 'Na dziś wszystko. Kolejna powtórka: $date o $time.';
}

/// The day after a missed day: the sad kuna offers a „Nieprzykunowanie”
/// token, so the streak survives. Hidden when nothing can be saved.
class _StreakRescueCard extends ConsumerStatefulWidget {
  const _StreakRescueCard({required this.continent});
  final Continent continent;

  @override
  ConsumerState<_StreakRescueCard> createState() => _StreakRescueCardState();
}

class _StreakRescueCardState extends ConsumerState<_StreakRescueCard> {
  bool _busy = false;

  Future<void> _decide(StreakRescue rescue, {required bool keep}) async {
    setState(() => _busy = true);
    try {
      await StreakStore(ref.read(databaseProvider))
          .decide(widget.continent, rescue, keep: keep);
      ref
        ..invalidate(streakProvider)
        ..invalidate(continentStreakProvider);
      if (mounted && keep) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Passa uratowana: ${daysLabel(rescue.streak)} i liczymy dalej!',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final streak = ref.watch(streakProvider).asData?.value;
    final rescue = streak?.rescue;
    if (streak == null || rescue == null) return const SizedBox.shrink();
    final missed = rescue.missedDays.length;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card.filled(
        color: GeoColors.of(context).speechBubble,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Image.asset(
                    'assets/v2/kuna_sad.webp',
                    width: 64,
                    height: 64,
                    cacheWidth: 192,
                    semanticLabel: 'Smutna kuna',
                  ),
                  Text(
                    missed == 1
                        ? 'Wczoraj Cię tu nie było!'
                        : 'Nie było Cię tu przez ${daysLabel(missed)}!',
                    style: theme.textTheme.titleMedium,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Twoja passa (${daysLabel(rescue.streak)}) wisi na włosku. '
                'Żeton Nieprzykunowanie uratuje '
                '${missed == 1 ? 'opuszczony dzień' : 'każdy opuszczony dzień'}'
                '. Masz ${tokensLabel(streak.tokens)}.',
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _busy ? null : () => _decide(rescue, keep: true),
                icon: const TokenIcon(),
                label: Text(
                  missed == 1 ? 'Użyj żetonu' : 'Użyj żetonów: $missed',
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: _busy ? null : () => _decide(rescue, keep: false),
                child: const Text('Nie, zacznę passę od nowa'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
