import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geokuna/app/app.dart';
import 'package:geokuna/app/providers.dart';
import 'package:geokuna/core/database/database.dart';
import 'package:geokuna/features/atlas/catalog.dart';
import 'package:geokuna/features/atlas/continent.dart';
import 'package:geokuna/features/learning/capitals.dart';
import 'package:geokuna/features/learning/country_trivia.dart';
import 'package:geokuna/features/learning/flags.dart';
import 'package:geokuna/features/learning/session_repository.dart';
import 'package:geokuna/features/settings/app_preferences.dart';
import 'package:geokuna/l10n/app_language.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the first supported language of the device wins, else English', () {
    AppLanguage of(List<String> codes) =>
        AppLanguage.ofDevice(codes.map(Locale.new));
    expect(of(['pl', 'en']), AppLanguage.pl);
    expect(of(['de', 'pl', 'en']), AppLanguage.pl);
    expect(of(['en', 'pl']), AppLanguage.en);
    expect(of(['de']), AppLanguage.en);
    expect(of([]), AppLanguage.en);
  });

  test('old progress keeps Polish; a new learner follows the phone', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final store = AppPreferencesStore(db);
    await store.initLanguage();
    await SessionRepository(db).start(['POL']);
    await store.initLanguage();
    expect((await store.load()).language, LanguageChoice.system);

    // Progress from before the choice existed, e.g. from an older backup.
    await db.delete(db.appPreferenceEntries).go();
    await store.initLanguage();
    expect((await store.load()).language, LanguageChoice.pl);
  });

  test('names in both languages count for the same area everywhere', () async {
    for (final area in Continent.values) {
      final (pl, en) = (
        await _load(area, AppLanguage.pl),
        await _load(area, AppLanguage.en),
      );
      for (final (shown, other) in [(pl, en), (en, pl)]) {
        final ids = [for (final c in shown.catalog.countries) c.id];
        expect(ids.toSet(), {for (final c in other.catalog.countries) c.id});
        for (final q in shown.flags.questions(ids, Random(1))) {
          final id = q.countryId;
          expect(q.countryName, shown.catalog.country(id).name);
          expect(q.options, contains(q.countryName));
          for (final name in [q.countryName, other.catalog.country(id).name]) {
            final result = evaluateFlagAnswer(name, q);
            expect(result.correct, isTrue, reason: '$id $name');
            expect(result.typoAccepted, isFalse, reason: '$id $name');
          }
          for (final foreign in other.catalog.countries) {
            if (foreign.id == id) continue;
            expect(
              evaluateFlagAnswer(foreign.name, q).correct,
              isFalse,
              reason: '$id ${foreign.name}',
            );
          }
        }
        for (final q in shown.capitals.questions(ids, Random(1))) {
          final id = q.fact.countryId;
          for (final fact in other.capitals.facts) {
            final result = evaluateCapitalAnswer(fact.name, q.fact);
            expect(
              (result.correct, result.typoAccepted),
              (fact.countryId == id, false),
              reason: '$id ${fact.name}',
            );
          }
        }
      }
    }
  });

  test('English texts of special areas', () async {
    final europe = await _load(Continent.europe, AppLanguage.en);
    expect(europe.catalog.country('NLD').questionName, 'the Netherlands');
    expect(europe.capitals.facts.map((f) => f.name), contains('Warsaw'));
    final bern = europe.capitals.facts.firstWhere((f) => f.countryId == 'CHE');
    expect(bern.prompt, startsWith('Which city'));
    expect(bern.note, contains('federal city'));
    final warsaw = europe.capitals.facts.firstWhere(
      (f) => f.countryId == 'POL',
    );
    expect((warsaw.prompt, warsaw.note), (CapitalFact.defaultPrompt, ''));

    final poland = await _load(Continent.poland, AppLanguage.en);
    final masovian = poland.flags.questions(['PL-14'], Random(1)).single;
    for (final name in [
      'Mazowieckie',
      'Masovian',
      'Mazowieckie Voivodeship',
      'mazowieckie',
    ]) {
      expect(evaluateFlagAnswer(name, masovian).correct, isTrue, reason: name);
    }

    // The atoll and the seat of government on it both count, also in Polish.
    final oceania = await _load(Continent.oceania, AppLanguage.pl);
    for (final MapEntry(key: id, value: name) in {
      'MHL': 'Majuro',
      'KIR': 'Tarawa',
      'TUV': 'Funafuti',
    }.entries) {
      final fact = oceania.capitals.facts.firstWhere((f) => f.countryId == id);
      expect(evaluateCapitalAnswer(name, fact).correct, isTrue, reason: name);
    }
  });

  test('a whole name in the other language needs no first letter', () async {
    final flags = (await _load(Continent.europe, AppLanguage.en)).flags;
    final germany = flags.questions(['DEU'], Random(1)).single;
    for (final (typed, saved) in [
      ('ermany', 'Germany'),
      ('Germany', 'Germany'),
      ('Niemcy', 'Niemcy'),
    ]) {
      final (answer, result) = resolveFirstLetterAnswer(
        germany.firstLetter,
        typed,
        (c) => evaluateFlagAnswer(c, germany),
      );
      expect((answer, result.correct), (saved, true));
      expect(result.typoAccepted, isFalse);
    }
  });

  test('English facts are the same facts and hide later answers', () async {
    final europe = await _load(Continent.europe, AppLanguage.en);
    for (final asset in [
      CountryTriviaCatalog.countryAsset,
      CountryTriviaCatalog.capitalAsset,
      CountryTriviaCatalog.flagAsset,
    ]) {
      final pl = await CountryTriviaCatalog.load(asset: asset);
      final en = await CountryTriviaCatalog.load(
        asset: asset,
        language: AppLanguage.en,
      );
      expect(en.version, pl.version);
      for (final c in europe.catalog.countries) {
        expect(
          en.pick(c.id, seed: 's')?.id,
          pl.pick(c.id, seed: 's')?.id,
          reason: c.id,
        );
      }
    }
    // „In March 2007, 170 Swiss soldiers … marched into Liechtenstein.”
    final facts = await CountryTriviaCatalog.load(language: AppLanguage.en);
    expect(facts.factsFor('LIE').any((f) => f.text.contains('Swiss')), isTrue);
    for (var i = 0; i < 30; i++) {
      final fact = facts.pick(
        'LIE',
        seed: 's$i',
        avoid: europe.catalog.country('CHE').mentions,
      );
      expect(fact!.text.contains('Swiss'), isFalse);
    }
  });

  testWidgets('changing the language changes the texts, not the progress', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    addTearDown(
      () => tester.platformDispatcher.localesTestValue = const [Locale('pl')],
    );
    final db = AppDatabase(NativeDatabase.memory());
    await tester.runAsync(() async {
      for (final language in AppLanguage.values) {
        await _load(Continent.europe, language);
      }
    });
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await db.close();
    });
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const GeoKunaApp(),
      ),
    );
    await settle();
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Europe'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(GeoKunaApp)),
    );
    final english = await tester.runAsync(
      () => container.read(catalogProvider.future),
    );
    expect(english!.country('DEU').name, 'Germany');

    final session = (await tester.runAsync(
      () => SessionRepository(db).start(['POL', 'DEU']),
    ))!;
    await tester.runAsync(
      () => SessionRepository(db).guessMap(
        session.row.id,
        0,
        session.targetId,
        {'POL', 'DEU'},
        expectedGuessIndex: 0,
      ),
    );
    final cards = await db.select(db.memoryCards).get();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/settings');
    await settle();
    expect(find.text('Settings'), findsOneWidget);
    await tester.tap(find.text('System default'));
    await settle();
    await tester.tap(find.text('Polski').last);
    await settle();
    expect(find.text('Ustawienia'), findsOneWidget);
    expect((await AppPreferencesStore(db).load()).language, LanguageChoice.pl);
    final polish = await tester.runAsync(
      () => container.read(catalogProvider.future),
    );
    expect(polish!.country('DEU').name, 'Niemcy');
    expect(await db.select(db.memoryCards).get(), cards);
    expect(tester.takeException(), isNull);
  });
}

Future<({Catalog catalog, CapitalCatalog capitals, FlagCatalog flags})> _load(
  Continent continent,
  AppLanguage language,
) async => (
  catalog: await Catalog.load(continent: continent, language: language),
  capitals: await CapitalCatalog.load(continent: continent, language: language),
  flags: await FlagCatalog.load(continent: continent, language: language),
);
