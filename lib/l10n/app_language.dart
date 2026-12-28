import 'package:flutter/widgets.dart' show Locale;

/// Languages of the texts and of the bundled names and facts.
enum AppLanguage {
  pl(Locale('pl')),

  /// British dates, like the spelling of the texts and facts.
  en(Locale('en', 'GB'));

  const AppLanguage(this.locale);
  final Locale locale;

  /// The first supported language of a phone or browser; otherwise English.
  static AppLanguage ofDevice(Iterable<Locale> locales) => locales
      .map((l) => values.asNameMap()[l.languageCode])
      .nonNulls
      .followedBy([en])
      .first;
}

/// The language set in Settings; [system] follows the phone or browser.
enum LanguageChoice {
  system(null),
  pl(AppLanguage.pl),
  en(AppLanguage.en);

  const LanguageChoice(this.language);
  final AppLanguage? language;
}
