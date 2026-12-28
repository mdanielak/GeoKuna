import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geokuna/app/providers.dart';
import 'package:geokuna/features/atlas/catalog.dart';
import 'package:geokuna/features/atlas/continent.dart';
import 'package:geokuna/features/learning/learning_progress.dart';
import 'package:geokuna/features/learning/streaks.dart';
import 'package:geokuna/features/progress/learning_overview_screen.dart';
import 'package:geokuna/features/progress/progress_map.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a tap finds large areas, islands and markers everywhere', (
    tester,
  ) async {
    for (final area in Continent.values) {
      final catalog = (await tester.runAsync(
        () => Catalog.load(continent: area),
      ))!;
      final height = ProgressMap.heightFor(area, 358);
      final tapped = <String>{};
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 358,
              height: height,
              child: ProgressMap(
                key: ValueKey(area),
                catalog: catalog,
                states: const {},
                due: const {},
                onSelected: (c) => tapped.add(c.id),
              ),
            ),
          ),
        ),
      );
      final box = tester.getRect(find.byType(ProgressMap));
      for (var x = 2.0; x < box.width; x += 4) {
        for (var y = 2.0; y < box.height; y += 4) {
          await tester.tapAt(box.topLeft + Offset(x, y));
        }
      }
      // Tiny neighbours may share a spot; the list covers those.
      expect(
        tapped.length / catalog.countries.length,
        greaterThan(.8),
        reason: area.name,
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('counts follow the category; reviews are listed', (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final catalog = (await tester.runAsync(Catalog.load))!;
    LearningProgressEntry entry(
      String id,
      String topic, {
      bool qualified = false,
      bool review = false,
      int count = 0,
    }) => LearningProgressEntry(
      id: '$topic:$id',
      country: catalog.country(id),
      topic: topic,
      difficulty: topic == 'map' ? 'map' : 'write',
      status: review
          ? LearningProgressStatus.review
          : count > 0
          ? LearningProgressStatus.practising
          : LearningProgressStatus.insufficient,
      reviewCount: count,
      due: null,
      lastReview: null,
      qualified: qualified,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          areaMapProvider(Continent.europe).overrideWith(
            (ref) async => (catalog: catalog, flags: const <String, String>{}),
          ),
          continentProgressProvider(Continent.europe).overrideWith(
            (ref) async => [
              entry('POL', 'map', qualified: true, review: true, count: 3),
              entry('DEU', 'map', qualified: true, count: 2),
              entry('FRA', 'map', count: 1),
              entry('ITA', 'map'),
              entry('POL', 'capitals', count: 1),
              entry('DEU', 'capitals', review: true, count: 1),
            ],
          ),
          continentAchievementsProvider(Continent.europe)
              .overrideWith((ref) async => const []),
          continentStreakProvider(Continent.europe).overrideWith(
            (ref) async =>
                const StreakSummary(current: 0, best: 0, practisedToday: false),
          ),
        ],
        child: const MaterialApp(
          home: LearningOverviewScreen(continent: Continent.europe),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(
        'Mapa postępu: Europa. Zaliczone: 2. W nauce: 1. Nowe: 1. Powtórka: 1',
      ),
      findsOneWidget,
    );
    expect(find.text('Do powtórki'), findsOneWidget);
    expect(find.text('Polska'), findsOneWidget);
    expect(find.text('Niemcy'), findsOneWidget);
    expect(find.text('Francja'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Stolice'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(
        'Mapa postępu: Europa. Zaliczone: 0. W nauce: 2. Nowe: 0. Powtórka: 1',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
