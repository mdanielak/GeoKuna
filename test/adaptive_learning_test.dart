import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geokuna/core/database/database.dart';
import 'package:geokuna/features/atlas/catalog.dart';
import 'package:geokuna/features/atlas/continent.dart';
import 'package:geokuna/features/learning/answer_consequences.dart';
import 'package:geokuna/features/learning/auto_level.dart';
import 'package:geokuna/features/learning/capitals.dart';
import 'package:geokuna/features/learning/daily_planner.dart';
import 'package:geokuna/features/learning/flags.dart';
import 'package:geokuna/features/learning/learning_types.dart';
import 'package:geokuna/features/learning/memory.dart';
import 'package:geokuna/features/learning/session_repository.dart';
import 'package:geokuna/features/learning/skill.dart';
import 'package:geokuna/features/settings/app_preferences.dart';
import 'package:geokuna/l10n/l10n.dart';

/// Simulated learners checking the core rule: do not ask about what the user
/// already knows, focus on mistakes, and still re-check known facts.
void main() {
  final pl = lookupAppLocalizations(fallbackLocale);
  TestWidgetsFlutterBinding.ensureInitialized();
  late Catalog catalog;
  late CapitalCatalog capitals;
  late FlagCatalog flags;
  setUpAll(() async {
    catalog = await Catalog.load();
    capitals = await CapitalCatalog.load();
    flags = await FlagCatalog.load();
  });

  Future<LearningSession> answer(
    SessionRepository repo,
    LearningSession s, {
    required bool correct,
  }) async {
    final i = s.index;
    final all = catalog.countries.map((c) => c.id).toSet();
    if (s.isMapAt(i)) {
      if (correct) {
        return repo.guessMap(
          s.row.id,
          i,
          s.targetId,
          all,
          expectedGuessIndex: 0,
        );
      }
      final wrongPicks = catalog.countries
          .where((c) => c.id != s.targetId)
          .take(3)
          .map((c) => c.id)
          .toList();
      var current = s;
      for (var g = 0; g < 3; g++) {
        current = await repo.guessMap(
          current.row.id,
          i,
          wrongPicks[g],
          all,
          expectedGuessIndex: g,
        );
      }
      return current;
    }
    if (s.isCapital) {
      return repo.answerCapital(
        s.row.id,
        i,
        correct ? s.capitalQuestion.fact.name : 'Xyzzyx',
      );
    }
    return repo.answerFlag(
      s.row.id,
      i,
      correct ? s.flagQuestionAt(i).countryName : 'Xyzzyx',
    );
  }

  Future<void> finishSeries(
    SessionRepository repo,
    LearningSession s, {
    bool Function(LearningSession)? correct,
  }) async {
    while (!s.completed) {
      s = await answer(repo, s, correct: correct?.call(s) ?? true);
      s = await repo.advance(s.row.id, s.index);
    }
  }

  test('old retry cannot cancel a pending easier card', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var now = DateTime(2026, 12, 16, 10);
    final repo = SessionRepository(
      db,
      clock: () => now,
      level: LearningDifficulty.auto,
    );
    final first = (await repo.startDaily(catalog, capitals, flags: flags))!;
    final id = first.targetId;
    await finishSeries(repo, first, correct: (s) => s.targetId != id);
    now = now.add(const Duration(minutes: 10));
    final next = (await repo.startDaily(
      catalog,
      capitals,
      flags: flags,
      mode: DailyMode.extra,
    ))!;
    await finishSeries(repo, next, correct: (s) => s.targetId != id);
    final plan = await repo.memoryOverview(catalog, capitals, flags: flags);
    expect(plan.newRemainingToday, 0);
    expect(plan.dueCount, 1);
    final easier = (await repo.startDaily(catalog, capitals, flags: flags))!;
    expect(easier.targetId, id);
    expect(easier.originAt(0), 'autoDemoted');
  });

  test('other verified names are not typos, even after resume', () async {
    for (final (area, x, y) in [
      (Continent.europe, 'Irlandia', 'Islandia'),
      (Continent.europe, 'Litwa', 'Łotwa'),
      (Continent.africa, 'Gambia', 'Zambia'),
      (Continent.asia, 'Iran', 'Irak'),
    ]) {
      final pack = await FlagCatalog.load(continent: area);
      for (final (name, wrong) in [(x, y), (y, x)]) {
        final id = pack.facts
            .singleWhere((f) => f.countryName == name)
            .countryId;
        final q = FlagQuestion.fromJson(
          pack.questions([id], Random(1)).single.toJson(),
        );
        expect(evaluateFlagAnswer(wrong, q).correct, isFalse, reason: wrong);
        expect(evaluateFlagAnswer('${name}x', q).typoAccepted, isTrue);
      }
    }
    final pack = await CapitalCatalog.load(continent: Continent.northAmerica);
    for (final (name, wrong) in [
      ('Kingston', 'Kingstown'),
      ('Kingstown', 'Kingston'),
    ]) {
      final id = pack.facts.singleWhere((f) => f.name == name).countryId;
      final q = CapitalQuestion.fromJson(
        pack.questions([id], Random(1)).single.toJson(),
      );
      expect(evaluateCapitalAnswer(wrong, q.fact).correct, isFalse);
    }
  });

  test('expert: known skills return only after the capped gap', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var now = DateTime(2026, 11, 1, 9);
    final repo = SessionRepository(db, clock: () => now);
    final asked = <String, List<int>>{};
    for (var day = 0; day < 30; day++) {
      now = DateTime(2026, 11, 1 + day, 9);
      final s = await repo.startDaily(catalog, capitals, flags: flags);
      if (s == null) continue;
      for (var i = 0; i < s.countryIds.length; i++) {
        final skill =
            '${s.topicAt(i)}:${s.countryIds[i]}:${s.difficultyNameAt(i)}';
        (asked[skill] ??= []).add(day);
      }
      await finishSeries(repo, s);
    }
    expect(asked, isNotEmpty);
    for (final MapEntry(key: skill, value: days) in asked.entries) {
      for (var k = 1; k < days.length; k++) {
        // Known at first sight: no re-ask minutes or days later.
        expect(days[k] - days[k - 1], greaterThanOrEqualTo(7), reason: skill);
        expect(days[k] - days[k - 1], lessThanOrEqualTo(maxReviewIntervalDays));
      }
    }
  });

  test('struggler: a miss repeats after 3–5 questions, ungraded, and leads '
      'the next round the same day', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var now = DateTime(2026, 11, 1, 9);
    final repo = SessionRepository(db, clock: () => now);
    var s = (await repo.startDaily(
      catalog,
      capitals,
      flags: flags,
      mode: DailyMode.placement,
    ))!;
    final planned = s.countryIds.length;
    expect(planned, DailyPace.medium.questions);
    final missed = s.skillIdAt(0);
    s = await answer(repo, s, correct: false);
    expect(s.countryIds, hasLength(planned + 1));
    final position = List.generate(
      s.countryIds.length,
      (i) => i,
    ).singleWhere(s.isRetryAt);
    expect(position - 1, inInclusiveRange(retryGapMin, retryGapMax));
    expect(s.skillIdAt(position), missed);
    await finishSeries(repo, await repo.advance(s.row.id, 0));
    s = await repo.byId(s.row.id);
    expect(s.scoredAttempts, hasLength(planned));
    expect(s.correctCount, planned - 1);
    final reviews = await db.select(db.memoryReviews).get();
    expect(reviews.singleWhere((r) => r.origin == 'retry').applied, isFalse);
    // Hits in the knowledge check are free; only the miss uses the budget.
    expect(
      (await repo.memoryOverview(
        catalog,
        capitals,
        flags: flags,
      )).newRemainingToday,
      DailyPace.medium.newCards - 1,
    );

    now = now.add(const Duration(minutes: 30));
    var next = (await repo.startDaily(
      catalog,
      capitals,
      flags: flags,
      mode: DailyMode.extra,
    ))!;
    expect(next.skillIdAt(0), missed, reason: 'the hard country leads');
    next = await answer(repo, next, correct: true);
    expect(next.insight?.recovery, 1);
  });

  test('today errors: practised once, a new miss brings them back', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var now = DateTime(2026, 11, 1, 9);
    final repo = SessionRepository(db, clock: () => now);
    Future<int> pending() async => (await repo.memoryOverview(
      catalog,
      capitals,
      flags: flags,
    )).errorsPending;
    var s = (await repo.startDaily(
      catalog,
      capitals,
      flags: flags,
      mode: DailyMode.placement,
    ))!;
    final missed = s.skillIdAt(0);
    await finishSeries(repo, s, correct: (q) => q.skillIdAt(q.index) != missed);
    expect(await pending(), 1);

    now = now.add(const Duration(minutes: 5));
    var errors = (await repo.startDaily(
      catalog,
      capitals,
      flags: flags,
      mode: DailyMode.errors,
    ))!;
    expect(errors.isErrorsPractice, isTrue);
    expect(errors.skillIdAt(0), missed);
    await finishSeries(repo, errors, correct: (_) => false);
    expect(await pending(), 1, reason: 'missed again: still to practise');

    now = now.add(const Duration(minutes: 5));
    errors = (await repo.startDaily(
      catalog,
      capitals,
      flags: flags,
      mode: DailyMode.errors,
    ))!;
    await finishSeries(repo, errors);
    expect(await pending(), 0);
  });

  test('automatyczny: 3 misses demote one item without blocking normal items or budget, 2 hits climb back', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var now = DateTime(2026, 11, 1, 9);
    // A 10-question round: the demoting miss is the last ask of the target.
    final repo = SessionRepository(
      db,
      level: LearningDifficulty.auto,
      pace: DailyPace.few,
      clock: () => now,
    );
    var s = (await repo.startDaily(catalog, capitals, flags: flags))!;
    final targetCountry = s.targetId;
    final targetTopic = s.topicAt(0);
    final targetItem = Skill.of(
      targetTopic,
      targetCountry,
      s.difficultyNameAt(0),
    ).entryId;

    // Miss item 0 in day 1 round 1, then miss again when its retry appears or in extra rounds.
    var misses = 0;
    LearningSession? demotedAt;
    while (!s.completed) {
      final isTarget =
          Skill.of(
            s.topicAt(s.index),
            s.targetId,
            s.difficultyNameAt(s.index),
          ).entryId ==
          targetItem;
      s = await answer(repo, s, correct: !isTarget);
      if (isTarget) {
        misses++;
        if (misses == autoDemoteAfterMisses) demotedAt = s;
      }
      s = await repo.advance(s.row.id, s.index);
    }
    while (misses < autoDemoteAfterMisses) {
      now = now.add(const Duration(minutes: 10));
      s = (await repo.startDaily(
        catalog,
        capitals,
        flags: flags,
        mode: DailyMode.extra,
      ))!;
      while (!s.completed) {
        final isTarget =
            Skill.of(
              s.topicAt(s.index),
              s.targetId,
              s.difficultyNameAt(s.index),
            ).entryId ==
            targetItem;
        s = await answer(repo, s, correct: !isTarget);
        if (isTarget) {
          misses++;
          if (misses == autoDemoteAfterMisses) demotedAt = s;
        }
        s = await repo.advance(s.row.id, s.index);
      }
    }
    expect(
      autoLevelNoticeText(pl, demotedAt!.insight!.autoNotice!),
      'Następnym razem łatwiej.',
    );
    final row = (await AutoLevelStore(db).find(targetItem))!;
    expect(row.level, LearningDifficulty.easy.name);
    expect(row.dueNow, isTrue);

    // Same day regular overview: demoted card is due right away without new-card budget.
    final overview = await repo.memoryOverview(catalog, capitals, flags: flags);
    expect(overview.newRemainingToday, 0);
    expect(overview.plannedCount, greaterThanOrEqualTo(1));

    now = now.add(const Duration(minutes: 10));
    var next = (await repo.startDaily(catalog, capitals, flags: flags))!;
    expect(
      Skill.of(
        next.topicAt(0),
        next.targetId,
        next.difficultyNameAt(0),
      ).entryId,
      targetItem,
    );
    expect(next.isAutoEasierAt(0), isTrue);
    expect(next.originAt(0), 'autoDemoted');
    expect(
      SkillDifficulty.fromDb(next.difficultyNameAt(0)).level,
      LearningDifficulty.easy,
    );
    // Other items without misses stay on normal.
    for (var i = 1; i < next.countryIds.length; i++) {
      if (Skill.of(
            next.topicAt(i),
            next.targetId,
            next.difficultyNameAt(i),
          ).entryId !=
          targetItem) {
        expect(
          SkillDifficulty.fromDb(next.difficultyNameAt(i)).level,
          LearningDifficulty.normal,
        );
      }
    }

    next = await answer(repo, next, correct: true);
    expect(
      autoLevelNoticeText(pl, next.insight!.autoNotice!),
      'Jeszcze 1 trafienie — wrócisz do poziomu Normalny.',
    );
    next = await repo.advance(next.row.id, next.index);
    await finishSeries(repo, next);

    // Second consecutive hit on the next day climbs back to Normalny.
    now = DateTime(2026, 11, 2, 9);
    var day2 = (await repo.startDaily(
      catalog,
      capitals,
      flags: flags,
      mode: DailyMode.extra,
    ))!;
    final idx = List.generate(day2.countryIds.length, (i) => i).firstWhere(
      (i) =>
          Skill.of(
            day2.topicAt(i),
            day2.countryIds[i],
            day2.difficultyNameAt(i),
          ).entryId ==
          targetItem,
    );
    while (day2.index < idx) {
      day2 = await answer(repo, day2, correct: true);
      day2 = await repo.advance(day2.row.id, day2.index);
    }
    expect(day2.isAutoEasierAt(idx), isTrue);
    day2 = await answer(repo, day2, correct: true);
    expect(
      autoLevelNoticeText(pl, day2.insight!.autoNotice!),
      'Wracasz do poziomu Normalny.',
    );
    final promoted = (await AutoLevelStore(db).find(targetItem))!;
    expect(promoted.level, LearningDifficulty.normal.name);
    expect(promoted.dueNow, isFalse);
  });

  test('ladder step 2: a confused pair is asked side by side', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var now = DateTime(2026, 11, 1, 9);
    final repo = SessionRepository(db, clock: () => now);
    final all = catalog.countries.map((c) => c.id).toSet();
    // Twice Slovakia was marked where Slovenia was asked.
    for (var day = 0; day < 2; day++) {
      now = DateTime(2026, 11, 1 + day, 9);
      var s = await repo.start(['SVN']);
      for (final (g, pick) in [(0, 'SVK'), (1, 'HRV'), (2, 'AUT')].indexed) {
        s = await repo.guessMap(
          s.row.id,
          0,
          pick.$2,
          all,
          expectedGuessIndex: g,
        );
      }
      await repo.finish(s.row.id);
    }
    now = DateTime(2026, 11, 4, 9);
    final daily = (await repo.startDaily(catalog, capitals, flags: flags))!;
    final at = List.generate(daily.countryIds.length, (i) => i).firstWhere(
      (i) => daily.skillIdAt(i) == 'map:SVN:map' && !daily.isPracticeAt(i),
    );
    expect(daily.countryIds[at + 1], 'SVK');
    expect(daily.isContrastAt(at + 1), isTrue);
    expect(daily.skillIdAt(at + 1), 'map:SVK:map');
  });

  test('extra round checks known facts once the daily plan is done', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var now = DateTime(2026, 11, 1, 9);
    final repo = SessionRepository(db, clock: () => now);
    await finishSeries(
      repo,
      (await repo.startDaily(catalog, capitals, flags: flags))!,
    );
    now = DateTime(2026, 11, 2, 9);
    final overview = await repo.memoryOverview(catalog, capitals, flags: flags);
    expect(overview.canStartExtra, isTrue);
    final extra = (await repo.startDaily(
      catalog,
      capitals,
      flags: flags,
      mode: DailyMode.extra,
    ))!;
    expect(extra.countryIds, isNotEmpty);
    expect(
      List.generate(extra.countryIds.length, extra.originAt),
      contains('control'),
    );
  });

  test('manual training puts a missed country first', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var now = DateTime(2026, 11, 1, 9);
    final repo = SessionRepository(db, clock: () => now);
    final ids = catalog.countries.map((c) => c.id).toList();
    var s = await repo.start(ids);
    final hard = s.targetId;
    await answer(repo, s, correct: false);
    await repo.finish(s.row.id);
    now = DateTime(2026, 11, 2, 9);
    s = await repo.start(ids);
    expect(s.targetId, hard);
  });

  test('daily pace sets the round length', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final now = DateTime(2026, 11, 1, 9);
    for (final pace in DailyPace.values) {
      final repo = SessionRepository(db, pace: pace, clock: () => now);
      final s = await repo.startDaily(
        catalog,
        capitals,
        flags: flags,
        mode: DailyMode.placement,
      );
      expect(s!.countryIds, hasLength(pace.questions), reason: pace.name);
      await repo.finish(s.row.id);
    }
  });

  test('placement with help grants Good while misses consume budget', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final now = DateTime(2026, 11, 1, 9);
    final repo = SessionRepository(
      db,
      level: LearningDifficulty.easy,
      clock: () => now,
    );
    var s = (await repo.startDaily(
      catalog,
      capitals,
      flags: flags,
      mode: DailyMode.placement,
    ))!;
    // First question is correct, second is missed, rest correct.
    while (!s.completed) {
      s = await answer(repo, s, correct: s.index != 1);
      s = await repo.advance(s.row.id, s.index);
    }
    final reviews = await db.select(db.memoryReviews).get();
    final graded = reviews.where((r) => r.applied).toList();
    expect(
      graded.where((r) => r.rating == 3),
      hasLength(DailyPace.medium.questions - 1),
    );
    expect(graded.where((r) => r.rating == 1), hasLength(1));
    final cards = {
      for (final c in await db.select(db.memoryCards).get()) c.id: c,
    };
    for (final r in graded.where((r) => r.rating == 3)) {
      expect(cards[r.skillId]!.due!.difference(now).inDays, lessThan(1));
    }
    final after = await repo.memoryOverview(catalog, capitals, flags: flags);
    expect(after.newRemainingToday, DailyPace.medium.newCards - 1);
  });

  test(
    'normal daily introduces both write and map skills without starving map',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      var now = DateTime(2026, 11, 1, 9);
      final repo = SessionRepository(db, clock: () => now);
      final seenTopics = <String>{};
      for (var day = 0; day < 7; day++) {
        now = DateTime(2026, 11, 1 + day, 9);
        final s = (await repo.startDaily(catalog, capitals, flags: flags))!;
        for (var i = 0; i < s.countryIds.length; i++) {
          seenTopics.add(s.topicAt(i));
        }
        await finishSeries(repo, s);
      }
      expect(seenTopics, contains('map'));
      expect(seenTopics, contains('capitals'));
      expect(seenTopics, contains('flags'));
    },
  );

  test('confusion decays after 3 consecutive graded hits and flag A–D contrast keeps target option', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var now = DateTime(2026, 11, 1, 9);
    final repo = SessionRepository(db, clock: () => now);
    final all = catalog.countries.map((c) => c.id).toSet();
    for (var day = 0; day < 2; day++) {
      now = DateTime(2026, 11, 1 + day, 9);
      var s = await repo.start(['SVN']);
      for (final (g, pick) in [(0, 'SVK'), (1, 'HRV'), (2, 'AUT')].indexed) {
        s = await repo.guessMap(
          s.row.id,
          0,
          pick.$2,
          all,
          expectedGuessIndex: g,
        );
      }
      await repo.finish(s.row.id);
    }
    final planner = DailyPlanner(
      db,
      continent: catalog.continent,
      level: LearningDifficulty.normal,
      clock: () => now,
    );
    expect(
      await planner.confusions(catalog, flags),
      containsPair('map:SVN', 'SVK'),
    );
    for (var k = 0; k < 3; k++) {
      now = now.add(const Duration(days: 30));
      var s = await repo.start(['SVN']);
      await repo.guessMap(s.row.id, 0, 'SVN', all, expectedGuessIndex: 0);
      await repo.finish(s.row.id);
    }
    expect(
      await planner.confusions(catalog, flags),
      isNot(contains('map:SVN')),
    );

    // Check symmetric options on flag A–D contrast.
    final polQuestion = flags.questions(['POL'], Random(1)).single;
    final mcoQuestions = <Map<String, dynamic>>[
      {
        ...polQuestion.toJson(),
        'topic': 'flags',
        'difficulty': 'choice',
        'skill_id': 'flags:POL:choice',
        'country_id': 'POL',
      },
    ];
    addContrasts(mcoQuestions, {'map:POL': 'MCO', 'flagMap:POL': 'MCO'}, flags);
    expect(mcoQuestions, hasLength(1));
    addContrasts(mcoQuestions, {'flags:POL': 'MCO'}, flags);
    expect(mcoQuestions, hasLength(2));
    expect(mcoQuestions[1]['contrast_target'], 'POL');
    expect(mcoQuestions[0]['options'], contains('Monako'));
    expect(mcoQuestions[1]['options'], contains('Polska'));
  });
}
