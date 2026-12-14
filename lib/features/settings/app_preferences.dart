import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/database/database.dart';
import '../atlas/continent.dart';

enum MapAppearance {
  atlas('Nowoczesny atlas'),
  paper('Papierowy atlas'),
  relief('Rzeźba terenu');

  const MapAppearance(this.label);
  final String label;
}

enum LearningDifficulty {
  veryEasy('Bardzo łatwy', 'Bliski kadr mapy · wybór A–D', 'choice'),
  easy('Łatwy', 'Lekkie przybliżenie mapy · pierwsza litera', 'firstLetter'),
  normal('Normalny', 'Pełna mapa · samodzielne pisanie', 'write'),
  auto(
    'Automatyczny',
    'Start na normalnym · trudne hasła schodzą niżej',
    'write',
  );

  const LearningDifficulty(this.label, this.description, this.mode);
  final String label;
  final String description;
  final String mode;

  /// Concrete skill tiers stored on cards and medals (excludes [auto]).
  static const fixed = [veryEasy, easy, normal];

  /// Order shown in level pickers: automatic first.
  static const menuOrder = [auto, veryEasy, easy, normal];

  bool get isAuto => this == auto;
  LearningDifficulty get effectiveFixed => isAuto ? normal : this;

  /// One fixed tier down / up (`veryEasy`…`normal`), clamped at the ends.
  LearningDifficulty get easier => effectiveFixed == normal ? easy : veryEasy;
  LearningDifficulty get harder => effectiveFixed == veryEasy ? easy : normal;
}

/// How much Today asks per round: series length and daily new-card budget
/// (shared by all continents and levels).
enum DailyPace {
  few('Mało', 10, 3),
  medium('Średnio', 12, 5),
  many('Dużo', 15, 7);

  const DailyPace(this.label, this.questions, this.newCards);
  final String label;
  final int questions;
  final int newCards;
}

class AppPreferences {
  AppPreferences({
    this.appearance = MapAppearance.relief,
    this.pace = DailyPace.medium,
    Map<Continent, LearningDifficulty> difficulties = const {},
  }) : difficulties = Map.unmodifiable(difficulties);
  final MapAppearance appearance;
  final DailyPace pace;
  final Map<Continent, LearningDifficulty> difficulties;
  LearningDifficulty difficultyFor(Continent continent) =>
      difficulties[continent] ?? LearningDifficulty.auto;
}

class AppPreferencesStore {
  const AppPreferencesStore(this.db);
  final AppDatabase db;

  Future<AppPreferences> load() async {
    final entries = {
      for (final e in await db.select(db.appPreferenceEntries).get())
        e.key: e.value,
    };
    return AppPreferences(
      appearance:
          MapAppearance.values
              .where((v) => v.name == entries['map_appearance'])
              .firstOrNull ??
          MapAppearance.relief,
      pace:
          DailyPace.values
              .where((v) => v.name == entries['daily_pace'])
              .firstOrNull ??
          DailyPace.medium,
      difficulties: {
        for (final continent in Continent.values)
          continent:
              LearningDifficulty.values
                  .where(
                    (v) => v.name == entries['difficulty_${continent.name}'],
                  )
                  .firstOrNull ??
              LearningDifficulty.auto,
      },
    );
  }

  Future<void> _write(String key, String value) => db
      .into(db.appPreferenceEntries)
      .insertOnConflictUpdate(
        AppPreferenceEntriesCompanion.insert(key: key, value: value),
      );
  Future<void> setAppearance(MapAppearance appearance) =>
      _write('map_appearance', appearance.name);
  Future<void> setPace(DailyPace pace) => _write('daily_pace', pace.name);
  Future<void> setDifficulty(
    Continent continent,
    LearningDifficulty difficulty,
  ) => _write('difficulty_${continent.name}', difficulty.name);
}

class AppPreferencesController extends AsyncNotifier<AppPreferences> {
  Future<void> _pending = Future.value();
  late AppPreferencesStore _store;

  @override
  Future<AppPreferences> build() {
    _store = AppPreferencesStore(ref.watch(databaseProvider));
    return _store.load();
  }

  Future<void> _save(Future<void> Function() action) {
    final result = _pending.then((_) async {
      await future;
      await action();
      final saved = await _store.load();
      if (ref.mounted) state = AsyncData(saved);
    });
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<void> setAppearance(MapAppearance appearance) =>
      _save(() => _store.setAppearance(appearance));
  Future<void> setPace(DailyPace pace) => _save(() => _store.setPace(pace));
  Future<void> setDifficulty(
    Continent continent,
    LearningDifficulty difficulty,
  ) => _save(() => _store.setDifficulty(continent, difficulty));
}

final appPreferencesProvider =
    AsyncNotifierProvider<AppPreferencesController, AppPreferences>(
      AppPreferencesController.new,
    );
