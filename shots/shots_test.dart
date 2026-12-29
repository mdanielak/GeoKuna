// GeoKuna screenshot harness for the /shots skill. Copied to the scratchpad and run
// with `flutter test --update-goldens`; never committed as a test.
import 'dart:convert';
import 'dart:io';
import 'dart:math' show Random;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:geokuna/app/app.dart';
import 'package:geokuna/features/learning/token_popup.dart' as popup;
import 'package:geokuna/app/providers.dart';
import 'package:geokuna/app/style/app_style.dart';
import 'package:geokuna/app/style/geo_look.dart';
import 'package:geokuna/features/learning/achievements.dart';
import 'package:geokuna/features/learning/learning_session.dart';
import 'package:geokuna/features/learning/streaks.dart';
import 'package:geokuna/features/settings/app_preferences.dart';
import 'package:geokuna/l10n/app_language.dart';
import 'package:geokuna/core/database/database.dart';
import 'package:geokuna/features/atlas/catalog.dart';
import 'package:geokuna/features/atlas/country_map.dart';
import 'package:geokuna/app/theme.dart';
import 'package:geokuna/features/learning/capitals.dart';
import 'package:geokuna/features/learning/country_trivia.dart';
import 'package:geokuna/features/learning/flags.dart';
import 'package:geokuna/features/atlas/continent.dart';
import 'package:geokuna/features/learning/learning_progress.dart';
import 'package:material_ui/material_ui.dart';

final sdk = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';

void trace(String s) => File('/tmp/trace').writeAsStringSync('$s\n', mode: FileMode.append);

Future<void> loadFonts() async {
  final roboto = FontLoader('Roboto');
  for (final w in ['Regular', 'Medium', 'Bold', 'Light', 'Black']) {
    roboto.addFont(
      Future.value(ByteData.sublistView(File('$sdk/Roboto-$w.ttf').readAsBytesSync())),
    );
  }
  await roboto.load();
  final nunito = FontLoader('Nunito')
    ..addFont(Future.value(ByteData.sublistView(File('assets/fonts/Nunito-ExtraBold.ttf').readAsBytesSync())));
  await nunito.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(
      Future.value(
        ByteData.sublistView(File('$sdk/MaterialIcons-Regular.otf').readAsBytesSync()),
      ),
    );
  await icons.load();
}

