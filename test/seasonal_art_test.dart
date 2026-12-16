import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geokuna/features/atlas/continent.dart';
import 'package:geokuna/features/home/seasonal_art.dart';

void main() {
  test('all eleven scenes rotate without repeats across seasons and years', () {
    for (final area in Continent.values) {
      final allScenes = <String>{};
      String? yesterday;
      for (var i = 0; i < 366 + 365; i++) {
        final day = DateTime(2028, 1, i + 1);
        final art = bannerArt(area, day);
        expect(art, isNot(yesterday), reason: '${area.name} $day');
        expect(
          art,
          bannerArt(area, DateTime(day.year, day.month, day.day, 23)),
        );
        allScenes.add(art);
        yesterday = art;
      }
      expect(allScenes.length, 11, reason: area.name);
    }
  });

  test('each five-day cycle has three year-round and two seasonal scenes', () {
    final months = [1, 4, 7, 10];
    final northernSeasons = ['winter', 'spring', 'summer', 'autumn'];
    for (final area in Continent.values) {
      final southern =
          area == Continent.southAmerica || area == Continent.oceania;
      for (var i = 0; i < months.length; i++) {
        final season = northernSeasons[(i + (southern ? 2 : 0)) % 4];
        final scenes = [
          for (var day = 1; day <= 5; day++)
            bannerArt(area, DateTime(2026, months[i], day)),
        ];
        final prefix = 'assets/v2/banner_${area.artId}';
        expect(
          scenes,
          unorderedEquals([
            for (var n = 1; n <= 3; n++) '${prefix}_$n.webp',
            for (var n = 1; n <= 2; n++) '${prefix}_${season}_$n.webp',
          ]),
          reason: area.name,
        );
      }
    }
  });

  testWidgets('the watched date refreshes at midnight and on resume', (
    tester,
  ) async {
    var now = DateTime(2026, 12, 16, 23, 59, 59);
    final container = ProviderContainer(
      overrides: [localClockProvider.overrideWithValue(() => now)],
    );
    final dates = <DateTime>[];
    final subscription = container.listen(
      localDayProvider,
      (previous, next) => dates.add(next),
      fireImmediately: true,
    );
    addTearDown(container.dispose);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(dates, [DateTime(2026, 12, 16)]);

    now = DateTime(2026, 12, 17);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(dates.last, DateTime(2026, 12, 17));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    now = DateTime(2026, 12, 19, 16);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(Duration.zero);
    expect(dates.last, DateTime(2026, 12, 19));
    subscription.close();
    await tester.pump(Duration.zero);
  });
}
