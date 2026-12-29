import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/style/app_style.dart';
import '../../app/style/atlas_parts.dart';
import '../../app/style/geo_look.dart';
import '../../app/style/trail_parts.dart';
import '../../app/theme.dart';
import '../../l10n/l10n.dart';
import '../atlas/catalog.dart';
import '../atlas/continent.dart';
import '../learning/achievements.dart';
import '../learning/learning_progress.dart';
import '../learning/learning_types.dart';
import '../learning/skill.dart';
import '../learning/streaks.dart';
import '../learning/token_icon.dart';
import '../learning/token_popup.dart';
import '../settings/app_preferences.dart';
import 'area_symbol.dart';
import 'progress_map.dart';
import 'region_progress.dart';
import 'styles/atlas_region.dart';
import 'styles/postcard_region.dart';
import 'styles/trail_region.dart';

/// A transparent practice indicator, not a claim of long-term mastery.
class KnowledgeSummary {
  KnowledgeSummary(Iterable<LearningProgressEntry> entries)
    : entries = entries.toList();
  final List<LearningProgressEntry> entries;
  int get ready => entries
      .where((e) => e.status == LearningProgressStatus.practising)
      .length;
  int get review =>
      entries.where((e) => e.status == LearningProgressStatus.review).length;
  int get unknown => entries
      .where((e) => e.status == LearningProgressStatus.insufficient)
      .length;
  int get hard => entries.where((e) => e.isHard).length;
  int get qualified => entries.where((e) => e.qualified).length;
  int get percent =>
      entries.isEmpty ? 0 : (ready * 100 / entries.length).floor();
}

String _topicLabel(AppLocalizations l10n, String topic, Continent area) =>
    switch (topic) {
      'map' => l10n.topicMap,
      'capitals' => area.capitalsLabel(l10n),
      'flags' => l10n.symbolNames(area.name),
      'flagMap' => l10n.symbolOnMap(area.name),
      _ => topic,
    };

String _medalLabel(AppLocalizations l10n, int medal) =>
    l10n.medalName(switch (medal) {
      1 => 'bronze',
      2 => 'silver',
      3 => 'gold',
      _ => 'none',
    });

class LearningOverviewScreen extends ConsumerWidget {
  const LearningOverviewScreen({super.key, this.continent});
  final Continent? continent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = GeoLook.of(context).style;
    final region = continent;
    if (region == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(context.l10n.navLearning),
          actions: [
            IconButton(
              tooltip: context.l10n.howItWorksTooltip,
              onPressed: () => context.push('/how-it-works'),
              icon: const Icon(Icons.help_outline),
            ),
          ],
        ),
        body: _page(
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              for (final region in Continent.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _RegionOverviewCard(region: region),
                ),
            ],
          ),
        ),
      );
    }
    final details = _RegionDetails(key: ValueKey(region), region: region);
    return Scaffold(
      backgroundColor: style == AppStyle.postcard
          ? GeoLook.of(context).bar
          : null,
      appBar: style == AppStyle.classic
          ? regionAppBar(
              context,
              continent: region,
              title: context.l10n.learningOf(region.label(context.l10n)),
            )
          : AppBar(
              toolbarHeight: 50,
              titleSpacing: ModalRoute.of(context)?.canPop ?? false ? 0 : 16,
              title: Text(
                region.label(context.l10n),
                style: GeoLook.of(context)
                    .title(26, color: GeoLook.of(context).onBar),
              ),
            ),
      body: switch (style) {
        AppStyle.atlas => _page(
          AtlasIndex(
            continent: region,
            onSelected: (area) =>
                context.pushReplacement('/learning/${area.name}'),
            child: details,
          ),
        ),
        AppStyle.trail => ContourPage(child: _page(details)),
        _ => _page(details),
      },
    );
  }

  Widget _page(Widget child) => SafeArea(
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: child,
      ),
    ),
  );
}

class _RegionDetails extends ConsumerStatefulWidget {
  const _RegionDetails({super.key, required this.region});
  final Continent region;

  @override
  ConsumerState<_RegionDetails> createState() => _RegionDetailsState();
}

enum _Panel { medals, streak }

class _RegionDetailsState extends ConsumerState<_RegionDetails> {
  /// Category shown on the map; „Mapa” matches the count on Today.
  var _category = SkillCategory.map;
  _Panel? _open;

  Continent get region => widget.region;

  void _openProgress(Map<String, String> filters) => context.push(
    Uri(
      path: '/progress',
      queryParameters: {'continent': region.name, ...filters},
    ).toString(),
  );

