import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../atlas/continent.dart';

enum _Season { winter, spring, summer, autumn }

/// Selects one illustration for the given local calendar date.
String bannerArt(Continent area, DateTime localDay) {
  // Use UTC for civil date arithmetic so days with DST still count once.
  final day =
      DateTime.utc(
        localDay.year,
        localDay.month,
        localDay.day,
      ).difference(DateTime.utc(1970)).inDays +
      area.index;
  final slot = day % 5;
  final prefix = 'assets/v2/banner_${area.artId}';
  // Year-round 1, seasonal 1, year-round 2, seasonal 2, year-round 3.
  // The cycle ends and starts on distinct year-round scenes even at New Year.
  final variant = slot ~/ 2 + 1;
  if (slot.isEven) return '${prefix}_$variant.webp';

  final northernSeason = (localDay.month % 12) ~/ 3;
  final southern = area == Continent.oceania || area == Continent.southAmerica;
  final season = _Season.values[(northernSeason + (southern ? 2 : 0)) % 4];
  return '${prefix}_${season.name}_$variant.webp';
}

final localClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final localDayProvider = Provider.autoDispose<DateTime>((ref) {
  final now = ref.watch(localClockProvider)();
  final day = DateTime(now.year, now.month, now.day);
  final midnight = DateTime(now.year, now.month, now.day + 1);
  final timer = Timer(midnight.difference(now), ref.invalidateSelf);
  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  ref.onDispose(lifecycle.dispose);
  return day;
});
