import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';

import '../../core/database/database.dart';
import '../atlas/catalog.dart';
import '../atlas/continent.dart';
import '../settings/app_preferences.dart';
import 'auto_level.dart';
import 'capitals.dart';
import 'flags.dart';
import 'learning_types.dart';
import 'memory.dart';
import 'skill.dart';

/// Questions in one manual training series. Today's rounds take their
/// length from [DailyPace.questions].
const seriesSize = 10;

/// Missed questions repeated later in one daily series.
const maxRetriesPerSeries = 3;

/// A repeat comes after this many other questions (3–5), never right away.
const retryGapMin = 3, retryGapMax = 5;

/// A pair counts as confused after this many misses naming the same partner.
const confusionThreshold = 2;

/// At most this many contrast questions (ladder step 2) per series.
const maxContrastsPerSeries = 2;

/// New cards an extra round may introduce beyond the daily budget.
const extraNewPerRound = 3;

enum DailyMode {
  /// Today's expedition: due reviews, then the new-card budget.
  regular,

  /// Another round the same day: due, a few new, then weakest known facts.
  extra,

  /// "Kuna checks what you know": unseen facts; hits do not use the budget.
  placement,

  /// Today's graded misses in this area, not yet practised since the miss.
  errors,
}

/// Chooses what Today asks: due FSRS cards, the new-card budget, extra and
/// placement rounds, and which hard skills get the easier ladder steps.
/// [prepare] writes (cards a content update introduced, the one-time history
/// import); [plan] only reads. The session is written by
/// [SessionRepository.startDaily].
class DailyPlanner {
  DailyPlanner(
    this.db, {
    required this.continent,
    required this.level,
    required this.clock,
    this.pace = DailyPace.medium,
  });
  final AppDatabase db;
  final Continent continent;
  final LearningDifficulty level;

  /// Round length and daily new-card budget; a round is shorter when nothing
  /// useful is left.
  final DailyPace pace;
  final DateTime Function() clock;

  /// Makes sure every skill of the area has its card; call before [plan].
  Future<void> prepare(
    Catalog catalog,
    CapitalCatalog capitals, {
    FlagCatalog? flags,
  }) async {
    await MemoryStore(db).importHistoryOnce();
    final wanted = <MemoryCardsCompanion>[
      for (final country in catalog.countries)
        for (final skill in Skill.allFor(
          country.id,
          capitals: capitals.facts.any((f) => f.countryId == country.id),
          flags: flags?.facts.any((f) => f.countryId == country.id) ?? false,
        ))
          MemoryCardsCompanion.insert(
            id: skill.id,
            countryId: country.id,
            topic: skill.category.storageTopic.name,
            difficulty: skill.format.name,
          ),
    ];
    // Cards exist after the first visit; insert only what a content update
    // added instead of rewriting hundreds of rows on every Today view.
    final existing =
        (await (db.selectOnly(db.memoryCards)..addColumns([db.memoryCards.id]))
                .map((r) => r.read(db.memoryCards.id)!)
                .get())
            .toSet();
    final missing = wanted
        .where((c) => !existing.contains(c.id.value))
        .toList();
    if (missing.isNotEmpty) {
      await db.batch(
        (batch) => batch.insertAll(
          db.memoryCards,
          missing,
          mode: InsertMode.insertOrIgnore,
        ),
      );
    }
  }

