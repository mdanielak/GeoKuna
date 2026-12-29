import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/style/geo_look.dart';
import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../core/database/database.dart';
import '../../../l10n/l10n.dart';
import '../../atlas/catalog.dart';
import '../../atlas/country_map.dart';
import '../../settings/app_preferences.dart';
import '../answer_consequences.dart';
import '../country_trivia.dart';
import '../learning_session.dart';
import '../memory.dart';
import 'flag_frame.dart';
import 'quiz_shared_widgets.dart';

class MapQuizView extends ConsumerStatefulWidget {
  const MapQuizView({
    super.key,
    required this.catalog,
    required this.session,
    required this.selected,
    required this.attempt,
    required this.busy,
    required this.questionLabel,
    required this.trivia,
    required this.onSelected,
    required this.onNext,
  });

  final Catalog catalog;
  final LearningSession session;
  final String? selected;
  final Attempt? attempt;
  final bool busy;
  final String questionLabel;
  final CountryTriviaFact? trivia;
  final ValueChanged<String> onSelected;
  final VoidCallback onNext;

  @override
  ConsumerState<MapQuizView> createState() => _MapQuizViewState();
}

class _MapQuizViewState extends ConsumerState<MapQuizView> {
  final _panelKey = GlobalKey();

  /// Map height covered by the answer panel; null until it is laid out, so
  /// the map frames the answer in the part that stays visible.
  double? _panelInset;

  void _measurePanel() {
    if (!mounted) return;
    final height = widget.attempt == null
        ? null
        : _panelKey.currentContext?.size?.height;
    final inset = height == null ? null : height + 12;
    if (inset != _panelInset) setState(() => _panelInset = inset);
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measurePanel());
    final MapQuizView(
      :catalog,
      :session,
      :selected,
      :attempt,
      :busy,
      :questionLabel,
      :trivia,
      :onSelected,
      :onNext,
    ) = widget;
    final l10n = context.l10n;
    final difficulty = session.difficultyNameAt(session.index);
    final supportLevel = switch (difficulty) {
      'mapVeryEasy' => 'veryEasy',
      'mapEasy' => 'easy',
      _ => 'normal',
    };
    final quizSeed = '${session.row.id}:${session.index}';
    final textTheme = Theme.of(context).textTheme;
    final colors = GeoColors.of(context);
    final progress =
        (session.index + (attempt != null ? 1 : 0)) / session.countryIds.length;
    final foundLater =
        attempt != null &&
        attempt.correct &&
        !session.isFirstTryCorrectAt(session.index);

    // The question sits above the map so it never covers countries or labels.
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                questionLabel,
                style: textTheme.labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              if (session.isAutoEasierAt(session.index))
                AutoEasierChip(
                  countryName: session.isFlagAt(session.index)
                      ? null
                      : catalog.country(session.targetId).name,
                ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            borderRadius: BorderRadius.circular(6),
          ),
          const SizedBox(height: 8),
          if (session.isFlagAt(session.index))
            Row(
              children: [
                FlagFrame(
                  assetPath: session.flagQuestionAt(session.index).assetPath,
                  semanticLabel: l10n.symbolToRecognise(
                    ref.watch(selectedContinentProvider).name,
                  ),
                  height: 76,
                  maxWidth: 128,
                  padding: 6,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.pointToArea(ref.watch(selectedContinentProvider).name),
                    style: textTheme.titleLarge,
                  ),
                ),
              ],
            )
          else
            Text(
              catalog.country(session.targetId).locationQuestion(l10n),
              style: textTheme.headlineSmall,
            ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: CountryMap(
                  key: ValueKey('${session.row.id}:${session.index}'),
                  catalog: catalog,
                  appearance:
                      ref
                          .watch(appPreferencesProvider)
                          .asData
                          ?.value
                          .appearance ??
                      MapAppearance.relief,
                  quizMode: true,
                  selectedId: selected,
                  correctId: attempt == null ? null : session.targetId,
                  wrongCountryIds: session.currentMapGuesses
                      .where((guess) => !guess.correct)
                      .map((guess) => guess.selectedCountryId)
                      .toSet(),
                  targetId: session.targetId,
                  supportLevel: supportLevel,
                  questionSeed: quizSeed,
                  revealId:
                      attempt != null &&
                          (!attempt.correct || foundLater) &&
                          _panelInset != null
                      ? session.targetId
                      : null,
                  locked: attempt != null || busy,
                  revealBottomInset: _panelInset ?? 0,
                  onSelected: onSelected,
                ),
              ),
              if (attempt != null ||
                  session.currentMapGuesses.isNotEmpty ||
                  session.assistedIndices.contains(session.index))
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: SafeArea(
                    top: false,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: 680,
                          maxHeight: MediaQuery.sizeOf(context).height * .44,
                        ),
                        child: Card.filled(
                          key: _panelKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Flexible(
                                child: SingleChildScrollView(
                                  padding: EdgeInsets.fromLTRB(
                                    12,
                                    12,
                                    12,
                                    attempt == null ? 12 : 0,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (attempt != null) ...[
                                        Semantics(
                                          liveRegion: true,
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 12,
                                            ),
                                            child:
                                                attempt.correct && !foundLater
                                                ? Container(
                                                    padding:
                                                        const EdgeInsets.all(
                                                          12,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: colors
                                                          .correctContainer,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            14,
                                                          ),
                                                    ),
                                                    child: Row(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Icon(
                                                          Icons
                                                              .check_circle_outline,
                                                          color: colors
                                                              .onCorrectContainer,
                                                        ),
                                                        const SizedBox(
                                                          width: 10,
                                                        ),
                                                        Expanded(
                                                          child: Text(
                                                            _feedback(
                                                              catalog,
                                                              session,
                                                            ),
                                                            style: TextStyle(
                                                              color: colors
                                                                  .onCorrectContainer,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  )
                                                : _GuessSummary(
                                                    catalog: catalog,
                                                    session: session,
                                                  ),
                                          ),
                                        ),
                                        InsightNote(
                                          catalog: catalog,
                                          session: session,
                                        ),
                                        if (trivia != null) ...[
                                          TriviaCard(text: trivia.text),
                                          const SizedBox(height: 12),
                                        ],
                                      ] else ...[
                                        if (session
                                            .currentMapGuesses
                                            .isNotEmpty)
                                          Semantics(
                                            liveRegion: true,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 10,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: colors.wrongContainer,
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      GeoLook.of(context)
                                                          .corner(12),
                                                    ),
                                              ),
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons.touch_app_outlined,
                                                    size: 20,
                                                    color:
                                                        colors.onWrongContainer,
                                                  ),
                                                  const SizedBox(width: 10),
                                                  Expanded(
                                                    child: Text(
                                                      l10n.pointedTriesLeft(
                                                        catalog
                                                            .country(
                                                              session
                                                                  .currentMapGuesses
                                                                  .last
                                                                  .selectedCountryId,
                                                            )
                                                            .name,
                                                        3 -
                                                            session
                                                                .currentMapGuesses
                                                                .length,
                                                      ),
                                                      style: TextStyle(
                                                        color: colors
                                                            .onWrongContainer,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        if (session.assistedIndices.contains(
                                          session.index,
                                        ))
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 6,
                                            ),
                                            child: Text(l10n.withHelpNotScored),
                                          ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              // Outside the scroll view: always within reach.
                              if (attempt != null)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    12,
                                    0,
                                    12,
                                    12,
                                  ),
                                  child: FilledButton(
                                    onPressed: busy ? null : onNext,
                                    child: Text(
                                      session.index ==
                                              session.countryIds.length - 1
                                          ? l10n.seeResult
                                          : l10n.nextQuestion,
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
            ],
          ),
        ),
      ],
    );
  }

  String _feedback(Catalog catalog, LearningSession session) {
    final l10n = context.l10n;
    final result = l10n.mapCorrect(catalog.country(session.targetId).name);
    return session.assistedIndices.contains(session.index)
        ? '${l10n.withHelpNotScored}\n$result'
        : result;
  }
}