void main() {
  late Catalog catalog;
  late CapitalCatalog capitals;
  late FlagCatalog flags;
  late CountryTriviaCatalog trivia;

  MemoryOverview? day;
  var area = Continent.europe;
  Future<AppDatabase> app(WidgetTester tester, {Size size = const Size(390, 844), double dpr = 2, double text = 1, Continent continent = Continent.europe}) async {
    area = continent;
    FlagCatalog.clearCache();
    trace('START $continent');
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    imageCache.clear();
    imageCache.clearLiveImages();
    rootBundle.clear();
    await tester.runAsync(loadFonts);
    trace('FONTS');
    imageCache.maximumSizeBytes = 1 << 30;
    imageCache.maximumSize = 20000;
    final data = (await tester.runAsync(() async => (
          await Catalog.load(continent: continent).then((v) { trace('cat'); return v; }),
          await CapitalCatalog.load(continent: continent).then((v) { trace('cap'); return v; }),
          await FlagCatalog.load(continent: continent).then((v) { trace('flag'); return v; }),
          await CountryTriviaCatalog.load(),
        )))!;
    (catalog, capitals, flags, trivia) = data;
    tester.platformDispatcher.localesTestValue = const [Locale('pl')];
    tester.view.physicalSize = size * dpr;
    tester.view.devicePixelRatio = dpr;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await db.close();
    });
    return db;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(() async {
        for (final e in find.byType(Image).evaluate().toList()) {
          await precacheImage((e.widget as Image).image, e);
        }
        await Future<void>.delayed(const Duration(milliseconds: 60));
      });
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> tiles(WidgetTester tester) async {
    final prefix = area == Continent.oceania ? 'oceania_' : 'world_';
    await tester.runAsync(() async {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final context = tester.element(find.byType(GeoKunaApp));
      for (final a in manifest.listAssets()) {
        final n = a.split('/').last;
        if (a.contains('/relief/tiles/') && n.startsWith(prefix) && int.parse(n.split('_')[1]) <= 5) {
          await precacheImage(AssetImage(a), context);
        }
      }
    });
  }

  Future<void> pumpApp(WidgetTester tester, AppDatabase db, {List<LearningProgressEntry>? entries}) async {
    await tester.pumpWidget(ProviderScope(overrides: [
      databaseProvider.overrideWithValue(db),
      if (entries != null) continentProgressProvider(area).overrideWith((ref) async => entries),
      catalogProvider.overrideWith((ref) async => catalog),
      capitalsProvider.overrideWith((ref) async => capitals),
      flagsProvider.overrideWith((ref) async => flags),
      countryTriviaProvider.overrideWith((ref) async => trivia),
    ], child: const GeoKunaApp()));
    await tiles(tester);
    await settle(tester);
    if (area != Continent.europe) {
      ProviderScope.containerOf(tester.element(find.byType(GeoKunaApp))).read(selectedContinentProvider.notifier).select(area);
      await settle(tester);
    }
  }

  Future<void> shot(WidgetTester tester, String name) async {
    trace('shot $name');
    await settle(tester);
    final e = tester.takeException();
    if (e != null) debugPrint('EXC $name: ${e.toString().split('\n').first}');
    await expectLater(find.byType(GeoKunaApp), matchesGoldenFile('out/$name.png'));
  }

  void go(WidgetTester tester, String path) =>
      GoRouter.of(tester.element(find.byType(Scaffold).first)).go(path);

  List<LearningProgressEntry> sample(Catalog c) {
    final out = <LearningProgressEntry>[];
    for (final (i, k) in c.countries.indexed) {
      for (final (topic, diff) in [('map', 'map'), ('capitals', 'write'), ('flags', 'write'), ('flags', 'map')]) {
        final seen = (i % 3 != 0 && topic == 'map') || i % 5 == 0;
        final due = seen && i % 7 == 1;
        out.add(LearningProgressEntry(id: '$topic:${k.id}:$diff', country: k, topic: topic, difficulty: diff,
          status: due ? LearningProgressStatus.review : seen ? LearningProgressStatus.practising : LearningProgressStatus.insufficient,
          reviewCount: seen ? 2 : 0, due: null, lastReview: null, qualified: seen && i % 3 == 1, recoveryProgress: due && i.isEven ? 1 : null));
      }
    }
    return out;
  }

  Future<void> style(WidgetTester tester, AppDatabase db, AppStyle s) async {
    await tester.runAsync(() async {
      for (final (family, files) in styleFonts[s]!) {
        final l = FontLoader(family);
        for (final f in files) {
          l.addFont(Future.value(ByteData.sublistView(File('assets/fonts/styles/$f.ttf').readAsBytesSync())));
        }
        await l.load();
      }
      await AppPreferencesStore(db).setLanguage(LanguageChoice.system);
      await AppPreferencesStore(db).setStyle(s);
    });
  }

  List<CategoryAchievement> medals(Catalog c) => [
    for (final (topic, n) in [('map', 16), ('capitals', 9), ('flags', 7), ('flagMap', 2)])
      for (final level in LearningDifficulty.fixed)
        CategoryAchievement(topic: topic, level: level, earnedMedal: 0, earnedAt: null, qualifiedCount: n * c.countries.length ~/ 47, totalCount: c.countries.length, inheritedCount: 0, learningCount: topic == 'map' ? 14 * c.countries.length ~/ 47 : 3),
  ];

  Future<void> pumpStyled(WidgetTester tester, AppDatabase db, {bool sampleData = true, bool withTiles = false}) async {
    await tester.pumpWidget(ProviderScope(overrides: [
      databaseProvider.overrideWithValue(db),
      if (sampleData) ...[
        continentProgressProvider(area).overrideWith((ref) async => sample(catalog)),
        achievementsProvider.overrideWith((ref) async => medals(catalog)),
        streakProvider.overrideWith((ref) async => const StreakSummary(current: 6, best: 9, practisedToday: true)),
        dailyOverviewProvider.overrideWith((ref) async { if (day == null) throw StateError('x'); return day!; }),
      ],
      catalogProvider.overrideWith((ref) async => catalog),
      capitalsProvider.overrideWith((ref) async => capitals),
      flagsProvider.overrideWith((ref) async => flags),
      countryTriviaProvider.overrideWith((ref) async => trivia),
    ], child: const GeoKunaApp()));
    trace('WIDGET');
    if (area != Continent.europe) {
      ProviderScope.containerOf(tester.element(find.byType(GeoKunaApp))).read(selectedContinentProvider.notifier).select(area);
    }
    trace('PUMPED $area');
    if (withTiles) await tiles(tester);
    trace('TILES');
    await settle(tester);
    trace('SETTLED');
  }

  testWidgets('summary', (tester) async {
    day = const MemoryOverview(dueCount: 4, newAvailable: 20, newRemainingToday: 5, reviewedToday: 0, nextDue: null, plannedCount: 9, plannedNewCount: 5, activeSession: null);
    final db = await app(tester);
    await style(tester, db, AppStyle.classic);
    await tester.runAsync(() async {
      final now = DateTime.now();
      for (var i = 1; i < 7; i++) {
        final d = DateTime(now.year, now.month, now.day - i, 12);
        await db.into(db.activityDays).insert(ActivityDaysCompanion.insert(continent: 'europe', localDate: '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}', recordedAt: d.toUtc(), offsetMinutes: 60));
      }
      await db.into(db.sessions).insert(SessionsCompanion.insert(
        id: 'f', countryIds: jsonEncode(['PRT']), createdAt: DateTime.now(), topic: const Value('flags'), difficulty: const Value('choice'),
        contentVersion: Value(flags.version), questionData: Value(jsonEncode([for (final q in flags.questions(['PRT'], Random(4))) q.toJson()]))));
    });
    await pumpStyled(tester, db, sampleData: false);
    go(tester, '/learn?topic=flags&level=choice');
    await shot(tester, 's_0');
    await tester.tap(find.textContaining('Portugalia'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Sprawdź odpowiedź'));
    await settle(tester);
    await tester.tap(find.byType(FilledButton).last);
    await settle(tester);
    await shot(tester, 's_1');
    await tester.tap(find.text('Super!'));
    await tester.pump(const Duration(seconds: 1));
    await shot(tester, 's_2');
    go(tester, '/learning/europe');
    await settle(tester);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -900));
    await settle(tester);
    final passa = find.text('Passa');
    if (passa.evaluate().isNotEmpty) { await tester.tap(passa.first); await settle(tester); }
    await shot(tester, 's_3');
    final tok = find.textContaining('następny za');
    if (tok.evaluate().isNotEmpty) { await tester.ensureVisible(tok.first); await tester.pump(const Duration(milliseconds: 400)); await shot(tester, 's_4'); await tester.tap(tok.first); await shot(tester, 's_5'); }
  });
}