  void _openCountry(Country country) =>
      _openProgress({'country': country.name});

  @override
  Widget build(BuildContext context) => ref
      .watch(continentProgressProvider(region))
      .when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(continentProgressProvider(region)),
            child: Text(context.l10n.retryLoad),
          ),
        ),
        data: (entries) {
          final level =
              ref
                  .watch(appPreferencesProvider)
                  .asData
                  ?.value
                  .difficultyFor(region) ??
              LearningDifficulty.auto;
          final levelEntries = effectiveEntriesForLevel(entries, level);
          final areaSummary = KnowledgeSummary(levelEntries);
          final groups = <String, List<LearningProgressEntry>>{};
          for (final entry in levelEntries) {
            groups.putIfAbsent(entry.country.id, () => []).add(entry);
          }
          final countries = groups.values.toList()
            ..sort((a, b) {
              final x = KnowledgeSummary(a), y = KnowledgeSummary(b);
              final hard = y.hard.compareTo(x.hard);
              if (hard != 0) return hard;
              final review = y.review.compareTo(x.review);
              if (review != 0) return review;
              final percentage = x.percent.compareTo(y.percent);
              return percentage != 0
                  ? percentage
                  : a.first.country.name.compareTo(b.first.country.name);
            });
          final progress = _collect(
            level,
            levelEntries,
            countries,
            areaSummary,
            started: entries.any((e) => e.reviewCount > 0),
          );
          final style = GeoLook.of(context).style;
          final panel = style == AppStyle.classic
              ? null
              : GeoLook.of(context).surface;
          return ListView(
            padding: EdgeInsets.only(
              top: style == AppStyle.trail ? 0 : 12,
              bottom: 24,
            ),
            children: [
              switch (style) {
                AppStyle.atlas => AtlasRegion(progress),
                AppStyle.trail => TrailRegion(progress),
                AppStyle.postcard => PostcardRegion(progress),
                AppStyle.classic => _ClassicRegion(progress),
              },
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),
                    _rewards(),
                    const SizedBox(height: 12),
                    Card.outlined(
                      color: panel,
                      margin: EdgeInsets.zero,
                      child: ExpansionTile(
                        title: Text(context.l10n.retentionTitle),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          16,
                        ),
                        children: [
                          Consumer(
                            builder: (context, ref, _) => ref
                                .watch(retentionProvider(region))
                                .when(
                                  loading: () =>
                                      const LinearProgressIndicator(),
                                  error: (_, _) => TextButton(
                                    onPressed: () => ref.invalidate(
                                      retentionProvider(region),
                                    ),
                                    child: Text(context.l10n.retryLoad),
                                  ),
                                  data: (stats) => Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(context.l10n.retentionHelp),
                                      for (final (label, value) in [
                                        (
                                          context.l10n.retentionWeek,
                                          stats.week.label(context.l10n),
                                        ),
                                        (
                                          context.l10n.retentionMonth,
                                          stats.month.label(context.l10n),
                                        ),
                                        (
                                          context.l10n.retentionRecall,
                                          stats.recall.label(context.l10n),
                                        ),
                                        (
                                          context.l10n.retentionHelpUsed,
                                          stats.help.label(context.l10n),
                                        ),
                                        (
                                          context.l10n.retentionAfterMiss,
                                          stats.afterMiss.label(context.l10n),
                                        ),
                                        (
                                          context.l10n.retentionRepeated,
                                          stats.repeated.toString(),
                                        ),
                                      ])
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 12,
                                          ),
                                          child: Text('$label — $value'),
                                        ),
                                      const SizedBox(height: 12),
                                      Text(context.l10n.retentionNote),
                                    ],
                                  ),
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Card.outlined(
                      color: panel,
                      margin: EdgeInsets.zero,
                      clipBehavior: Clip.antiAlias,
                      child: ExpansionTile(
                        key: PageStorageKey('areas-${region.name}'),
                        title: Text(
                          context.l10n.allAreas(region.name, countries.length),
                        ),
                        children: [
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => _openProgress(const {}),
                              child: Text(context.l10n.allSkills),
                            ),
                          ),
                          for (final (index, country) in countries.indexed) ...[
                            if (index > 0) const Divider(height: 1),
                            Builder(
                              builder: (context) {
                                final summary = KnowledgeSummary(country);
                                return ListTile(
                                  minTileHeight: 56,
                                  title: Text(
                                    country.first.country.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    _countryStatus(context.l10n, summary),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${summary.percent}%',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelLarge,
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.chevron_right),
                                    ],
                                  ),
                                  onTap: () {
                                    _openCountry(country.first.country);
                                  },
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      );

  RegionProgress _collect(
    LearningDifficulty level,
    List<LearningProgressEntry> entries,
    List<List<LearningProgressEntry>> countries,
    KnowledgeSummary summary, {
    required bool started,
  }) {
    final l10n = context.l10n;
    final states = <String, AreaState>{};
    final due = <String>{};
    for (final entry in entries) {
      if (_categoryOf(entry) != _category) continue;
      states[entry.country.id] = entry.qualified
          ? AreaState.qualified
          : entry.reviewCount > 0
          ? AreaState.learning
          : AreaState.fresh;
      if (entry.status == LearningProgressStatus.review) {
        due.add(entry.country.id);
      }
    }
    return RegionProgress(
      region: region,
      category: _category,
      onCategory: (category) => setState(() => _category = category),
      countries: [for (final country in countries) country.first.country],
      states: states,
      due: due,
      // In any category, hard ones first.
      waiting: [
        for (final country in countries)
          if (country.any((e) => e.status == LearningProgressStatus.review))
            (
              country: country.first.country,
              categories: [
                for (final entry in country)
                  if (entry.status == LearningProgressStatus.review)
                    _categoryOf(entry),
              ],
            ),
      ],
      started: started,
      hard: summary.hard,
      status:
          '${l10n.levelLabel(level.label(l10n))} · '
          '${l10n.statusCurrentPercent(summary.percent)}',
      map: ref.watch(areaMapProvider(region)).asData?.value,
      openCountry: _openCountry,
      openReviews: () => _openProgress(const {'review': '1'}),
      openHard: () => _openProgress(const {'hard': '1'}),
    );
  }

  /// Medals and streak side by side; a tap unfolds the details below.
  Widget _rewards() {
    final l10n = context.l10n;
    final colors = GeoColors.of(context);
    final achievements = ref.watch(continentAchievementsProvider(region));
    final earned =
        achievements.asData?.value.fold<int>(
          0,
          (total, item) => total + item.earnedMedal,
        ) ??
        0;
    final streak = ref.watch(continentStreakProvider(region)).asData?.value;
    final days = streak?.current ?? 0;
    void toggle(_Panel panel) =>
        setState(() => _open = _open == panel ? null : panel);
    final cards = [
      _RewardCard(
        icon: earned > 0
            ? Image.asset(
                earned == maxMedalPoints
                    ? 'assets/v2/pose_summit.webp'
                    : 'assets/v2/pose_medal.webp',
                fit: BoxFit.contain,
              )
            : const Icon(Icons.workspace_premium_outlined, size: 30),
        title: l10n.medalsCard,
        value: achievements.hasError
            ? l10n.medalsError
            : l10n.tokensOf(earned, maxMedalPoints),
        open: _open == _Panel.medals,
        onTap: () => toggle(_Panel.medals),
      ),
      _RewardCard(
        icon: Icon(
          Icons.local_fire_department,
          size: 30,
          color: days > 0 || (streak?.earnedRewards.isNotEmpty ?? false)
              ? colors.streak
              : GeoLook.of(context).mutedInk,
        ),
        title: l10n.streakCard,
        value: l10n.daysCount(days),
        open: _open == _Panel.streak,
        onTap: () => toggle(_Panel.streak),
      ),
    ];
    final large = MediaQuery.textScalerOf(context).scale(10) > 14;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (large) ...[
          cards.first,
          const SizedBox(height: 8),
          cards.last,
        ] else
          Row(
            spacing: 10,
            children: [for (final card in cards) Expanded(child: card)],
          ),
        if (_open != null) ...[
          const SizedBox(height: 8),
          Card.outlined(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: switch (_open!) {
              _Panel.medals => _MedalDetails(
                region: region,
                achievements: achievements.asData?.value ?? const [],
                earned: earned,
              ),
              _Panel.streak => _StreakDetails(streak: streak),
            },
          ),
        ],
      ],
    );
  }
}

SkillCategory _categoryOf(LearningProgressEntry entry) =>
    Skill.of(entry.topic, entry.country.id, entry.difficulty).category;

/// The classic style: the map with its legend and the list of reviews.
class _ClassicRegion extends StatelessWidget {
  const _ClassicRegion(this.progress);
  final RegionProgress progress;

  Continent get region => progress.region;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _map(context),
        if (progress.started) ...[
          const SizedBox(height: 16),
          _toReview(context),
        ],
      ],
    ),
  );

  Widget _map(BuildContext context) {
    final l10n = context.l10n;
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: GeoTheme.mutedInk);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: 8,
            children: [
              for (final category in SkillCategory.values)
                ChoiceChip(
                  label: Text(categoryLabel(l10n, category, region)),
                  selected: category == progress.category,
                  showCheckmark: false,
                  onSelected: (_) => progress.onCategory(category),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          color: GeoTheme.ivory,
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                container: true,
                image: true,
                label: progress.spoken(l10n),
                child: LayoutBuilder(
                  builder: (context, constraints) => SizedBox(
                    height: ProgressMap.heightFor(region, constraints.maxWidth),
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
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: ExcludeSemantics(
                  child: Wrap(
                    alignment: WrapAlignment.spaceAround,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      for (final (n, name, state) in progress.legend(l10n))
                        _LegendItem(count: n, name: name, state: state),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                child: Text(
                  '${progress.status}\n'
                  '${l10n.progressMapHint(region.name)}',
                  textAlign: TextAlign.center,
                  style: muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _toReview(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.toReviewTitle,
                style: GeoLook.classic
                    .heading(Theme.of(context).textTheme.titleMedium)
                    ?.copyWith(fontSize: 18),
              ),
            ),
            if (progress.hard > 0)
              ActionChip(
                avatar: const Icon(Icons.warning_amber_rounded, size: 18),
                label: Text(l10n.statusHardCount(progress.hard)),
                onPressed: progress.openHard,
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (progress.waiting.isEmpty)
          Text(l10n.toReviewNone)
        else
          Card(
            margin: EdgeInsets.zero,
            color: GeoTheme.ivory,
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, area)
                    in progress.waiting.take(3).indexed) ...[
                  if (index > 0) const Divider(height: 1),
                  ListTile(
                    leading: AreaSymbol(
                      progress.map?.flags[area.country.id],
                      framed: region != Continent.poland,
                    ),
                    title: Text(
                      area.country.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(progress.waitingFor(l10n, area)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => progress.openCountry(area.country),
                  ),
                ],
                if (progress.waiting.length > 3) ...[
                  const Divider(height: 1),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: const RoundedRectangleBorder(),
                    ),
                    onPressed: progress.openReviews,
                    child: Text(l10n.showAll(progress.waiting.length)),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.count, required this.name, this.state});
  final int count;
  final String name;

  /// Null for the review dot.
  final AreaState? state;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$count',
          style: GeoLook.classic
              .heading(text.titleLarge)
              ?.copyWith(height: 1.1),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: state?.color ?? ProgressMap.dueColor,
                shape: state == null ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: state == null ? null : BorderRadius.circular(3),
                border: Border.all(
                  color: GeoTheme.ink,
                  width: state == null ? 1.5 : .8,
                ),
              ),
            ),
            Text(name, style: text.bodySmall),
          ],
        ),
      ],
    );
  }
}

