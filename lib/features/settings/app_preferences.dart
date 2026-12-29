import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/style/app_style.dart';
import '../../core/database/database.dart';
import '../../l10n/app_language.dart';
import '../../l10n/l10n.dart';
import '../atlas/continent.dart';

/// Shown in this order; the first is the default.
enum MapAppearance {
  relief,
  atlas,
  paper,

  /// Blank school map: only coasts and borders.
  outline;

  String label(AppLocalizations l10n) => l10n.mapAppearanceName(name);
  String description(AppLocalizations l10n) =>
      l10n.mapAppearanceDescription(name);
}

enum LearningDifficulty {
  veryEasy('choice'),
  easy('firstLetter'),
  normal('write'),
  auto('write');

  const LearningDifficulty(this.mode);
  final String mode;

  String label(AppLocalizations l10n) => l10n.levelName(name);
  String description(AppLocalizations l10n) => l10n.levelDescription(name);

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
  few(10, 3),
  medium(12, 5),
  many(15, 7);

  const DailyPace(this.questions, this.newCards);
  final int questions;
  final int newCards;

  String label(AppLocalizations l10n) => l10n.paceName(name);
}

class AppPreferences {
  AppPreferences({
    this.appearance = MapAppearance.relief,
    this.pace = DailyPace.medium,
    this.language = LanguageChoice.system,
    this.style = AppStyle.classic,
    Map<Continent, LearningDifficulty> difficulties = const {},
  }) : difficulties = Map.unmodifiable(difficulties);
  final MapAppearance appearance;
  final DailyPace pace;
  final LanguageChoice language;
  final AppStyle style;
  final Map<Continent, LearningDifficulty> difficulties;
  LearningDifficulty difficultyFor(Continent continent) =>
      difficulties[continent] ?? LearningDifficulty.auto;
}

class AppPreferencesStore {
  const AppPreferencesStore(this.db);
  final AppDatabase db;

  static const _languageKey = 'language';

  /// Decides the language once. GeoKuna was Polish only, so progress (also
  /// from an older backup) without a language keeps Polish; a new learner
  /// follows the phone.
  Future<void> initLanguage() async {
    final saved = await (db.select(
      db.appPreferenceEntries,
    )..where((e) => e.key.equals(_languageKey))).getSingleOrNull();
    if (saved != null) return;
    final started = await (db.select(db.sessions)..limit(1)).get();
    await setLanguage(
      started.isEmpty ? LanguageChoice.system : LanguageChoice.pl,
    );
  }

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
      language:
          LanguageChoice.values
              .where((v) => v.name == entries[_languageKey])
              .firstOrNull ??
          LanguageChoice.system,
      style:
          AppStyle.values
              .where((v) => v.name == entries['app_style'])
              .firstOrNull ??
          AppStyle.classic,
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
  Future<void> setLanguage(LanguageChoice language) =>
      _write(_languageKey, language.name);
  Future<void> setStyle(AppStyle style) => _write('app_style', style.name);
  Future<void> setDifficulty(
    Continent continent,
    LearningDifficulty difficulty,
  ) => _write('difficulty_${continent.name}', difficulty.name);

  /// True once per [day] and area: the new token is shown only the first time.
  Future<bool> claimTokenPopup(Continent continent, String day) =>
      db.transaction(() async {
        final key = 'token_popup_${continent.name}';
        final shown = await (db.select(
          db.appPreferenceEntries,
        )..where((e) => e.key.equals(key))).getSingleOrNull();
        if (shown?.value == day) return false;
        await _write(key, day);
        return true;
      });
}

class AppPreferencesController extends AsyncNotifier<AppPreferences> {
  Future<void> _pending = Future.value();
  late AppPreferencesStore _store;

  @override
  Future<AppPreferences> build() async {
    final store = _store = AppPreferencesStore(ref.watch(databaseProvider));
    await store.initLanguage();
    return store.load();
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
  Future<void> setLanguage(LanguageChoice language) =>
      _save(() => _store.setLanguage(language));
  Future<void> setStyle(AppStyle style) => _save(() => _store.setStyle(style));
  Future<void> setDifficulty(
    Continent continent,
    LearningDifficulty difficulty,
  ) => _save(() => _store.setDifficulty(continent, difficulty));
}

final appPreferencesProvider =
    AsyncNotifierProvider<AppPreferencesController, AppPreferences>(
      AppPreferencesController.new,
    );