  Future<DailyPlan> plan(
    Catalog catalog,
    CapitalCatalog capitals, {
    FlagCatalog? flags,
    DailyMode mode = DailyMode.regular,
  }) async {
    final now = clock();
    final start = DateTime(now.year, now.month, now.day).toUtc();
    final end = DateTime(now.year, now.month, now.day + 1).toUtc();
    final reviews =
        await (db.select(db.memoryReviews)..where(
              (r) =>
                  r.reviewedAt.isBiggerOrEqualValue(start) &
                  r.reviewedAt.isSmallerThanValue(end),
            ))
            .get();
    final allCards = await db.select(db.memoryCards).get();
    final freshIds = allCards
        .where((c) => c.state == null)
        .map((c) => c.id)
        .toSet();
    final elsewhere =
        await (db.select(db.sessions)..where(
              (s) =>
                  s.completedAt.isNull() &
                  s.topic.equals('daily') &
                  s.continent.equals(continent.name).not(),
            ))
            .get();
    final elsewhereIds = elsewhere.map((s) => s.id).toList();
    final answeredElsewhere =
        (await (db.select(
              db.memoryReviews,
            )..where((r) => r.sessionId.isIn(elsewhereIds))).get())
            .map((r) => '${r.sessionId}:${r.questionIndex}')
            .toSet();
    final reserved = <String>{};
    for (final session in elsewhere) {
      final questions = jsonDecode(session.questionData) as List;
      for (
        var index = session.currentIndex;
        index < questions.length;
        index++
      ) {
        if (answeredElsewhere.contains('${session.id}:$index')) continue;
        final question = questions[index] as Map<String, dynamic>;
        if (question['origin'] == ReviewOrigin.autoDemoted.name ||
            question['origin'] == ReviewOrigin.contrast.name ||
            question['retry'] == true) {
          continue;
        }
        final skill = question['skill_id'];
        if (skill is String && freshIds.contains(skill)) reserved.add(skill);
      }
    }
    // Facts already known in the knowledge check do not use the budget.
    final budget = max(
      0,
      pace.newCards -
          reviews
              .where(
                (r) =>
                    r.wasNew &&
                    (r.origin == 'daily' ||
                        (r.origin == 'placement' && r.rating == 1)),
              )
              .length -
          reserved.length,
    );
    final known = catalog.countries.map((c) => c.id).toSet();
    final qualified = <String>{};
    final recovering = <String>{};
    final lastReviewed = <String, DateTime>{};
    // Only the run after the latest miss affects current qualification and
    // recovery. Aggregate in SQLite instead of loading every FSRS log.
    final runs = await db.customSelect('''
      WITH latest AS MATERIALIZED (
        SELECT c.id, (SELECT r.rowid FROM memory_reviews r
          WHERE r.skill_id=c.id AND r.applied=1 AND r.rating=1
          ORDER BY r.reviewed_at DESC, r.session_id DESC LIMIT 1) AS miss
        FROM memory_cards c
        WHERE c.country_id IN (${List.filled(known.length, '?').join(',')})
      )
      SELECT l.id, m.reviewed_at AS missed, MIN(h.reviewed_at) AS first_hit,
             MAX(h.reviewed_at) AS last_hit, COUNT(h.rating) AS hits
      FROM latest l LEFT JOIN memory_reviews m ON m.rowid=l.miss
      LEFT JOIN memory_reviews h ON h.skill_id=l.id AND h.applied=1 AND h.rating>=2
        AND (l.miss IS NULL OR (h.reviewed_at,h.session_id) > (m.reviewed_at,m.session_id))
      GROUP BY l.id
    ''', variables: known.map(Variable.withString).toList()).get();
    for (final row in runs) {
      final id = row.read<String>('id');
      final miss = row.readNullable<DateTime>('missed');
      final first = row.readNullable<DateTime>('first_hit')?.toLocal();
      final last = row.readNullable<DateTime>('last_hit')?.toLocal();
      if (miss != null && row.read<int>('hits') < recoveryTarget) {
        recovering.add(id);
      }
      if (last != null || miss != null) lastReviewed[id] = last ?? miss!;
      if (first != null &&
          last != null &&
          (first.year != last.year ||
              first.month != last.month ||
              first.day != last.day)) {
        qualified.add(id);
      }
    }
    final autoLevels = level.isAuto
        ? await AutoLevelStore(db).loadForCountries(known)
        : const <String, AutoLevel>{};
    LearningDifficulty activeLevelFor(MemoryCard card) {
      if (!level.isAuto) return level;
      final row = autoLevels[_skill(card).entryId];
      return row == null
          ? LearningDifficulty.normal
          : AutoLevelStore.parseLevel(row.level);
    }

    bool isCardActive(MemoryCard card) =>
        _skill(card).level == activeLevelFor(card);

    final cards = allCards
        .where(
          (c) =>
              known.contains(c.countryId) &&
              (c.topic != 'flags' || flags != null) &&
              isCardActive(c),
        )
        .toList();
    final demotedDueIds = {
      for (final c in cards)
        if (level.isAuto && (autoLevels[_skill(c).entryId]?.dueNow ?? false))
          c.id,
    };
    final scheduler = MemoryScheduler();
    // Demoted cards first, then recovering hard skills, then weakest memory.
    final scores = <String, double>{};
    double priority(MemoryCard card) =>
        scores[card.id] ??= demotedDueIds.contains(card.id)
        ? -2
        : recovering.contains(card.id)
        ? -1
        : scheduler.retrievability(card.state, now);
    bool coveredByStronger(MemoryCard card) =>
        _skill(card).stronger.any((s) => qualified.contains(s.id));

    final errorCards = todaysErrors(
      reviews,
      allCards.where(
        (c) =>
            known.contains(c.countryId) &&
            (c.topic != 'flags' || flags != null),
      ),
    );

    final epochUtc = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final due =
        cards
            .where(
              (c) =>
                  demotedDueIds.contains(c.id) ||
                  (c.state != null &&
                      c.due != null &&
                      !c.due!.isAfter(now.toUtc())),
            )
            .toList()
          ..sort((a, b) {
            final risk = priority(a).compareTo(priority(b));
            if (risk != 0) return risk;
            final date = (a.due ?? epochUtc).compareTo(b.due ?? epochUtc);
            return date == 0 ? a.id.compareTo(b.id) : date;
          });
    final fresh =
        cards
            .where(
              (c) =>
                  c.state == null &&
                  !demotedDueIds.contains(c.id) &&
                  !reserved.contains(c.id) &&
                  !coveredByStronger(c),
            )
            .toList()
          ..sort((a, b) => a.id.compareTo(b.id));
    fresh.shuffle(Random(now.year * 10000 + now.month * 100 + now.day));
    final selected = <MemoryCard>[];
    final origins = <String, String>{};
    final countries = <String>{};
    // One country per series, so questions never hint at each other.
    void take(Iterable<MemoryCard> pool, int limit, [String? origin]) {
      var added = 0;
      for (final card in pool) {
        if (selected.length == pace.questions || added >= limit) break;
        if (countries.add(card.countryId)) {
          selected.add(card);
          added++;
          if (origin != null) {
            origins[card.id] = origin;
          } else if (demotedDueIds.contains(card.id)) {
            origins[card.id] = ReviewOrigin.autoDemoted.name;
          }
        }
      }
    }

    switch (mode) {
      case DailyMode.regular:
        // A large backlog still lets one new fact in, so learning never stalls.
        final backlog = due.length >= pace.questions;
        final newSlots = backlog ? (budget > 0 ? 1 : 0) : budget;
        take(due, pace.questions - (backlog ? newSlots : 0));
        take(fresh, newSlots);
      case DailyMode.extra:
        // Known facts are checked weakest first, at most once a day each.
        final control =
            cards
                .where(
                  (c) =>
                      c.state != null &&
                      c.due != null &&
                      c.due!.isAfter(now.toUtc()) &&
                      !recovering.contains(c.id) &&
                      (lastReviewed[c.id] == null ||
                          now.toUtc().difference(lastReviewed[c.id]!) >=
                              const Duration(hours: 20)),
                )
                .toList()
              ..sort((a, b) => priority(a).compareTo(priority(b)));
        take(due, pace.questions);
        take(fresh, extraNewPerRound);
        take(control, pace.questions, ReviewOrigin.control.name);
      case DailyMode.placement:
        take(fresh, pace.questions, ReviewOrigin.placement.name);
      case DailyMode.errors:
        take(errorCards, pace.questions, ReviewOrigin.errors.name);
    }
    final future =
        cards
            .where(
              (c) =>
                  c.state != null &&
                  c.due != null &&
                  c.due!.isAfter(now.toUtc()),
            )
            .map((c) => c.due!)
            .toList()
          ..sort();
    final easierCardIds = {
      for (final card in selected)
        if (level.isAuto && activeLevelFor(card) != LearningDifficulty.normal)
          card.id,
    };
    return DailyPlan(
      selected,
      origins,
      due.length,
      fresh.length,
      budget,
      reviews.where((r) => r.applied).length,
      future.firstOrNull,
      reserved.length,
      allCards
          .where(
            (c) =>
                known.contains(c.countryId) &&
                !isCardActive(c) &&
                c.state != null &&
                c.due != null &&
                !c.due!.isAfter(now.toUtc()),
          )
          .length,
      cards.where((c) => c.state != null).length,
      easierCardIds,
      errorCards.length,
    );
  }

