import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:geokuna/app/app.dart';
import 'package:geokuna/app/providers.dart';
import 'package:geokuna/core/database/database.dart';
import 'package:geokuna/features/atlas/catalog.dart';
import 'package:geokuna/features/atlas/country_map.dart';
import 'package:geokuna/features/learning/country_trivia.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('map hides solution until third wrong direct tap', (
    tester,
  ) async {
    final catalog = (await tester.runAsync(Catalog.load))!;
    final trivia = (await tester.runAsync(CountryTriviaCatalog.load))!;
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await db.close();
    });
    await db
        .into(db.sessions)
        .insert(
          SessionsCompanion.insert(
            id: 'retries-ui',
            countryIds: '["POL","ESP","FRA"]',
            createdAt: DateTime.now(),
          ),
        );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          catalogProvider.overrideWith((ref) async => catalog),
          countryTriviaProvider.overrideWith((ref) async => trivia),
        ],
        child: const GeoKunaApp(),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(NavigationBar))).go('/learn');
    await tester.pumpAndSettle();
    expect(find.text('Potwierdź'), findsNothing);
    for (var i = 0; i < 3; i++) {
      tester
          .widget<CountryMap>(find.byType(CountryMap))
          .onSelected(['DEU', 'CZE', 'ITA'][i]);
      await tester.pumpAndSettle();
      final map = tester.widget<CountryMap>(find.byType(CountryMap));
      expect(map.correctId, i == 2 ? 'POL' : isNull);
      if (i < 2) {
        expect(find.textContaining('Pozostało prób: ${2 - i}'), findsOneWidget);
        expect(await db.select(db.attempts).get(), isEmpty);
      }
    }
    expect(find.textContaining('Odnaleziono'), findsNothing);
    expect(find.text('Twoje wybory'), findsOneWidget);
    expect(find.text('Niemcy, Czechy, Włochy'), findsOneWidget);
    expect(find.text('Poprawna odpowiedź'), findsOneWidget);
    expect(find.widgetWithText(Card, 'Polska'), findsOneWidget);
    // A fact also follows a miss, on its own card with the kuna and loupe.
    expect(find.text('Czy wiesz, że…'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is ResizeImage &&
            ((w.image as ResizeImage).imageProvider as AssetImage).assetName ==
                'assets/v2/kuna_lupa.webp',
      ),
      findsOneWidget,
    );
    expect((await db.select(db.memoryReviews).get()).single.rating, 1);

    // Found on a later try: the wrong picks, the answer and the try number,
    // with the same countries framed and labelled on the map.
    for (final (target, name, wrong, label, names) in [
      ('ESP', 'Hiszpania', ['DEU'], 'Twój wybór', 'Niemcy'),
      ('FRA', 'Francja', ['DEU', 'CZE'], 'Twoje wybory', 'Niemcy, Czechy'),
    ]) {
      await tester.tap(find.text('Następne pytanie'));
      await tester.pumpAndSettle();
      for (final id in [...wrong, target]) {
        tester.widget<CountryMap>(find.byType(CountryMap)).onSelected(id);
        await tester.pumpAndSettle();
      }
      expect(
        tester.widget<CountryMap>(find.byType(CountryMap)).revealId,
        target,
      );
      for (final text in [
        'Odnaleziono za ${wrong.length + 1}. próbą',
        label,
        names,
        'Poprawna odpowiedź',
        name,
      ]) {
        expect(find.widgetWithText(Card, text), findsOneWidget, reason: text);
      }
    }
  });
}
