import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/style/app_style.dart';
import '../../app/style/geo_look.dart';
import '../../app/style/style_parts.dart';
import '../../app/theme.dart';
import '../../core/database/database.dart' show ProgressStorage;
import '../../l10n/l10n.dart';
import '../atlas/continent.dart';
import '../learning/achievements.dart';
import '../learning/session_repository.dart';
import '../learning/streaks.dart';
import '../learning/token_icon.dart';
import '../settings/app_preferences.dart';
import '../settings/difficulty_sheet.dart';
import 'seasonal_art.dart';

// What Today says and offers, shared by all app styles; the styles only
// arrange it (home_screen.dart: the classic one, styles/: the others).

/// The day's message and the one button that fits it.
class TodayPlan {
  const TodayPlan({
    required this.headline,
    required this.note,
    required this.ready,
    this.action,
    this.canSkipPlacement = false,
    this.otherDue = 0,
  });

  factory TodayPlan.of(BuildContext context, MemoryOverview overview) {
    final l10n = context.l10n;
    final active = overview.activeSession;
    final canStart = overview.plannedCount > 0 || active != null;
    final planDone = active == null && overview.plannedCount == 0;
    final errors = planDone ? overview.errorsPending : 0;
    final extra = planDone && errors == 0 && overview.canStartExtra;
    final lastAnswerPending =
        active != null &&
        active.currentAttempt != null &&
        active.index == active.countryIds.length - 1;
    // First visit of an area: the main button is the placement quiz.
    final placement =
        overview.firstVisit && active == null && overview.newAvailable > 0;
    return TodayPlan(
      headline: lastAnswerPending
          ? l10n.todayAnswersSaved
          : active != null
          ? l10n.todayResume
          : canStart
          ? l10n.todayReady
          : l10n.todayAllDone,
      note: placement ? l10n.todayPlacementHint : _planText(context, overview),
      ready: active == null && canStart && !placement,
      action: lastAnswerPending
          ? TodayAction(l10n.backToAnswer, '/daily')
          : placement
          ? TodayAction(l10n.startPlacement, '/daily?mode=placement')
          : errors > 0
          ? TodayAction(
              l10n.practiseErrorsCount(errors),
              '/daily?mode=errors',
              calmIcon: Icons.replay,
            )
          : extra
          ? TodayAction(
              l10n.newExpedition,
              '/daily?mode=extra',
              calmIcon: Icons.explore_outlined,
            )
          : !canStart
          ? null
          : TodayAction(
              active == null ? l10n.startExpedition : l10n.resumeExpedition,
              '/daily',
            ),
      canSkipPlacement: placement && overview.plannedCount > 0,
      otherDue: overview.otherDueCount,
    );
  }

  final String headline, note;

  /// An ordinary day before the start: [note] says how many questions wait.
  final bool ready;
  final TodayAction? action;
  final bool canSkipPlacement;
  final int otherDue;
}

class TodayAction {
  const TodayAction(this.label, this.path, {this.calmIcon});
  final String label, path;

  /// Set once the plan is done: more learning is only an offer.
  final IconData? calmIcon;
}

/// One of the three training entries with its progress at the area's level.
class TrainingItem {
  const TrainingItem(this.name, this.topic, this.art, this.path, this.progress);
  final String name, topic, art, path;
  final CategoryAchievement? progress;
}

/// Everything an app style needs to draw Today.
class TodayData {
  const TodayData({
    required this.ref,
    required this.continent,
    required this.localDay,
    required this.daily,
    required this.level,
    required this.trainings,
    required this.streak,
  });

  factory TodayData.watch(BuildContext context, WidgetRef ref) {
    final area = ref.watch(selectedContinentProvider);
    final level =
        ref.watch(appPreferencesProvider).asData?.value.difficultyFor(area) ??
        LearningDifficulty.auto;
    final achievements = ref.watch(achievementsProvider).asData?.value;
    return TodayData(
      ref: ref,
      continent: area,
      localDay: ref.watch(localDayProvider),
      daily: ref.watch(dailyOverviewProvider),
      level: level,
      trainings: trainingItems(context.l10n, area, achievements, level),
      streak: ref.watch(streakProvider).asData?.value,
    );
  }

  final WidgetRef ref;
  final Continent continent;
  final DateTime localDay;
  final AsyncValue<MemoryOverview> daily;
  final LearningDifficulty level;
  final List<TrainingItem> trainings;
  final StreakSummary? streak;

  /// Progress of the map quiz: the one that earns the area's map medals.
  CategoryAchievement? get map {
    final progress = trainings.first.progress;
    return progress == null || progress.totalCount == 0 ? null : progress;
  }

  void select(Continent area) =>
      ref.read(selectedContinentProvider.notifier).select(area);

  Future<void> open(BuildContext context, String path) =>
      openAndRefresh(context, ref, path);

