import '../settings/app_preferences.dart';
import 'auto_level.dart';
import 'learning_types.dart';

/// What one graded answer („oceniona odpowiedź”, GLOSSARY.md) changes in
/// learning: the review origin FSRS sees, whether Automatyczny takes a step,
/// and whether the question comes back later in the series.
///
/// The single place for these rules; persistence lives in the repository.
class AnswerConsequences {
  /// [questionOrigin]: the question's origin in its series. [autoMode]: the
  /// area runs Automatyczny or the question is an easier Automatyczny card.
  /// [withHelp]: the map showed the answer before grading.
  AnswerConsequences.decide({
    required ReviewOrigin questionOrigin,
    required bool isDaily,
    required bool practice,
    required bool autoMode,
    required bool correct,
    bool withHelp = false,
  }) : origin = withHelp ? ReviewOrigin.assisted : questionOrigin,
       stepsAutoLevel =
           autoMode && !withHelp && questionOrigin != ReviewOrigin.contrast,
       queuesRetry = !correct && !withHelp && isDaily && !practice;

  final ReviewOrigin origin;
  final bool stepsAutoLevel;
  final bool queuesRetry;
}

/// Feedback line for the Automatyczny step stored with a review.
String? autoLevelNotice(String? event, String? levelName) {
  final step = AutoLevelEvent.values.asNameMap()[event];
  if (step == null || levelName == null) return null;
  final level = AutoLevelStore.parseLevel(levelName);
  return switch (step) {
    AutoLevelEvent.demoted => 'Następnym razem łatwiej.',
    AutoLevelEvent.promoted => 'Wracasz do poziomu ${level.label}.',
    // A hit below normal that did not promote: promotion needs
    // [autoPromoteAfterHits] (2) in a row, so one more is enough.
    AutoLevelEvent.hit when level != LearningDifficulty.normal =>
      'Jeszcze 1 trafienie — wrócisz do poziomu ${level.harder.label}.',
    AutoLevelEvent.hit || AutoLevelEvent.miss => null,
  };
}
