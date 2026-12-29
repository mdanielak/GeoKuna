import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geokuna/app/providers.dart';
import 'package:geokuna/app/style/app_style.dart';
import 'package:geokuna/app/style/geo_look.dart';
import 'package:geokuna/app/style/postcard_parts.dart';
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

  test('letters and edges of every style keep their contrast', () {
    double contrast(Color a, Color b) {
      final light = [a.computeLuminance(), b.computeLuminance()]..sort();
      return (light.last + .05) / (light.first + .05);
    }

    for (final style in AppStyle.values) {
      final theme = GeoTheme.of(style);
      final look = GeoLook.forStyle(style);
      final colors = theme.extension<GeoColors>()!;
      final scheme = theme.colorScheme;
      for (final (name, front, back, least) in [
        for (final (name, paper) in [
          ('paper', look.paper),
          ('surface', look.surface),
          ('card', look.card),
        ]) ...[
          ('ink on $name', look.ink, paper, 7),
          ('muted on $name', look.mutedInk, paper, 4.5),
          ('field on $name', look.fieldBorder, paper, 2.7),
        ],
        ('link', look.primary, look.paper, 4.5),
        ('button', look.onPrimary, look.primary, 4.5),
        ('chip', Colors.white, look.accent, 4.5),
        ('bar', look.onBar, look.bar, 7),
        ('tabs', look.onNavBar, look.navBar, 7),
        ('progress', look.progress, look.progressTrack, 3),
        ('tonal', scheme.onSecondaryContainer, scheme.secondaryContainer, 4.5),
        ('good', colors.onCorrectContainer, colors.correctContainer, 4.5),
        ('bad', colors.onWrongContainer, colors.wrongContainer, 4.5),
        ('typo', colors.onTypoContainer, colors.typoContainer, 4.5),
        ('trivia', colors.onTriviaContainer, colors.triviaContainer, 4.5),
        ('trivia title', colors.triviaTitle, colors.triviaContainer, 4.5),
        ('wrong button', colors.wrong, look.paper, 4.5),
        ('letter', PostcardColors.pen, PostcardColors.letter, 4.5),
      ]) {
        expect(
          contrast(front, back),
          greaterThanOrEqualTo(least),
          reason: '${style.name}: $name',
        );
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