  void openLevels(BuildContext context) => showDifficultySheet(
    context,
    ref,
    continent: continent,
    current: level,
    activeSession: daily.asData?.value.activeSession != null,
  );
}

List<TrainingItem> trainingItems(
  AppLocalizations l10n,
  Continent area, [
  List<CategoryAchievement>? achievements,
  LearningDifficulty level = LearningDifficulty.auto,
]) => [
  for (final (name, topic, art, path) in [
    (
      l10n.tileMap,
      'map',
      switch (area) {
        Continent.poland => 'mapa_polska',
        Continent.usa => 'mapa_usa',
        _ => 'mapa',
      },
      '/learn',
    ),
    (
      l10n.tileCapitals(area.name),
      'capitals',
      'stolice',
      '/learn?topic=capitals',
    ),
    (
      area.symbolsLabel(l10n),
      'flags',
      switch (area) {
        Continent.poland => 'herby',
        Continent.europe => 'flagi_europa',
        Continent.usa => 'flagi_usa',
        _ => 'flagi_swiat',
      },
      '/flags',
    ),
  ])
    TrainingItem(
      name,
      topic,
      'assets/v2/icon_$art.webp',
      path,
      achievements
          ?.where((a) => a.topic == topic && a.level == level.effectiveFixed)
          .firstOrNull,
    ),
];

/// Areas needed for the three medals: 50%, 80% and all of [total].
List<(int, String)> medalSteps(int total) => [
  for (final (percent, medal) in const [
    (50, 'bronze'),
    (80, 'silver'),
    (100, 'gold'),
  ])
    ((total * percent + 99) ~/ 100, medal),
];

/// Spoken summary of the map progress toward the next medal.
String mapProgressLabel(
  AppLocalizations l10n,
  Continent area,
  CategoryAchievement map,
) {
  final next = medalSteps(map.totalCount)
      .where((step) => map.qualifiedCount < step.$1)
      .firstOrNull;
  return [
    l10n.mapMedals(
      l10n.regionQualified(
        area.label(l10n),
        map.qualifiedCount,
        map.totalCount,
        area.name,
      ),
    ),
    if (map.learningCount > 0) '${l10n.inLearning(map.learningCount)}.',
    next == null
        ? l10n.goldMedalEarned
        : l10n.nextMedal(next.$2, next.$1 - map.qualifiedCount),
  ].join(' ');
}

/// Spoken summary of the streak, its tokens and the next reward.
String streakLabel(AppLocalizations l10n, StreakSummary? streak) {
  final current = streak?.current ?? 0;
  final tokens = streak?.tokens ?? 0;
  final next = streak?.nextReward;
  return [
    l10n.streakSummary(
      l10n.daysCount(current),
      current == 0
          ? l10n.streakStart
          : streak!.practisedToday
          ? l10n.streakDoneToday
          : l10n.streakKeep,
      l10n.daysCount(streak?.best ?? 0),
    ),
    if (tokens > 0) l10n.streakTokens(tokens),
    if (next != null)
      l10n.streakNextReward(next, l10n.daysCount(streak!.daysToNextReward!)),
  ].join(' ');
}

/// The logo: globe, name and the green swoosh in one picture.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.height = 32});
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: 'GeoKuna',
    excludeSemantics: true,
    child: Image.asset(
      GeoLook.of(context).night
          ? 'assets/v2/logo_wordmark_night.webp'
          : 'assets/v2/logo_wordmark.webp',
      height: height,
      cacheHeight: 96,
      fit: BoxFit.contain,
      alignment: Alignment.centerLeft,
    ),
  );
}

AppBar todayAppBar(BuildContext context, {Widget title = const Wordmark()}) =>
    AppBar(
      toolbarHeight: 46,
      title: title,
      actions: [
        IconButton(
          tooltip: context.l10n.howItWorksTooltip,
          onPressed: () => context.push('/how-it-works'),
          icon: const Icon(Icons.help_outline),
        ),
        IconButton(
          tooltip: context.l10n.settingsTitle,
          onPressed: () => context.push('/settings'),
          icon: const Icon(Icons.settings_outlined),
        ),
      ],
    );

/// The day's kuna in the area; the neighbours are read ahead for a swipe.
class RegionPicture extends StatelessWidget {
  const RegionPicture({
    super.key,
    required this.continent,
    required this.localDay,
    required this.width,
    this.alignment = const Alignment(0, -.14),
  });
  final Continent continent;
  final DateTime localDay;

  /// Width on the screen, for decoding.
  final double width;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    // A phone on its side shows a low strip: keep it on the face.
    final size = MediaQuery.sizeOf(context);
    final low =
        GeoLook.of(context).style != AppStyle.classic &&
        size.width > size.height &&
        size.height < 520;
    final decodeWidth = (width * MediaQuery.devicePixelRatioOf(context))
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
    return ExcludeSemantics(
      child: Image(
        image: provider(continent),
        fit: BoxFit.cover,
        alignment: low ? const Alignment(0, -.42) : alignment,
        gaplessPlayback: true,
      ),
    );
  }
}

