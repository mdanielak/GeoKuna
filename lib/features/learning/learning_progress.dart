import '../../l10n/l10n.dart';
import '../atlas/catalog.dart';
import '../atlas/continent.dart';
import '../settings/app_preferences.dart';
import 'learning_types.dart';
import 'skill.dart';

// These describe observed practice, never a percentage of mastered geography.
enum LearningProgressStatus {
  review,
  practising,
  insufficient;

  String label(AppLocalizations l10n) => l10n.progressStatus(name);
}

class LearningProgressEntry {
  const LearningProgressEntry({
    required this.id,
    required this.country,
    required this.topic,
    required this.difficulty,
    required this.status,
    required this.reviewCount,
    required this.due,
    required this.lastReview,
    this.qualified = false,
    this.recoveryProgress,
  });
  final String id;
  final Country country;
  final String topic;
  final String difficulty;
  final LearningProgressStatus status;
  final int reviewCount;
  final DateTime? due;
  final DateTime? lastReview;

  /// True once qualified for medals (2+ delayed applied hits without miss).
  final bool qualified;

  /// Consecutive graded hits since the latest miss (0–2) while recovering.
  final int? recoveryProgress;

  bool get isHard => recoveryProgress != null;

  String get skillKey => '$topic:$difficulty';
  Continent get _area => Continent.ofArea(country.id);
  String skillLabel(AppLocalizations l10n) => topic == 'flags'
      ? [
          _area.symbolLabel(l10n),
          switch (difficulty) {
            'map' => l10n.skillAreaOnMap(_area.name),
            'mapEasy' => l10n.skillMapEasyShort,
            'mapVeryEasy' => l10n.skillMapVeryEasyShort,
            'choice' => l10n.skillChooseArea(_area.name),
            'firstLetter' => l10n.skillFirstLetter,
            _ => l10n.skillWrite,
          },
        ].join(' · ')
      : switch (difficulty) {
          'map' => l10n.topicMap,
          'mapEasy' => l10n.skillMapEasy,
          'mapVeryEasy' => l10n.skillMapVeryEasy,
          'choice' => '${_area.capitalSubject(l10n)} · ${l10n.skillChoice}',
          'firstLetter' =>
            '${_area.capitalSubject(l10n)} · ${l10n.skillFirstLetter}',
          'write' => '${_area.capitalSubject(l10n)} · ${l10n.skillWrite}',
          _ => difficulty,
        };
}

/// Collapses the 12 per-country FSRS skills down to the categories for
/// [level], inheriting stronger levels downward (Normal -> Easy -> VeryEasy)
/// just like medals do.
List<LearningProgressEntry> effectiveEntriesForLevel(
  Iterable<LearningProgressEntry> entries,
  LearningDifficulty level,
) {
  final target = level.effectiveFixed;
  final grouped = <(String, String), List<LearningProgressEntry>>{};
  for (final entry in entries) {
    final diff = SkillDifficulty.fromDb(entry.difficulty);
    if (diff.level.index < target.index) continue;
    final category = Skill.of(
      entry.topic,
      entry.country.id,
      entry.difficulty,
    ).category.name;
    grouped.putIfAbsent((entry.country.id, category), () => []).add(entry);
  }
  int rank(LearningProgressStatus s) => switch (s) {
    LearningProgressStatus.practising => 2,
    LearningProgressStatus.review => 1,
    LearningProgressStatus.insufficient => 0,
  };
  return [
    for (final group in grouped.values)
      (() {
        final base = group.firstWhere(
          (e) => SkillDifficulty.fromDb(e.difficulty).level == target,
          orElse: () => group.first,
        );
        final best = group.reduce(
          (a, b) => rank(b.status) > rank(a.status) ? b : a,
        );
        return LearningProgressEntry(
          id: base.id,
          country: base.country,
          topic: base.topic,
          difficulty: base.difficulty,
          status: best.status,
          reviewCount: best.reviewCount,
          due: best.due,
          lastReview: best.lastReview,
          qualified: group.any((e) => e.qualified),
          recoveryProgress: base.recoveryProgress,
        );
      })(),
  ];
}