  /// Category and target → the country most often given instead of it, once the
  /// same wrong answer happened [confusionThreshold] times since the last
  /// full recovery (3 consecutive graded hits). Map guesses and flag names
  /// are reliable; a typed capital does not name a country.
  Future<Map<String, String>> confusions(
    Catalog catalog,
    FlagCatalog? flags, {
    Iterable<MemoryCard>? selected,
  }) async {
    final known = catalog.countries.map((c) => c.id).toSet();
    final targets =
        selected
            ?.where((c) => c.topic != 'capitals')
            .map((c) => c.countryId)
            .toSet() ??
        known;
    if (targets.isEmpty) return {};
    final relevant = selected == null
        ? [for (final id in targets) ...Skill.allFor(id, capitals: false)]
        : [
            for (final card in selected)
              if (card.topic != 'capitals')
                for (final level in LearningDifficulty.fixed)
                  Skill(_skill(card).category, card.countryId, level),
          ];
    final reviews = await (db.select(
      db.memoryReviews,
    )..where((r) => r.skillId.isIn(relevant.map((s) => s.id)))).get();
    final recovery = analyzeRecovery(reviews);
    final lastRecoveredAt = <String, DateTime>{};
    for (final MapEntry(key: skillId, value: at)
        in recovery.lastRecoveredAt.entries) {
      final parts = skillId.split(':');
      if (parts.length != 3 || !known.contains(parts[1])) continue;
      final key = Skill.parse(skillId).entryId;
      final prev = lastRecoveredAt[key];
      if (prev == null || at.isAfter(prev)) lastRecoveredAt[key] = at;
    }
    final practiceKeys = {
      for (final r in reviews)
        if (ReviewOrigin.fromDb(r.origin).isPractice)
          (r.sessionId, r.questionIndex),
    };
    final counts = <(String, String), int>{};
    void add(Attempt attempt, String partner, DateTime at) {
      final target = attempt.countryId;
      if (target == partner ||
          !known.contains(target) ||
          !known.contains(partner)) {
        return;
      }
      final key = Skill.of(attempt.topic, target, attempt.difficulty).entryId;
      final recovered = lastRecoveredAt[key];
      if (recovered != null && !at.isAfter(recovered)) return;
      counts.update((key, partner), (n) => n + 1, ifAbsent: () => 1);
    }

    final guesses =
        await (db.select(db.mapGuesses).join([
              innerJoin(
                db.attempts,
                db.attempts.sessionId.equalsExp(db.mapGuesses.sessionId) &
                    db.attempts.questionIndex.equalsExp(
                      db.mapGuesses.questionIndex,
                    ),
              ),
            ])..where(
              db.mapGuesses.correct.equals(false) &
                  db.attempts.countryId.isIn(targets),
            ))
            .get();
    for (final row in guesses) {
      final attempt = row.readTable(db.attempts);
      final guess = row.readTable(db.mapGuesses);
      if (practiceKeys.contains((attempt.sessionId, attempt.questionIndex))) {
        continue;
      }
      add(attempt, guess.selectedCountryId, guess.guessedAt);
    }
    if (flags != null) {
      final byName = {
        for (final fact in flags.facts)
          for (final name in [fact.countryName, ...fact.aliases])
            normalizeAnswer(name): fact.countryId,
      };
      final wrong =
          await (db.select(db.attempts)..where(
                (a) =>
                    a.topic.equals('flags') &
                    a.correct.equals(false) &
                    a.countryId.isIn(targets),
              ))
              .get();
      for (final attempt in wrong) {
        if (SkillDifficulty.fromDb(attempt.difficulty).isMap ||
            attempt.answer.isEmpty) {
          continue;
        }
        if (practiceKeys.contains((attempt.sessionId, attempt.questionIndex))) {
          continue;
        }
        final partner = byName[normalizeAnswer(attempt.answer)];
        if (partner != null) add(attempt, partner, attempt.answeredAt);
      }
    }
    final best = <String, (String, int)>{};
    for (final MapEntry(key: (target, partner), :value) in counts.entries) {
      if (value >= confusionThreshold && value > (best[target]?.$2 ?? 0)) {
        best[target] = (partner, value);
      }
    }
    return {for (final e in best.entries) e.key: e.value.$1};
  }
}