class _RewardCard extends StatelessWidget {
  const _RewardCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.open,
    required this.onTap,
  });
  final Widget icon;
  final String title, value;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      expanded: open,
      child: Card(
        margin: EdgeInsets.zero,
        color: GeoLook.of(context).surface,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            child: Row(
              children: [
                SizedBox.square(dimension: 36, child: icon),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GeoLook.of(context).heading(text.titleMedium),
                      ),
                      Text(value, style: text.bodySmall),
                    ],
                  ),
                ),
                Icon(open ? Icons.expand_less : Icons.expand_more, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MedalDetails extends StatelessWidget {
  const _MedalDetails({
    required this.region,
    required this.achievements,
    required this.earned,
  });
  final Continent region;
  final List<CategoryAchievement> achievements;
  final int earned;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(l10n.medalsEarned(earned, maxMedalPoints)),
        ),
        for (final topic in ['map', 'capitals', 'flags', 'flagMap'])
          ExpansionTile(
            key: PageStorageKey('medals-$topic-${region.name}'),
            title: Text(_topicLabel(l10n, topic, region)),
            children: [
              for (final level in achievements.where(
                (achievement) => achievement.topic == topic,
              ))
                ListTile(
                  leading: level.earnedMedal == 0
                      ? const Icon(Icons.workspace_premium_outlined)
                      : Image.asset(
                          'assets/v2/medal_${const ['braz', 'srebro', 'zloto'][level.earnedMedal - 1]}.webp',
                          width: 36,
                          height: 36,
                          cacheWidth: 108,
                        ),
                  title: Text(
                    '${level.level.label(l10n)} · ${_medalLabel(l10n, level.earnedMedal)}',
                  ),
                  subtitle: Text(
                    [
                      l10n.areasQualified(
                        level.qualifiedCount,
                        level.totalCount,
                        region.name,
                      ),
                      if (level.inheritedCount > 0)
                        l10n.fromHarderLevel(level.inheritedCount),
                    ].join(' · '),
                  ),
                  trailing: Text('${level.percent}%'),
                ),
            ],
          ),
      ],
    );
  }
}