/// After any wrong guess: the countries wrongly pointed at, then the answer.
class _GuessSummary extends StatelessWidget {
  const _GuessSummary({required this.catalog, required this.session});
  final Catalog catalog;
  final LearningSession session;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = GeoColors.of(context);
    final wrong = {
      for (final guess in session.currentMapGuesses)
        if (!guess.correct) guess.selectedCountryId,
    };
    if (wrong.isEmpty) wrong.add(session.currentAttempt!.answer);
    final textTheme = Theme.of(context).textTheme;
    Widget line(IconData icon, Color color, String label, String names) => Row(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: textTheme.bodyMedium?.copyWith(height: 1.2)),
              Text(
                names,
                style: textTheme.titleMedium?.copyWith(
                  color: color,
                  fontSize: 18,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (session.assistedIndices.contains(session.index))
          Text(l10n.withHelpNotScored),
        if (session.currentAttempt!.correct)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              l10n.foundOnTry(session.currentMapGuesses.length),
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        line(
          Icons.cancel_outlined,
          colors.onWrongContainer,
          wrong.length > 1 ? l10n.yourChoices : l10n.yourChoice,
          wrong.map((id) => catalog.country(id).name).join(', '),
        ),
        const SizedBox(height: 6),
        line(
          Icons.check_circle_outline,
          colors.onCorrectContainer,
          l10n.correctAnswerLabel,
          catalog.country(session.targetId).name,
        ),
      ],
    );
  }
}

/// Short learning hints after an answer: recovery of a hard country and a
/// pair that keeps being confused. Shown below the feedback, never blocking.
class InsightNote extends StatelessWidget {
  const InsightNote({super.key, required this.catalog, required this.session});
  final Catalog catalog;
  final LearningSession session;

  @override
  Widget build(BuildContext context) {
    final insight = session.insight;
    if (insight == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final practice = session.isPracticeAt(session.index);
    final lines = [
      if (insight.autoNotice case final notice?)
        autoLevelNoticeText(l10n, notice),
      if (!practice) ...[
        if (insight.recovery case final done?)
          done >= recoveryTarget
              ? l10n.recoveryDone(done, recoveryTarget)
              : l10n.recoveryOpen(done, recoveryTarget),
        if (insight.confusedWithId case final other?)
          l10n.repeatedMixUpMap(catalog.country(other).name),
        if (insight.confusedWithName case final otherName?)
          l10n.repeatedMixUp(otherName),
      ],
    ];
    if (lines.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.insights_outlined, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(lines.join('\n'))),
        ],
      ),
    );
  }
}