/// Contrast step: right after a graded question about a confused country,
/// its usual partner follows in the same format as practice, so the two
/// are compared side by side. In A–D the partner is always an option.
void addContrasts(
  List<Map<String, dynamic>> questions,
  Map<String, String> confusions,
  FlagCatalog? flags,
) {
  var added = 0;
  for (var i = 0; i < questions.length; i++) {
    if (added == maxContrastsPerSeries) break;
    final question = questions[i];
    final topic = question['topic'] as String;
    final partner =
        confusions[Skill.parse(question['skill_id'] as String).entryId];
    if (partner == null ||
        topic == 'capitals' ||
        (topic == 'flags' && flags == null) ||
        question['retry'] == true ||
        questions.any((q) => q['country_id'] == partner)) {
      continue;
    }
    final partnerName = flags?.facts
        .where((f) => f.countryId == partner)
        .firstOrNull
        ?.countryName;
    final options = question['options'];
    if (topic == 'flags' &&
        options is List &&
        partnerName != null &&
        !options.contains(partnerName)) {
      // Keep the answer, swap one distractor for the confused partner.
      final answer = question['country_name'];
      final slot = options.indexWhere((o) => o != answer);
      if (slot >= 0) options[slot] = partnerName;
    }
    final difficulty = question['difficulty'] as String;
    final Map<String, dynamic> contrastData;
    if (topic == 'flags') {
      final partnerQuestion = flags!.questions([partner], Random()).single;
      final partnerOptions = [...partnerQuestion.options];
      final targetName = question['country_name'] as String?;
      if (difficulty == SkillDifficulty.choice.name &&
          targetName != null &&
          !partnerOptions.contains(targetName)) {
        final slot = partnerOptions.indexWhere(
          (o) => o != partnerQuestion.countryName,
        );
        if (slot >= 0) partnerOptions[slot] = targetName;
      }
      contrastData = {...partnerQuestion.toJson(), 'options': partnerOptions};
    } else {
      contrastData = const {};
    }
    questions.insert(i + 1, {
      ...contrastData,
      'topic': topic,
      'difficulty': difficulty,
      'skill_id': Skill.of(topic, partner, difficulty).id,
      'country_id': partner,
      'origin': ReviewOrigin.contrast.name,
      'contrast_target': question['country_id'],
    });
    added++;
    i++;
  }
}