/// Record, tokens and rewards of the region's streak.
class _StreakDetails extends StatelessWidget {
  const _StreakDetails({required this.streak});
  final StreakSummary? streak;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final streak = this.streak;
    final earned = streak?.earnedRewards ?? const <int>[];
    final tokens = streak?.tokens ?? 0;
    final toNext = streak == null ? tokenEveryDays : streak.daysToNextToken;
    final colors = GeoColors.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.streakRewardsSummary(
              l10n.daysCount(streak?.best ?? 0),
              earned.length,
              streakRewards.length,
              tokens,
              maxTokens,
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              label: [
                l10n.tokensLabel(tokens, maxTokens),
                toNext == null
                    ? l10n.tokensFull
                    : l10n.tokensNext(l10n.daysCount(toNext)),
              ].join(' '),
              button: true,
              onTap: () =>
                  showTokenPopup(context, tokens: tokens, earned: false),
              excludeSemantics: true,
              child: InkWell(
                onTap: () =>
                    showTokenPopup(context, tokens: tokens, earned: false),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runAlignment: WrapAlignment.center,
                    spacing: 4,
                    children: [
                      Text(l10n.tokensHeading),
                      for (var i = 0; i < tokens; i++) const TokenIcon(),
                      Text(
                        [
                          l10n.tokensOf(tokens, maxTokens),
                          toNext == null
                              ? l10n.tokensFullShort
                              : l10n.tokensNextShort(l10n.daysCount(toNext)),
                        ].join(' · '),
                      ),
                      Icon(
                        Icons.info_outline,
                        size: 18,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final days in streakRewards)
                  Semantics(
                    label: earned.contains(days)
                        ? l10n.rewardEarned(days)
                        : l10n.rewardNotEarned(days),
                    excludeSemantics: true,
                    child: Chip(
                      backgroundColor: earned.contains(days)
                          ? colors.triviaContainer
                          : null,
                      avatar: Icon(
                        earned.contains(days)
                            ? Icons.local_fire_department
                            : Icons.local_fire_department_outlined,
                        color: earned.contains(days)
                            ? colors.streak
                            : Theme.of(context).colorScheme.outline,
                      ),
                      label: Text('$days'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _countryStatus(AppLocalizations l10n, KnowledgeSummary summary) {
  final total = summary.entries.length;
  final hard = summary.hard > 0;
  if (hard || summary.review > 0) {
    return [
      if (hard) l10n.statusHard,
      summary.review > 0
          ? l10n.statusReview(summary.review)
          : l10n.statusCurrent(summary.ready, total),
    ].join(' · ');
  }
  if (total > 0 && summary.ready == total) return l10n.statusAllCurrent;
  if (summary.ready > 0) return l10n.statusCurrent(summary.ready, total);
  return l10n.statusNotPractised;
}

/// Region progress card with an explicit learning status, medals and streak.
class _RegionOverviewCard extends ConsumerWidget {
  const _RegionOverviewCard({required this.region});
  final Continent region;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = GeoColors.of(context);
    return ref
        .watch(continentProgressProvider(region))
        .when(
          loading: () => Card.filled(
            margin: EdgeInsets.zero,
            child: ListTile(
              title: Text(region.label(l10n)),
              subtitle: const LinearProgressIndicator(),
            ),
          ),
          error: (_, _) => Card.filled(
            margin: EdgeInsets.zero,
            child: ListTile(
              title: Text(region.label(l10n)),
              subtitle: Text(l10n.progressLoadError),
              trailing: IconButton(
                tooltip: l10n.retryLoad,
                onPressed: () =>
                    ref.invalidate(continentProgressProvider(region)),
                icon: const Icon(Icons.refresh),
              ),
            ),
          ),
          data: (entries) {
            final level =
                ref
                    .watch(appPreferencesProvider)
                    .asData
                    ?.value
                    .difficultyFor(region) ??
                LearningDifficulty.auto;
            final summary = KnowledgeSummary(
              effectiveEntriesForLevel(entries, level),
            );
            final achievements = ref
                .watch(continentAchievementsProvider(region))
                .asData
                ?.value;
            final map = achievements
                ?.where(
                  (a) => a.topic == 'map' && a.level == level.effectiveFixed,
                )
                .firstOrNull;
            final earned = achievements?.fold<int>(
              0,
              (total, item) => total + item.earnedMedal,
            );
            final streak = ref
                .watch(continentStreakProvider(region))
                .asData
                ?.value;
            final streakRewardsEarned = streak?.earnedRewards.length ?? 0;
            final statusParts = [
              if (map != null && map.totalCount > 0)
                l10n.mapQualified(map.qualifiedCount, map.totalCount),
              if (summary.entries.isNotEmpty)
                l10n.statusCurrent(summary.ready, summary.entries.length),
              if (summary.review > 0) l10n.statusReview(summary.review),
              if (summary.hard > 0) l10n.statusHardCount(summary.hard),
            ];
            final started =
                entries.any((entry) => entry.reviewCount > 0 || entry.isHard) ||
                (earned ?? 0) > 0 ||
                (streak?.best ?? 0) > 0 ||
                (map?.qualifiedCount ?? 0) > 0;
            final mastered =
                summary.entries.isNotEmpty &&
                summary.qualified == summary.entries.length &&
                summary.review == 0 &&
                summary.hard == 0;
            final nextDue = mastered
                ? summary.entries
                      .map((entry) => entry.due)
                      .nonNulls
                      .fold<DateTime?>(
                        null,
                        (first, due) =>
                            first == null || due.isBefore(first) ? due : first,
                      )
                : null;

            return Card.filled(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => context.push('/learning/${region.name}'),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(
                            GeoLook.of(context).corner(14),
                          ),
                          child: SizedBox(
                            width: 56,
                            height: 64,
                            child: Image(
                              image: ResizeImage(
                                AssetImage(
                                  'assets/v2/banner_${region.artId}_1.webp',
                                ),
                                width: 168,
                              ),
                              fit: BoxFit.cover,
                              alignment: const Alignment(0, -.25),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Wrap(
                                    spacing: 8,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        region.label(l10n),
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      // Only a level other than the default
                                      // is worth repeating on every card.
                                      if (!level.isAuto)
                                        Text(
                                          level.label(l10n),
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right, size: 22),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              started
                                  ? mastered
                                        ? [
                                            l10n.mastered,
                                            if (nextDue != null)
                                              l10n.nextReviewOn(
                                                MaterialLocalizations.of(
                                                  context,
                                                ).formatMediumDate(
                                                  nextDue.toLocal(),
                                                ),
                                              ),
                                          ].join(' · ')
                                        : statusParts.join(' · ')
                                  : l10n.notStarted,
                              style: theme.textTheme.bodySmall,
                            ),
                            if (started) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 12,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if ((earned ?? 0) > 0)
                                    Semantics(
                                      label: l10n.medalsLabel(
                                        earned!,
                                        maxMedalPoints,
                                      ),
                                      excludeSemantics: true,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.workspace_premium_outlined,
                                            size: 16,
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              l10n.medalsShort(
                                                earned,
                                                maxMedalPoints,
                                              ),
                                              style:
                                                  theme.textTheme.labelMedium,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (streakRewardsEarned > 0 ||
                                      (streak?.current ?? 0) > 0)
                                    Semantics(
                                      label: [
                                        l10n.streakRewardsLabel(
                                          streakRewardsEarned,
                                          streakRewards.length,
                                        ),
                                        if ((streak?.current ?? 0) > 0)
                                          l10n.streakCurrentLabel(
                                            l10n.daysCount(streak!.current),
                                          ),
                                      ].join(', '),
                                      excludeSemantics: true,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.local_fire_department,
                                            size: 16,
                                            color: colors.streak,
                                          ),
                                          const SizedBox(width: 3),
                                          Flexible(
                                            child: Text(
                                              [
                                                l10n.streakShort(
                                                  streakRewardsEarned,
                                                  streakRewards.length,
                                                ),
                                                if ((streak?.current ?? 0) > 0)
                                                  l10n.daysCount(
                                                    streak!.current,
                                                  ),
                                              ].join(' · '),
                                              style:
                                                  theme.textTheme.labelMedium,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
  }
}
