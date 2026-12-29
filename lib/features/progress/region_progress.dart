import 'package:flutter/foundation.dart' show ValueChanged;

import '../../l10n/l10n.dart';
import '../atlas/catalog.dart';
import '../atlas/continent.dart';
import '../learning/learning_types.dart';
import 'progress_map.dart';

/// An area with a review waiting and the categories it waits in.
typedef WaitingArea = ({Country country, List<SkillCategory> categories});

/// One area in „Moja nauka” in the chosen category: what the app styles draw.
class RegionProgress {
  const RegionProgress({
    required this.region,
    required this.category,
    required this.onCategory,
    required this.countries,
    required this.states,
    required this.due,
    required this.waiting,
    required this.started,
    required this.hard,
    required this.status,
    required this.map,
    required this.openCountry,
    required this.openReviews,
    required this.openHard,
  });
  final Continent region;
  final SkillCategory category;
  final ValueChanged<SkillCategory> onCategory;
  final List<Country> countries;
  final Map<String, AreaState> states;
  final Set<String> due;
  final List<WaitingArea> waiting;

  /// Anything was ever answered here.
  final bool started;

  /// Skills marked as hard.
  final int hard;

  /// Level and the share that is up to date.
  final String status;

  /// Null while the shapes are loading.
  final ({Catalog catalog, Map<String, String> flags})? map;
  final ValueChanged<Country> openCountry;
  final void Function() openReviews, openHard;

  int count(AreaState state) => states.values.where((s) => s == state).length;

  /// Counts under the map; null stands for the reviews.
  List<(int, String, AreaState?)> legend(AppLocalizations l10n) => [
    (count(AreaState.qualified), l10n.mapStateQualified, AreaState.qualified),
    (count(AreaState.learning), l10n.mapStateLearning, AreaState.learning),
    (count(AreaState.fresh), l10n.mapStateNew, AreaState.fresh),
    (due.length, l10n.mapStateReview, null),
  ];

  /// The map or album in words.
  String spoken(AppLocalizations l10n) => [
    l10n.progressMapLabel(region.label(l10n)),
    for (final (n, name, _) in legend(l10n)) '$name: $n',
  ].join('. ');

  String waitingFor(AppLocalizations l10n, WaitingArea area) => [
    for (final category in area.categories)
      categoryLabel(l10n, category, region).toLowerCase(),
  ].join(', ');
}

String categoryLabel(
  AppLocalizations l10n,
  SkillCategory category,
  Continent area,
) => switch (category) {
  SkillCategory.map => l10n.tileMap,
  SkillCategory.capitals => l10n.tileCapitals(area.name),
  SkillCategory.flags => area.symbolsLabel(l10n),
  SkillCategory.flagMap => l10n.symbolOnMap(area.name),
};