Future<void> openAndRefresh(
  BuildContext context,
  WidgetRef ref,
  String path,
) async {
  await context.push(path);
  if (context.mounted) invalidateProgressProviders(ref.invalidate);
}

/// Shown only when the browser cannot keep progress after the app closes.
class StorageWarning extends ConsumerWidget {
  const StorageWarning({super.key});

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
          title: Text(context.l10n.storageWarningTitle),
          subtitle: Text(context.l10n.storageWarning),
        ),
      ),
    );
  }
}

/// The day's button with what belongs under it, or the state of loading.
class TodayActions extends StatelessWidget {
  const TodayActions({
    super.key,
    required this.data,
    required this.button,
    this.color,
  });
  final TodayData data;
  final Widget Function(TodayPlan plan, TodayAction action) button;

  /// Of the words under the button, when they lie on a paper of its own.
  final Color? color;

  @override
  Widget build(BuildContext context) => data.daily.when(
    loading: () => const SizedBox(
      height: 54,
      child: Center(child: CircularProgressIndicator()),
    ),
    error: (_, _) => LoadFailed(ref: data.ref),
    data: (overview) {
      final plan = TodayPlan.of(context, overview);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (plan.action case final action?) button(plan, action),
          if (plan.canSkipPlacement)
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: color,
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => data.open(context, '/daily'),
              child: Text(
                context.l10n.skipPlacement,
                textAlign: TextAlign.center,
              ),
            ),
          if (plan.otherDue > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                context.l10n.otherLevelsDue(plan.otherDue),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: color),
              ),
            ),
        ],
      );
    },
  );
}

