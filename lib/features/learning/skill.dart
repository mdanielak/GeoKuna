import '../settings/app_preferences.dart';
import 'learning_types.dart';

/// Umiejętność (GLOSSARY.md): kategoria × kraj × poziom, the unit FSRS
/// schedules. The only place that knows how its stored key is built.
class Skill {
  const Skill(this.category, this.countryId, this.level);

  /// From the stored parts of a card, attempt or question.
  factory Skill.of(String topic, String countryId, String difficulty) {
    final format = SkillDifficulty.fromDb(difficulty);
    return Skill(
      topic == QuizTopic.flags.name && format.isMap
          ? SkillCategory.flagMap
          : SkillCategory.values.byName(topic),
      countryId,
      format.level,
    );
  }

  /// From a stored key `topic:countryId:format`.
  factory Skill.parse(String id) {
    final [topic, countryId, difficulty] = id.split(':');
    return Skill.of(topic, countryId, difficulty);
  }

  /// All 12 skills of a country; categories missing from the content packs
  /// (no capital or no flag) are left out.
  static List<Skill> allFor(
    String countryId, {
    bool capitals = true,
    bool flags = true,
  }) => [
    for (final category in SkillCategory.values)
      if ((category != SkillCategory.capitals || capitals) &&
          (category.storageTopic != QuizTopic.flags || flags))
        for (final level in LearningDifficulty.fixed)
          Skill(category, countryId, level),
  ];

  final SkillCategory category;
  final String countryId;

  /// A fixed level: bardzo łatwy, łatwy or normalny.
  final LearningDifficulty level;

  SkillDifficulty get format => category.difficultyFor(level);

  /// Stored key; flaga → mapa lives under `flags` with a map format.
  String get id => '${category.storageTopic.name}:$countryId:${format.name}';

  /// Hasło: kategoria × kraj, the unit Automatyczny adjusts.
  String get entryId => '${category.name}:$countryId';

  /// The same entry at higher levels; qualifying one covers this skill.
  Iterable<Skill> get stronger => LearningDifficulty.fixed
      .where((l) => l.index > level.index)
      .map((l) => Skill(category, countryId, l));

  @override
  bool operator ==(Object other) => other is Skill && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => id;
}
