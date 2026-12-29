import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geokuna/app/providers.dart';
import 'package:geokuna/app/style/app_style.dart';
import 'package:geokuna/app/style/geo_look.dart';
import 'package:geokuna/app/theme.dart';
import 'package:geokuna/core/database/database.dart';
import 'package:geokuna/features/atlas/catalog.dart';
import 'package:geokuna/features/atlas/continent.dart';
import 'package:geokuna/features/home/home_screen.dart';
import 'package:geokuna/features/learning/achievements.dart';
import 'package:geokuna/features/learning/learning_progress.dart';
import 'package:geokuna/features/learning/learning_session.dart';
import 'package:geokuna/features/learning/streaks.dart';
import 'package:geokuna/features/progress/learning_overview_screen.dart';
import 'package:geokuna/features/settings/app_preferences.dart';
import 'package:material_ui/material_ui.dart';

class _Preferences extends AppPreferencesController {
  @override
  Future<AppPreferences> build() async => AppPreferences();
}

void main() {
  testWidgets('every style has its letters in the bundle', (tester) async {
    for (final families in styleFonts.values) {
      for (final (_, files) in families) {
        for (final file in files) {
          final data = await tester.runAsync(
            () => rootBundle.load('assets/fonts/styles/$file.ttf'),
          );
          expect(data!.lengthInBytes, greaterThan(10000), reason: file);
        }
      }
    }
  });

  for (final style in AppStyle.values) {
    testWidgets('${style.name}: Today and the area work on any phone', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final catalog = (await tester.runAsync(Catalog.load))!;
      final medal = CategoryAchievement(
        topic: 'map',
        level: LearningDifficulty.normal,
        earnedMedal: 0,
        earnedAt: null,
        qualifiedCount: 2,
        totalCount: catalog.countries.length,
        inheritedCount: 0,
        learningCount: 1,
      );
      LearningProgressEntry entry(String id, {bool qualified = false}) =>
          LearningProgressEntry(
            id: 'map:$id',
            country: catalog.country(id),
            topic: 'map',
            difficulty: 'map',
            status: LearningProgressStatus.review,
            reviewCount: 1,
            due: null,
            lastReview: null,
            qualified: qualified,
          );
      const streak = StreakSummary(current: 3, best: 5, practisedToday: true);
      Widget app(Widget home) => ProviderScope(
        overrides: [
          appPreferencesProvider.overrideWith(_Preferences.new),
          progressStorageProvider.overrideWith(
            (ref) async => ProgressStorage.device,
          ),
          streakProvider.overrideWith((ref) async => streak),
          achievementsProvider.overrideWith((ref) async => [medal]),
          dailyOverviewProvider.overrideWith(
            (ref) async => const MemoryOverview(
              dueCount: 4,
              newAvailable: 9,
              newRemainingToday: 5,
              reviewedToday: 0,
              nextDue: null,
              plannedCount: 9,
              plannedNewCount: 5,
              activeSession: null,
              otherDueCount: 2,
            ),
          ),
          areaMapProvider(Continent.europe).overrideWith(
            (ref) async => (catalog: catalog, flags: const <String, String>{}),
          ),
          continentProgressProvider(Continent.europe).overrideWith(
            (ref) async => [
              entry('POL', qualified: true),
              entry('BIH'),
              entry('GBR'),
            ],
          ),
          continentAchievementsProvider(Continent.europe)
              .overrideWith((ref) async => [medal]),
          continentStreakProvider(Continent.europe)
              .overrideWith((ref) async => streak),
        ],
        child: MaterialApp(theme: GeoTheme.of(style), home: home),
      );

      for (final (size, text) in const [
        (Size(390, 844), 1.0),
        (Size(320, 568), 2.0),
        (Size(844, 390), 1.0),
      ]) {
        tester.view.physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = text;
        await tester.pumpWidget(app(const HomeScreen()));
        await tester.pumpAndSettle();
        expect(find.text('Rozpocznij wyprawę'), findsOneWidget);
        for (final name in ['Mapa', 'Stolice', 'Flagi']) {
          expect(find.bySemanticsLabel('Trening: $name'), findsOneWidget);
        }
        expect(tester.takeException(), isNull, reason: 'Today $size $text');

        await tester.pumpWidget(
          app(const LearningOverviewScreen(continent: Continent.europe)),
        );
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsLabel(
            'Mapa postępu: Europa. '
            'Zaliczone: 1. W nauce: 2. Nowe: 0. Powtórka: 3',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull, reason: 'area $size $text');
        await tester.pumpWidget(const SizedBox());
      }
      semantics.dispose();
    });
  }
}
