import '../settings/app_preferences.dart';

/// Quiz topic stored in `sessions.topic`, `attempts.topic` and skill IDs.
enum QuizTopic {
  map,
  capitals,
  flags,
  daily;

  static QuizTopic fromDb(String value) => values.byName(value);
}

/// Achievement / medal category; `flagMap` maps to `flags` in storage.
enum SkillCategory {
  map,
  capitals,
  flags,
  flagMap;

  static const all = values;

  QuizTopic get storageTopic => switch (this) {
    SkillCategory.map => QuizTopic.map,
    SkillCategory.capitals => QuizTopic.capitals,
    SkillCategory.flags || SkillCategory.flagMap => QuizTopic.flags,
  };

  SkillDifficulty difficultyFor(LearningDifficulty level) => switch (this) {
    SkillCategory.map ||
    SkillCategory.flagMap => switch (level.effectiveFixed) {
      LearningDifficulty.veryEasy => SkillDifficulty.mapVeryEasy,
      LearningDifficulty.easy => SkillDifficulty.mapEasy,
      _ => SkillDifficulty.map,
    },
    SkillCategory.capitals ||
    SkillCategory.flags => switch (level.effectiveFixed) {
      LearningDifficulty.veryEasy => SkillDifficulty.choice,
      LearningDifficulty.easy => SkillDifficulty.firstLetter,
      _ => SkillDifficulty.write,
    },
  };
}

/// Difficulty / format stored in `memory_cards.difficulty` and skill IDs.
enum SkillDifficulty {
  map,
  mapEasy,
  mapVeryEasy,
  choice,
  firstLetter,
  write;

  static SkillDifficulty fromDb(String value) => values.byName(value);

  bool get isMap => this == map || this == mapEasy || this == mapVeryEasy;

  /// Formats where a first correct answer is unaided recall, not recognition.
  bool get isRecall => this == write || this == map;

  LearningDifficulty get level => switch (this) {
    choice || mapVeryEasy => LearningDifficulty.veryEasy,
    firstLetter || mapEasy => LearningDifficulty.easy,
    write || map => LearningDifficulty.normal,
  };
}

/// Origin of a review stored in `memory_reviews.origin`.
enum ReviewOrigin {
  daily,
  manual,
  retry,
  scaffold,
  contrast,
  control,
  placement,
  assisted,
  recognition,
  autoDemoted,

  /// „Przećwicz dzisiejsze błędy”: graded like a hand-picked training.
  errors;

  static ReviewOrigin fromDb(String value) => values.byName(value);

  bool get isPractice =>
      this == retry ||
      this == scaffold ||
      this == contrast ||
      this == assisted ||
      this == recognition;
}

const mapDifficulties = ['mapVeryEasy', 'mapEasy', 'map'];

String mapDifficultyFor(LearningDifficulty level) =>
    SkillCategory.map.difficultyFor(level).name;
