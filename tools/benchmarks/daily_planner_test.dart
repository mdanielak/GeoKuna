import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geokuna/core/database/database.dart';
import 'package:geokuna/features/atlas/catalog.dart';
import 'package:geokuna/features/atlas/continent.dart';
import 'package:geokuna/features/learning/capitals.dart';
import 'package:geokuna/features/learning/daily_planner.dart';
import 'package:geokuna/features/learning/flags.dart';
import 'package:geokuna/features/learning/memory.dart';
import 'package:geokuna/features/settings/app_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('daily planner benchmark', () async {
    final catalog = await Catalog.load();
    final capitals = await CapitalCatalog.load();
    final flags = await FlagCatalog.load();
    final now = DateTime.utc(2026, 12, 16, 12);

    for (final count in [10000, 50000, 100000]) {
      final db = AppDatabase(NativeDatabase.memory());
      try {
        final planner = DailyPlanner(
          db,
          continent: Continent.europe,
          level: LearningDifficulty.normal,
          clock: () => now,
        );
        await planner.prepare(catalog, capitals, flags: flags);
        final cards = await db.select(db.memoryCards).get();
        final scheduler = MemoryScheduler();
        await db.batch((batch) {
          for (final card in cards) {
            final memory = scheduler.review(
              skillId: card.id,
              previousState: null,
              correct: true,
              now: now.subtract(const Duration(days: 30)),
            );
            batch.update(
              db.memoryCards,
              MemoryCardsCompanion(
                state: Value(memory.state),
                due: Value(memory.due),
                reviewCount: const Value(1),
              ),
              where: (row) => row.id.equals(card.id),
            );
          }
          batch.insert(
            db.sessions,
            SessionsCompanion.insert(
              id: 'benchmark',
              countryIds: '[]',
              createdAt: now,
            ),
          );
        });

        // A mix of successes and errors. A quarter of errors have map guesses.
        for (var start = 0; start < count; start += 1000) {
          await db.batch((batch) {
            final end = (start + 1000).clamp(0, count);
            for (var i = start; i < end; i++) {
              final card = cards[i % cards.length];
              final when = now.subtract(Duration(minutes: count - i));
              final miss = i % 4 == 0;
              batch.insert(
                db.memoryReviews,
                MemoryReviewsCompanion.insert(
                  sessionId: 'benchmark',
                  questionIndex: i,
                  skillId: card.id,
                  rating: miss ? 1 : 3,
                  reviewedAt: when,
                  wasNew: i < cards.length,
                  applied: true,
                  origin: 'daily',
                ),
              );
              if (miss) {
                batch.insert(
                  db.attempts,
                  AttemptsCompanion.insert(
                    sessionId: 'benchmark',
                    questionIndex: i,
                    countryId: card.countryId,
                    answer: 'wrong',
                    correct: false,
                    topic: Value(card.topic),
                    difficulty: Value(card.difficulty),
                    answeredAt: when,
                  ),
                );
                if (card.topic == 'map') {
                  batch.insert(
                    db.mapGuesses,
                    MapGuessesCompanion.insert(
                      sessionId: 'benchmark',
                      questionIndex: i,
                      guessIndex: 0,
                      selectedCountryId: catalog.countries.first.id,
                      correct: false,
                      guessedAt: when,
                    ),
                  );
                }
              }
            }
          });
        }

        // Warm both paths once, then report three independent measurements.
        await planner.plan(catalog, capitals, flags: flags);
        await planner.confusions(catalog, flags);
        final plans = <int>[];
        final confusions = <int>[];
        final scoped = <int>[];
        for (var run = 0; run < 3; run++) {
          final timer = Stopwatch()..start();
          final plan = await planner.plan(catalog, capitals, flags: flags);
          plans.add(timer.elapsedMilliseconds);
          timer
            ..reset()
            ..start();
          await planner.confusions(catalog, flags);
          confusions.add(timer.elapsedMilliseconds);
          timer
            ..reset()
            ..start();
          await planner.confusions(catalog, flags, selected: plan.cards);
          scoped.add(timer.elapsedMilliseconds);
          expect(plan.cards, isNotEmpty);
        }
        // ignore: avoid_print
        print(
          'reviews=$count plan_ms=$plans confusions_ms=$confusions scoped_ms=$scoped',
        );
      } finally {
        await db.close();
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
