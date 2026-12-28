import '../../l10n/l10n.dart';

enum Continent {
  europe,
  africa,
  asia,
  northAmerica,
  southAmerica,

  /// Its map data uses longitudes shifted by 180° (tools: build_map.shift_lon),
  /// so the islands on both sides of the 180° meridian form one map.
  oceania,

  /// Voivodeships (ISO 3166-2 / TERYT ids `PL-02`…).
  poland,

  /// US states (`US-AL`…), Alaska and Hawaii as framed insets.
  usa;

  // Words of the questions: countries, voivodeships (coats of arms, seats
  // of the regional authorities) or US states (flags, state capitals). The
  // texts choose the right form by [name] (`select` in the ARB files).
  String label(AppLocalizations l10n) => l10n.regionName(name);

  /// Feedback label of the correct area: „Państwo: Czechy”.
  String areaSubject(AppLocalizations l10n) => l10n.areaSubject(name);
  String symbolsLabel(AppLocalizations l10n) => l10n.symbolsLabel(name);
  String symbolLabel(AppLocalizations l10n) => l10n.symbolLabel(name);
  String symbolQuestion(AppLocalizations l10n) => l10n.symbolQuestion(name);
  String capitalsLabel(AppLocalizations l10n) => l10n.capitalsLabel(name);
  String capitalSubject(AppLocalizations l10n) => l10n.capitalSubject(name);

  /// Short prompt under the area name in a capital question.
  String capitalPrompt(AppLocalizations l10n) => l10n.capitalPrompt(name);

  /// Screen-reader label for small-area markers during a map quiz.
  String smallAreaMarkerLabel(AppLocalizations l10n) =>
      l10n.smallAreaMarker(name);

  /// Region id of the v2 illustrations (`assets/v2/banner_<id>_<n>`,
  /// `quiz_header_<id>`).
  String get artId => switch (this) {
    europe => 'europa',
    africa => 'afryka',
    asia => 'azja',
    northAmerica => 'ameryka_polnocna',
    southAmerica => 'ameryka_poludniowa',
    oceania => 'oceania',
    poland => 'polska',
    usa => 'usa',
  };

  /// Area of an id: voivodeship, US state or (all alike) a country.
  static Continent ofArea(String id) =>
      id.startsWith('PL-') ? poland : (id.startsWith('US-') ? usa : europe);

  String contentPath(String file) =>
      this == europe ? 'assets/content/$file' : 'assets/content/$name/$file';
}