/// Cards with a graded miss among today's [reviews] (practice excluded),
/// unless a later answer in „Przećwicz dzisiejsze błędy” went over them;
/// oldest miss first.
List<MemoryCard> todaysErrors(
  List<MemoryReview> reviews,
  Iterable<MemoryCard> cards,
) {
  final lastMiss = <String, DateTime>{};
  final lastPractised = <String, DateTime>{};
  for (final r in reviews) {
    final origin = ReviewOrigin.fromDb(r.origin);
    if (origin.isPractice) continue;
    final into = r.rating == 1
        ? lastMiss
        : origin == ReviewOrigin.errors
        ? lastPractised
        : null;
    final last = into?[r.skillId];
    if (into != null && (last == null || r.reviewedAt.isAfter(last))) {
      into[r.skillId] = r.reviewedAt;
    }
  }
  return cards
      .where(
        (c) =>
            lastMiss[c.id] != null &&
            !(lastPractised[c.id]?.isAfter(lastMiss[c.id]!) ?? false),
      )
      .toList()
    ..sort((a, b) => lastMiss[a.id]!.compareTo(lastMiss[b.id]!));
}

Skill _skill(MemoryCard card) =>
    Skill.of(card.topic, card.countryId, card.difficulty);

/// Today's series before it becomes a session, plus the counts Today shows.
class DailyPlan {
  const DailyPlan(
    this.cards,
    this.origins,
    this.dueCount,
    this.newAvailable,
    this.newRemainingToday,
    this.reviewedToday,
    this.nextDue,
    this.reservedNewElsewhere,
    this.otherDueCount,
    this.learnedCount,
    this.easierCardIds,
    this.errorsPending,
  );
  final List<MemoryCard> cards;

  /// Skills „Przećwicz dzisiejsze błędy” would ask.
  final int errorsPending;

  /// Selected cards temporarily served below Normalny in Automatyczny mode.
  final Set<String> easierCardIds;
  final Map<String, String> origins;
  final int dueCount,
      newAvailable,
      newRemainingToday,
      reviewedToday,
      reservedNewElsewhere,
      otherDueCount,
      learnedCount;
  final DateTime? nextDue;
}
