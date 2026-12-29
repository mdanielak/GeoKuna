import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/style/geo_look.dart';
import '../../../app/theme.dart';
import '../../../core/database/database.dart';
import '../../../l10n/l10n.dart';
import '../../atlas/catalog.dart';
import '../../atlas/continent.dart';
import '../learning_session.dart';
import '../learning_types.dart';
import '../mascot_feedback.dart';
import '../streaks.dart';
import '../token_icon.dart';
import '../token_popup.dart';

class QuizSummaryView extends ConsumerWidget {
  const QuizSummaryView({
    super.key,
    required this.catalog,
    required this.session,
    required this.daily,
  });

  final Catalog catalog;
  final LearningSession session;
  final bool daily;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final kind = daily ? 'expedition' : 'quiz';
    final confirmedCount = session.attempts.length;
    final isPartial = confirmedCount < session.countryIds.length;
    final scoredAttempts = session.scoredAttempts;
    final retryCount = session.attempts
        .where((a) => session.isPracticeAt(a.questionIndex))
        .length;
    final isChoiceOnly = List.generate(
      session.countryIds.length,
      (index) =>
          session.difficultyNameAt(index) == 'choice' &&
          (session.topicAt(index) == 'capitals' ||
              session.topicAt(index) == 'flags'),
    ).every((isChoice) => isChoice);
    final scoreCount = scoredAttempts.length;
    final correctScoredCount = session.correctCount;
    final mascotFeedback = quizMascotFeedback(
      l10n,
      completedAllQuestions: !isPartial,
      choiceOnly: isChoiceOnly && scoreCount == 0,
      scoredAttempts: scoreCount,
      correctCount: correctScoredCount,
      seed: session.row.id,
    );
    return TokenCelebration(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 8),
              Text(
                isPartial
                    ? l10n.summaryPartial(kind)
                    : session.isErrorsPractice
                    ? l10n.summaryErrors
                    : l10n.summaryDone(kind),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                textAlign: TextAlign.center,
                isChoiceOnly
                    ? l10n.summaryChoice(correctScoredCount, scoreCount)
                    : isPartial
                    ? confirmedCount == 0
                          ? l10n.summaryNothing
                          : [
                              l10n.summaryAnswered(
                                confirmedCount,
                                session.countryIds.length,
                              ),
                              l10n.summaryScore(correctScoredCount, scoreCount),
                            ].join('\n')
                    : l10n.summaryScore(correctScoredCount, scoreCount),
              ),
              const SizedBox(height: 16),
              // One centred column: title, result, then the kuna's reaction.
              QuizMascotFeedbackView(feedback: mascotFeedback),
              if (ref.watch(streakProvider).asData?.value.rewardToday
                  case final days?) ...[
                const SizedBox(height: 16),
                _StreakReward(days: days),
              ] else if (ref.watch(streakProvider).asData?.value.current
                  case final days? when days > 0) ...[
                const SizedBox(height: 16),
                _StreakDays(
                  days: days,
                  continent: ref.watch(selectedContinentProvider),
                ),
              ],
              if (ref.watch(streakProvider).asData?.value case final streak?
                  when streak.tokenEarnedToday) ...[
                const SizedBox(height: 12),
                _TokenEarned(tokens: streak.tokens),
              ],
              if (retryCount > 0) ...[
                const SizedBox(height: 8),
                Text(l10n.summaryPractice(retryCount)),
              ],
              if (session.assistedIndices.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.summaryHelped(session.assistedIndices.length),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: 24),
              if (session.attempts.isNotEmpty)
                _ResultList(
                  rows: [
                    for (final attempt in session.attempts)
                      _resultRow(l10n, catalog, session, attempt),
                  ],
                ),
              const SizedBox(height: 24),
              // One primary action: another round after real answers,
              // otherwise going back.
              if (daily && confirmedCount > 0) ...[
                scoredAttempts.any((a) => !a.correct)
                    ? FilledButton.icon(
                        onPressed: () =>
                            context.pushReplacement('/daily?mode=errors'),
                        icon: const Icon(Icons.replay),
                        label: Text(l10n.practiseErrors),
                      )
                    : FilledButton.icon(
                        onPressed: () =>
                            context.pushReplacement('/daily?mode=extra'),
                        icon: const Icon(Icons.explore_outlined),
                        label: Text(l10n.newExpedition),
                      ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => context.go('/'),
                  child: Text(l10n.backToStart),
                ),
              ] else
                FilledButton(
                  onPressed: () => context.go('/'),
                  child: Text(l10n.backToStart),
                ),
              if (!daily) ...[
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () {
                    if (session.isFlagAt(0)) {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/');
                        context.push('/flags');
                      }
                    } else {
                      context.go('/atlas');
                    }
                  },
                  child: Text(
                    session.isFlagAt(0)
                        ? l10n.chooseOtherLevel
                        : l10n.viewAtlas,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

enum _ResultStatus { correct, foundLater, wrong }

/// One summary line; [given] is what the learner typed, chose or pointed
/// at, shown after a tap on a wrong (or typo) answer.
typedef _Result = ({
  _ResultStatus status,
  String title,
  String detail,
  String? given,
  String? practiceTag,
});

_Result _resultRow(
  AppLocalizations l10n,
  Catalog catalog,
  LearningSession session,
  Attempt attempt,
) {
  final i = attempt.questionIndex;
  final region = catalog.continent.name;
  final practiceTag = session.isRetryAt(i)
      ? l10n.tagRetry
      : session.isScaffoldAt(i)
      ? l10n.tagHint
      : session.isContrastAt(i)
      ? l10n.tagPair
      : null;
  String nameOf(String id) =>
      catalog.countries.any((c) => c.id == id) ? catalog.country(id).name : id;
  String withTypo(String text) =>
      attempt.typoAccepted ? '$text, ${l10n.resultTypo}' : text;
  String answered(String answer) => attempt.difficulty == 'choice'
      ? l10n.resultChosen(answer)
      : l10n.resultTyped(answer);
  final String detail;
  String? given;
  var pointedWrong = false;
  if (session.assistedIndices.contains(i)) {
    detail = l10n.resultWithHelp;
  } else if (attempt.answer.isEmpty && attempt.topic != 'map') {
    // „Nie wiem, pomóż” stores no typed answer.
    detail = attempt.topic == 'capitals'
        ? session.capitalQuestionAt(i).fact.name
        : l10n.resultSymbol(region);
    given = l10n.resultGaveUp;
  } else if (attempt.topic == 'capitals') {
    detail = withTypo(session.capitalQuestionAt(i).fact.name);
    given = answered(attempt.answer);
  } else if (attempt.topic == 'flags' &&
      !SkillDifficulty.fromDb(attempt.difficulty).isMap) {
    detail = withTypo(l10n.resultSymbol(region));
    given = answered(nameOf(attempt.answer));
  } else {
    final guesses = session.mapGuesses
        .where((g) => g.questionIndex == i)
        .toList();
    detail = [
      if (session.isDaily)
        attempt.topic == 'flags'
            ? l10n.resultSymbolOnMap(region)
            : l10n.resultMap,
      !attempt.correct
          ? l10n.resultNotFound
          : guesses.length > 1
          ? l10n.resultOnTry(guesses.length)
          : l10n.resultAtOnce,
    ].join(' · ');
    final wrong = [
      for (final g in guesses)
        if (g.selectedCountryId != attempt.countryId)
          nameOf(g.selectedCountryId),
    ];
    if (wrong.isNotEmpty) {
      given = l10n.resultPointed(wrong.join(', '));
      pointedWrong = true;
    }
  }
  final status = !attempt.correct
      ? _ResultStatus.wrong
      : session.isFirstTryCorrectAt(i)
      ? _ResultStatus.correct
      : _ResultStatus.foundLater;
  return (
    status: status,
    title: catalog.country(attempt.countryId).name,
    detail: detail,
    // Only mistakes and typos open; a clean answer has nothing to add.
    given: !attempt.correct || attempt.typoAccepted || pointedWrong
        ? given
        : null,
    practiceTag: practiceTag,
  );
}

/// Compact result table: one short line per question. A mistake opens on
/// tap and shows what was typed, chosen or pointed at.
class _ResultList extends StatefulWidget {
  const _ResultList({required this.rows});
  final List<_Result> rows;

  @override
  State<_ResultList> createState() => _ResultListState();
}

class _ResultListState extends State<_ResultList> {
  final _open = <int>{};

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = GeoColors.of(context);
    return Card.outlined(
      margin: const EdgeInsets.only(top: 20),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (index, row) in widget.rows.indexed) ...[
            if (index > 0) const Divider(height: 1),
            Material(
              color: row.practiceTag != null
                  ? GeoLook.of(context).card.withValues(alpha: .45)
                  : Colors.transparent,
              child: InkWell(
                onTap: row.given == null
                    ? null
                    : () => setState(
                        () => _open.contains(index)
                            ? _open.remove(index)
                            : _open.add(index),
                      ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (row.practiceTag != null &&
                              row.status == _ResultStatus.wrong)
                            Icon(
                              Icons.replay_circle_filled,
                              size: 20,
                              color: const Color(0xFFD08A00),
                              semanticLabel: l10n.resultPracticeWrong,
                            )
                          else
                            switch (row.status) {
                              _ResultStatus.correct => Icon(
                                Icons.check_circle,
                                size: 20,
                                color: colors.correct,
                                semanticLabel: l10n.resultCorrect,
                              ),
                              _ResultStatus.foundLater => Icon(
                                Icons.info_outline,
                                size: 20,
                                color: colors.onTypoContainer,
                                semanticLabel: l10n.resultFoundLater,
                              ),
                              _ResultStatus.wrong => Icon(
                                Icons.cancel,
                                size: 20,
                                color: colors.wrong,
                                semanticLabel: l10n.resultWrong,
                              ),
                            },
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  row.title,
                                  style: theme.textTheme.bodyLarge,
                                ),
                                if (row.practiceTag case final tag?)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.typoContainer,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        tag,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: colors.onTypoContainer,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 165),
                            child: Text(
                              row.detail,
                              textAlign: TextAlign.end,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          SizedBox(
                            width: 20,
                            child: row.given != null
                                ? Icon(
                                    _open.contains(index)
                                        ? Icons.expand_less
                                        : Icons.expand_more,
                                    size: 20,
                                    semanticLabel: _open.contains(index)
                                        ? l10n.collapse
                                        : l10n.showAnswer,
                                  )
                                : null,
                          ),
                        ],
                      ),
                      AnimatedSize(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 180),
                        alignment: Alignment.topCenter,
                        child: _open.contains(index)
                            ? Padding(
                                padding: const EdgeInsets.only(
                                  left: 30,
                                  top: 4,
                                ),
                                child: Text(
                                  row.given!,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: row.status == _ResultStatus.correct
                                        ? theme.colorScheme.onSurfaceVariant
                                        : colors.onWrongContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              )
                            : const SizedBox(width: double.infinity),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The current streak, on every summary without a reward that day.
class _StreakDays extends StatelessWidget {
  const _StreakDays({required this.days, required this.continent});
  final int days;
  final Continent continent;

  @override
  Widget build(BuildContext context) {
    final colors = GeoColors.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Card.filled(
        color: colors.triviaContainer,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          leading: Icon(
            Icons.local_fire_department,
            color: colors.streak,
            size: 36,
          ),
          title: Text(
            context.l10n.summaryStreak(
              context.l10n.daysCount(days),
              continent.label(context.l10n),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown on the summary the day a streak reward is reached.
class _StreakReward extends StatelessWidget {
  const _StreakReward({required this.days});
  final int days;

  @override
  Widget build(BuildContext context) {
    final colors = GeoColors.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Card.filled(
        color: colors.triviaContainer,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          leading: Image.asset(
            'assets/v2/pose_record.webp',
            width: 52,
            height: 52,
            cacheWidth: 156,
            excludeFromSemantics: true,
          ),
          title: Text(context.l10n.rewardToday(days)),
          subtitle: Text(
            days == streakRewards.last
                ? context.l10n.rewardLast
                : context.l10n.rewardNext(
                    streakRewards.firstWhere((d) => d > days),
                  ),
          ),
        ),
      ),
    );
  }
}

/// A new „Nieprzykunowanie” token, earned with every 7 streak days.
class _TokenEarned extends StatelessWidget {
  const _TokenEarned({required this.tokens});
  final int tokens;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    child: Card.filled(
      color: GeoColors.of(context).triviaContainer,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        onTap: () => showTokenPopup(context, tokens: tokens, earned: true),
        leading: const TokenIcon(size: 36),
        title: Text(context.l10n.newToken),
        subtitle: Text(
          context.l10n.newTokenHelp(
            context.l10n.tokensCount(tokens),
            maxTokens,
          ),
        ),
      ),
    ),
  );
}
