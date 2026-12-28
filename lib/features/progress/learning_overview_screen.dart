import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../l10n/l10n.dart';
import '../atlas/continent.dart';
import '../learning/achievements.dart';
import '../learning/learning_progress.dart';
import '../learning/streaks.dart';
import '../learning/token_icon.dart';
import '../settings/app_preferences.dart';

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
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: continent == null
        ? AppBar(
            title: Text(context.l10n.navLearning),
            actions: [
              IconButton(
                tooltip: context.l10n.howItWorksTooltip,
                onPressed: () => context.push('/how-it-works'),
                icon: const Icon(Icons.help_outline),
              ),
            ],
          )
        : regionAppBar(
            context,
            continent: continent!,
            title: context.l10n.learningOf(continent!.label(context.l10n)),
          ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: continent == null
              ? ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    for (final region in Continent.values)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _RegionOverviewCard(region: region),
                      ),
                  ],
                )
              : _details(context, ref, continent!),
        ),
      ),
    ),
  );

  Widget _details(BuildContext context, WidgetRef ref, Continent region) => ref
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
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              _RegionSummaryCard(
                region: region,
                level: level,
                summary: areaSummary,
              ),
              const SizedBox(height: 12),
              _medalsSection(context.l10n, ref, region),
              const SizedBox(height: 12),
              _StreakRewards(region: region),
              const SizedBox(height: 12),
              Card.outlined(
                margin: EdgeInsets.zero,
                child: ExpansionTile(
                  title: Text(context.l10n.retentionTitle),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    Consumer(
                      builder: (context, ref, _) => ref
                          .watch(retentionProvider(region))
                          .when(
                            loading: () => const LinearProgressIndicator(),
                            error: (_, _) => TextButton(
                              onPressed: () =>
                                  ref.invalidate(retentionProvider(region)),
                              child: Text(context.l10n.retryLoad),
                            ),
                            data: (stats) => Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                                    padding: const EdgeInsets.only(top: 12),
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
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    '${region.label(context.l10n)} (${countries.length})',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  TextButton(
                    onPressed: () => context.push(
                      Uri(
                        path: '/progress',
                        queryParameters: {'continent': region.name},
                      ).toString(),
                    ),
                    child: Text(context.l10n.allSkills),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Card.outlined(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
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
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            onTap: () {
                              context.push(
                                Uri(
                                  path: '/progress',
                                  queryParameters: {
                                    'continent': region.name,
                                    'country': country.first.country.name,
                                  },
                                ).toString(),
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      );

  Widget _medalsSection(
    AppLocalizations l10n,
    WidgetRef ref,
    Continent region,
  ) => ref
      .watch(continentAchievementsProvider(region))
      .when(
        loading: () => Card.filled(
          margin: EdgeInsets.zero,
          child: ListTile(
            title: Text(l10n.medalsTitle),
            subtitle: const LinearProgressIndicator(),
          ),
        ),
        error: (_, _) => Card.filled(
          margin: EdgeInsets.zero,
          child: ListTile(
            title: Text(l10n.medalsTitle),
            subtitle: Text(l10n.medalsError),
          ),
        ),
        data: (achievements) {
          final earned = achievements.fold<int>(
            0,
            (total, item) => total + item.earnedMedal,
          );
          return Card.filled(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              leading: earned == maxMedalPoints
                  ? Image.asset(
                      'assets/v2/pose_summit.webp',
                      width: 40,
                      height: 40,
                      fit: BoxFit.contain,
                    )
                  : earned > 0
                  ? Image.asset(
                      'assets/v2/pose_medal.webp',
                      width: 40,
                      height: 40,
                      fit: BoxFit.contain,
                    )
                  : const Icon(Icons.workspace_premium_outlined),
              title: Text(l10n.medalsTitle),
              subtitle: Text(l10n.medalsEarned(earned, maxMedalPoints)),
              children: [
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
            ),
          );
        },
      );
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

class _RegionSummaryCard extends ConsumerWidget {
  const _RegionSummaryCard({
    required this.region,
    required this.level,
    required this.summary,
  });

  final Continent region;
  final LearningDifficulty level;
  final KnowledgeSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final map = ref
        .watch(continentAchievementsProvider(region))
        .asData
        ?.value
        .where((a) => a.topic == 'map' && a.level == level.effectiveFixed)
        .firstOrNull;
    return Card.filled(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Chip(label: Text(l10n.levelLabel(level.label(l10n)))),
            if (map != null && map.totalCount > 0)
              Chip(
                label: Text(
                  l10n.mapQualified(map.qualifiedCount, map.totalCount),
                ),
              ),
            Chip(label: Text(l10n.statusCurrentPercent(summary.percent))),
            if (summary.review > 0)
              Chip(label: Text(l10n.statusReview(summary.review))),
            if (summary.hard > 0)
              ActionChip(
                avatar: const Icon(Icons.warning_amber_rounded, size: 18),
                label: Text(l10n.statusHardCount(summary.hard)),
                onPressed: () => context.push(
                  Uri(
                    path: '/progress',
                    queryParameters: {'continent': region.name, 'hard': '1'},
                  ).toString(),
                ),
              ),
          ],
        ),
      ),
    );
  }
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
                          borderRadius: BorderRadius.circular(14),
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

/// Streak rewards of one continent as a collapsible panel matching medals.
class _StreakRewards extends ConsumerWidget {
  const _StreakRewards({required this.region});
  final Continent region;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final streak = ref.watch(continentStreakProvider(region)).asData?.value;
    final earned = streak?.earnedRewards ?? const <int>[];
    final tokens = streak?.tokens ?? 0;
    final toNext = streak == null ? tokenEveryDays : streak.daysToNextToken;
    final colors = GeoColors.of(context);
    return Card.filled(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: Icon(
          Icons.local_fire_department,
          color: earned.isNotEmpty || (streak?.current ?? 0) > 0
              ? colors.streak
              : Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        title: Text(l10n.streakRewardsTitle),
        subtitle: Text(
          l10n.streakRewardsSummary(
            l10n.daysCount(streak?.best ?? 0),
            earned.length,
            streakRewards.length,
            tokens,
            maxTokens,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              label: [
                l10n.tokensLabel(tokens, maxTokens),
                toNext == null
                    ? l10n.tokensFull
                    : l10n.tokensNext(l10n.daysCount(toNext)),
              ].join(' '),
              excludeSemantics: true,
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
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
                ],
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