/// The level of the area in one line; opens the choice of levels.
class LevelLine extends StatelessWidget {
  const LevelLine(this.data, {super.key, this.color});
  final TodayData data;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme.bodyMedium?.copyWith(color: color);
    final level = data.level.label(l10n);
    void open() => data.openLevels(context);
    return Semantics(
      button: true,
      onTap: open,
      label: l10n.levelForRegion(data.continent.name, level),
      excludeSemantics: true,
      child: InkWell(
        onTap: open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: [
              Expanded(child: Text(l10n.levelLabel(level), style: text)),
              const SizedBox(width: 12),
              Text(
                l10n.change,
                style: text?.copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The way to gold in the map quiz of an area, drawn by the app style.
Milestones mapMilestones(
  AppLocalizations l10n,
  Continent area, {
  required int value,
  required int learning,
  required int total,
}) => Milestones(
  value: value,
  learning: learning,
  total: total,
  steps: [
    for (final (count, medal) in medalSteps(total))
      (count, l10n.medalShort(medal)),
  ],
  caption: l10n.qualifiedAreas(area.name),
);

/// The map progress as a button that opens the area in „Moja nauka”.
class MapProgressLink extends StatelessWidget {
  const MapProgressLink(this.data, {super.key, required this.builder});
  final TodayData data;
  final Widget Function(Milestones milestones) builder;

  @override
  Widget build(BuildContext context) {
    final map = data.map;
    final l10n = context.l10n;
    final area = data.continent;
    void open() => context.push('/learning/${area.name}');
    return Semantics(
      button: true,
      onTap: open,
      label: map == null
          ? l10n.learningOf(area.label(l10n))
          : mapProgressLabel(l10n, area, map),
      excludeSemantics: true,
      child: InkWell(
        onTap: open,
        child: builder(
          mapMilestones(
            l10n,
            area,
            value: map?.qualifiedCount ?? 0,
            learning: map?.learningCount ?? 0,
            total: map?.totalCount ?? 1,
          ),
        ),
      ),
    );
  }
}

/// Name of the area on the picture; a tap offers the others.
class RegionPlate extends StatelessWidget {
  const RegionPlate(this.data, {super.key});
  final TodayData data;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    final l10n = context.l10n;
    return LargeWords(
      child: Material(
        color: look.surface,
        shape: RoundedRectangleBorder(
          side: look.line,
          borderRadius: BorderRadius.circular(look.buttonRadius),
        ),
        clipBehavior: Clip.antiAlias,
        child: PopupMenuButton<Continent>(
          tooltip: l10n.chooseRegion,
          initialValue: data.continent,
          onSelected: data.select,
          itemBuilder: (_) => [
            for (final area in Continent.values)
              PopupMenuItem(value: area, child: Text(area.label(l10n))),
          ],
          child: Container(
            constraints: const BoxConstraints(minHeight: 46),
            padding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Semantics(
                    header: true,
                    // The short name leaves the kuna's face in view.
                    child: Text(
                      l10n.regionShort(data.continent.name),
                      semanticsLabel: data.continent.label(l10n),
                      style: look.title(24),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.expand_more, color: look.ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Panel shared by load and error states of Today's expedition.
class TodayCardShell extends StatelessWidget {
  const TodayCardShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Card.filled(
    margin: EdgeInsets.zero,
    color: GeoLook.of(context).style == AppStyle.classic
        ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: .5)
        : GeoLook.of(context).surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(GeoLook.of(context).dialogRadius),
    ),
    child: Padding(padding: const EdgeInsets.all(20), child: child),
  );
}

class LoadFailed extends StatelessWidget {
  const LoadFailed({super.key, required this.ref});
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
  Widget build(BuildContext context) => TodayCardShell(
    child: Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.todayLoadError),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _retry,
            child: Text(context.l10n.retryLoad),
          ),
        ],
      ),
    ),
  );
}

/// Previous or next area by a swipe. Speed or distance decides, so a slow
/// swipe that pauses before the finger lifts (common on phones) still counts.
class HorizontalSwipe extends StatefulWidget {
  const HorizontalSwipe({
    super.key,
    required this.continent,
    required this.onSwipe,
    required this.child,
  });
  final Continent continent;
  final ValueChanged<Continent> onSwipe;
  final Widget child;

  @override
  State<HorizontalSwipe> createState() => _HorizontalSwipeState();
}

class _HorizontalSwipeState extends State<HorizontalSwipe> {
  static const _minDistance = 60.0, _minVelocity = 200.0;
  double _dx = 0;

  /// [step]: +1 for a swipe to the left (next area), -1 to the right.
  void _swiped(int step) {
    final next = widget.continent.index + step;
    if (next < 0 || next >= Continent.values.length) return;
    widget.onSwipe(Continent.values[next]);
  }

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
      if (towards != 0) _swiped(towards < 0 ? 1 : -1);
    },
    child: widget.child,
  );
}

String _planText(BuildContext context, MemoryOverview overview) {
  final l10n = context.l10n;
  final active = overview.activeSession;
  if (active != null) {
    final left =
        active.countryIds.length -
        active.index -
        (active.currentAttempt == null ? 0 : 1);
    if (left == 0 && active.currentAttempt != null) return l10n.planLastAnswer;
    return [
      l10n.planLeft(left),
      if (overview.reservedNewElsewhere > 0) l10n.planReservedPart,
    ].join('. ');
  }
  if (overview.plannedCount == 0) {
    return overview.reservedNewElsewhere > 0
        ? l10n.planReservedAll
        : _calmMessage(context, overview.nextDue);
  }
  final fresh = overview.plannedNewCount, due = overview.dueCount;
  if (due == 0) return l10n.planNew(fresh);
  if (fresh == 0) return l10n.planReviews(due);
  return l10n.planBoth(l10n.planNew(fresh), l10n.planReviews(due));
}

/// One message for an empty plan: when the next review is due.
String _calmMessage(BuildContext context, DateTime? nextDue) {
  final l10n = context.l10n;
  if (nextDue == null) return l10n.planTomorrow;
  final local = nextDue.toLocal();
  final now = DateTime.now();
  final formats = MaterialLocalizations.of(context);
  final time = formats.formatTimeOfDay(
    TimeOfDay.fromDateTime(local),
    alwaysUse24HourFormat: true,
  );
  if (local.year == now.year &&
      local.month == now.month &&
      local.day == now.day) {
    return l10n.planNextToday(time);
  }
  return l10n.planNextOn(formats.formatMediumDate(local), time);
}

/// The day after a missed day: the sad kuna offers a „Nieprzykunowanie”
/// token, so the streak survives. Hidden when nothing can be saved.
class StreakRescueCard extends ConsumerStatefulWidget {
  const StreakRescueCard({super.key, required this.continent});
  final Continent continent;

  @override
  ConsumerState<StreakRescueCard> createState() => _StreakRescueCardState();
}

class _StreakRescueCardState extends ConsumerState<StreakRescueCard> {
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
              context.l10n.streakSaved(context.l10n.daysCount(rescue.streak)),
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
    final l10n = context.l10n;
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
                    semanticLabel: l10n.sadKuna,
                  ),
                  Text(
                    l10n.streakMissed(missed, l10n.daysCount(missed)),
                    style: theme.textTheme.titleMedium,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                l10n.streakAtRisk(
                  l10n.daysCount(rescue.streak),
                  missed,
                  l10n.tokensCount(streak.tokens),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _busy ? null : () => _decide(rescue, keep: true),
                icon: const TokenIcon(),
                label: Text(l10n.useTokens(missed)),
              ),
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: _busy ? null : () => _decide(rescue, keep: false),
                child: Text(l10n.streakGiveUp),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
