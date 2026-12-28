import 'package:drift/drift.dart';

import '../../core/database/database.dart';
import '../../l10n/l10n.dart';
import 'learning_types.dart';

class Sample {
  const Sample(this.hits, this.total);
  final int hits, total;

  String label(AppLocalizations l10n) => total == 0
      ? l10n.retentionNone
      : l10n.retentionResult((100 * hits / total).round(), hits, total);
}

class Retention {
  const Retention(
    this.week,
    this.month,
    this.recall,
    this.help,
    this.afterMiss,
    this.repeated,
  );
  final Sample week, month, recall, help, afterMiss;
  final int repeated;

  // Measure first answers. Every exposure, including a retry or a different
  // level of the same entry, restarts the delay. Never pool flag → map with
  // flag → name. Use UTC elapsed time, not local calendar boundaries.
  static Future<Retention> load(AppDatabase db, Iterable<String> ids) async {
    final practice = ReviewOrigin.values.where((o) => o.isPractice).toList();
    final row = await db
        .customSelect(
          '''
      WITH exposures AS (
        SELECT r.skill_id, r.rating, r.applied, r.origin, r.reviewed_at,
          r.session_id, r.question_index, c.difficulty,
          LAG(r.reviewed_at) OVER (
            PARTITION BY c.country_id,c.topic,c.difficulty IN ('map','mapEasy','mapVeryEasy')
            ORDER BY r.reviewed_at,r.session_id,r.question_index
          ) AS previous
        FROM memory_reviews r JOIN memory_cards c ON c.id=r.skill_id
        WHERE c.country_id IN (${List.filled(ids.length, '?').join(',')})
      ), graded AS (
        SELECT e.*, e.rating>=2 AS hit, e.difficulty IN ('write','map') AS recall,
          e.difficulty IN ('write','firstLetter') AS written,
          e.reviewed_at-e.previous AS delay,
          LAG(e.rating) OVER (PARTITION BY e.skill_id
            ORDER BY e.reviewed_at,e.session_id,e.question_index) AS prior_rating
        FROM exposures e WHERE e.origin NOT IN (${List.filled(practice.length, '?').join(',')})
      )
      SELECT
        COUNT(*) FILTER(WHERE recall AND applied AND delay>=604800) AS week,
        COUNT(*) FILTER(WHERE recall AND applied AND delay>=604800 AND hit) AS week_hits,
        COUNT(*) FILTER(WHERE recall AND applied AND delay>=2592000) AS month,
        COUNT(*) FILTER(WHERE recall AND applied AND delay>=2592000 AND hit) AS month_hits,
        COUNT(*) FILTER(WHERE recall) AS recall_count,
        COUNT(*) FILTER(WHERE recall AND hit) AS recall_hits,
        COUNT(*) FILTER(WHERE written) AS written_count,
        COUNT(*) FILTER(WHERE written AND a.answer='') AS helped,
        COUNT(*) FILTER(WHERE prior_rating=1 AND g.applied) AS after_miss,
        COUNT(*) FILTER(WHERE prior_rating=1 AND g.applied AND hit) AS recovered,
        COUNT(DISTINCT CASE WHEN prior_rating=1 AND g.rating=1 THEN g.skill_id END) AS repeated
      FROM graded g LEFT JOIN attempts a USING(session_id, question_index)
    ''',
          variables: [
            ...ids.map(Variable.withString),
            for (final o in practice) Variable.withString(o.name),
          ],
        )
        .getSingle();
    int count(String key) => row.read<int>(key);
    return Retention(
      Sample(count('week_hits'), count('week')),
      Sample(count('month_hits'), count('month')),
      Sample(count('recall_hits'), count('recall_count')),
      Sample(count('helped'), count('written_count')),
      Sample(count('recovered'), count('after_miss')),
      count('repeated'),
    );
  }
}
