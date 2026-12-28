import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geokuna/core/database/database.dart';
import 'package:geokuna/features/learning/retention.dart';
import 'package:geokuna/l10n/l10n.dart';

void main() {
  final pl = lookupAppLocalizations(fallbackLocale);
  test(
    'delays count exposures at other levels but never award practice',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final start = DateTime.utc(2026, 1, 1);
      await db
          .into(db.sessions)
          .insert(
            SessionsCompanion.insert(
              id: 'x',
              countryIds: '[]',
              createdAt: start,
            ),
          );
      for (final format in ['write', 'choice']) {
        await db
            .into(db.memoryCards)
            .insert(
              MemoryCardsCompanion.insert(
                id: 'flags:POL:$format',
                countryId: 'POL',
                topic: 'flags',
                difficulty: format,
              ),
            );
      }
      var i = 0;
      Future<void> add(
        int day,
        int rating, {
        String format = 'write',
        String origin = 'daily',
        String answer = 'x',
      }) async {
        final now = start.add(Duration(days: day));
        await db
            .into(db.memoryReviews)
            .insert(
              MemoryReviewsCompanion.insert(
                sessionId: 'x',
                questionIndex: i,
                skillId: 'flags:POL:$format',
                rating: rating,
                reviewedAt: now,
                wasNew: i == 0,
                applied: origin == 'daily',
                origin: origin,
              ),
            );
        await db
            .into(db.attempts)
            .insert(
              AttemptsCompanion.insert(
                sessionId: 'x',
                questionIndex: i++,
                countryId: 'POL',
                answer: answer,
                correct: rating > 1,
                answeredAt: now,
                topic: const Value('flags'),
                difficulty: Value(format),
              ),
            );
      }

      expect((await Retention.load(db, ['POL'])).week.label(pl), 'Brak prób');
      await add(0, 1, answer: '');
      await add(0, 3, origin: 'retry');
      await add(7, 1);
      await add(36, 3, format: 'choice');
      await add(37, 3);
      await add(67, 3);
      final stats = await Retention.load(db, ['POL']);
      expect(stats.week.label(pl), '50% (1 z 2)');
      expect(stats.month.label(pl), '100% (1 z 1)');
      expect(stats.recall.label(pl), '50% (2 z 4)');
      expect(stats.help.label(pl), '25% (1 z 4)');
      expect(stats.afterMiss.label(pl), '50% (1 z 2)');
      expect(stats.repeated, 1);
      expect((await Retention.load(db, ['DEU'])).week.total, 0);
    },
  );

  test(
    'flag directions stay separate and historical practice resets delays',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final start = DateTime.utc(2026, 1, 1);
      await db
          .into(db.sessions)
          .insert(
            SessionsCompanion.insert(
              id: 'history',
              countryIds: '[]',
              createdAt: start,
            ),
          );
      for (final format in ['write', 'choice', 'map']) {
        await db
            .into(db.memoryCards)
            .insert(
              MemoryCardsCompanion.insert(
                id: 'flags:POL:$format',
                countryId: 'POL',
                topic: 'flags',
                difficulty: format,
              ),
            );
      }
      var index = 0;
      Future<void> add(
        int day,
        String format, {
        String origin = 'daily',
      }) async {
        final time = start.add(Duration(days: day));
        final practice = origin != 'daily';
        await db
            .into(db.memoryReviews)
            .insert(
              MemoryReviewsCompanion.insert(
                sessionId: 'history',
                questionIndex: index,
                skillId: 'flags:POL:$format',
                rating: origin == 'recognition' ? 0 : 3,
                reviewedAt: time,
                wasNew: false,
                applied: !practice,
                origin: origin,
              ),
            );
        await db
            .into(db.attempts)
            .insert(
              AttemptsCompanion.insert(
                sessionId: 'history',
                questionIndex: index++,
                countryId: 'POL',
                answer: format == 'map' ? 'POL' : 'Polska',
                correct: true,
                answeredAt: time,
                topic: const Value('flags'),
                difficulty: Value(format),
              ),
            );
      }

      await add(0, 'write');
      await add(0, 'map');
      await add(6, 'map');
      await add(7, 'write');
      await add(13, 'map');
      var stats = await Retention.load(db, ['POL']);
      expect(stats.week.label(pl), '100% (2 z 2)');
      expect(stats.recall.label(pl), '100% (5 z 5)');

      await add(19, 'map', origin: 'assisted');
      await add(20, 'choice', origin: 'recognition');
      stats = await Retention.load(db, ['POL']);
      expect(stats.week.label(pl), '100% (2 z 2)');
      expect(stats.recall.label(pl), '100% (5 z 5)');

      await add(25, 'map');
      await add(25, 'write');
      stats = await Retention.load(db, ['POL']);
      expect(stats.week.label(pl), '100% (2 z 2)');
      expect(stats.recall.label(pl), '100% (7 z 7)');
    },
  );
}
