import 'dart:convert';

import 'package:flutter/services.dart';

import '../../l10n/app_language.dart';

/// A source-backed fact from the locally bundled country trivia catalogue.
class CountryTriviaFact {
  const CountryTriviaFact({
    required this.id,
    required this.text,
    this.sourceUrl = '',
  });

  final String id;
  final String text;

  /// Only in the Polish pack, which holds the sources of both languages.
  final String sourceUrl;
}

/// Read-only country facts. No network is required when answering questions.
class CountryTriviaCatalog {
  CountryTriviaCatalog._(this._facts, this.version, this.language);

  final Map<String, List<CountryTriviaFact>> _facts;

  /// Pack version, e.g. `flag-trivia-0.2.0`.
  final String version;
  final AppLanguage language;

  static const countryAsset = 'assets/content/country_trivia.json';
  static const flagAsset = 'assets/content/flag_trivia.json';
  static const capitalAsset = 'assets/content/capital_trivia.json';

  static Future<CountryTriviaCatalog> load({
    String asset = countryAsset,
    AppLanguage language = AppLanguage.pl,
  }) async {
    if (language == AppLanguage.en) return _loadEnglish(asset);
    final decoded =
        jsonDecode(await rootBundle.loadString(asset)) as Map<String, dynamic>;
    final countries = decoded['countries'] as Map<String, dynamic>;
    return CountryTriviaCatalog._(
      Map.unmodifiable({
        for (final entry in countries.entries)
          entry.key: List<CountryTriviaFact>.unmodifiable(
            (entry.value as List<dynamic>).map((raw) {
              final fact = raw as Map<String, dynamic>;
              return CountryTriviaFact(
                id: fact['id'] as String,
                text: fact['text'] as String,
                sourceUrl: fact['source_url'] as String,
              );
            }),
          ),
      }),
      decoded['version'] as String,
      AppLanguage.pl,
    );
  }

  /// The English texts keep the ids and order of the Polish pack, so a
  /// question shows the same fact in both languages.
  static Future<CountryTriviaCatalog> _loadEnglish(String asset) async {
    final decoded = jsonDecode(
      await rootBundle.loadString(asset.replaceFirst('.json', '_en.json')),
    ) as Map<String, dynamic>;
    return CountryTriviaCatalog._(
      Map.unmodifiable({
        for (final MapEntry(:key, :value)
            in (decoded['countries'] as Map<String, dynamic>).entries)
          key: List<CountryTriviaFact>.unmodifiable([
            for (final fact in (value as Map<String, dynamic>).entries)
              CountryTriviaFact(id: fact.key, text: fact.value as String),
          ]),
      }),
      decoded['translation_of'] as String,
      AppLanguage.en,
    );
  }

  List<CountryTriviaFact> factsFor(String countryId) =>
      _facts[countryId] ?? const [];

  /// A bounded hash is stable across app restarts, Dart VM and web runtimes.
  ///
  /// Facts naming any of [avoid] (`Country.mentions` of the areas asked later
  /// in the same series) are skipped, so a fact never gives away an answer.
  CountryTriviaFact? pick(
    String countryId, {
    required String seed,
    Iterable<String> avoid = const [],
  }) {
    final patterns = [
      for (final name in avoid)
        language == AppLanguage.pl ? _stem(name) : _beginning(name),
    ].nonNulls.toList();
    final facts = factsFor(countryId)
        .where((f) => !patterns.any((p) => p.hasMatch(f.text)))
        .toList();
    if (facts.isEmpty) return null;
    var hash = 0;
    for (final byte in utf8.encode('$countryId\u0000$seed')) {
      hash = (hash * 31 + byte) & 0x3fffffff;
    }
    return facts[hash % facts.length];
  }

  /// English mentions are listed as beginnings of words; case matters, so
  /// "Turkey" is not a turkey and "Polish" is not polish.
  static RegExp _beginning(String mention) =>
      RegExp('(^|[^\\p{L}])${RegExp.escape(mention)}', unicode: true);

  /// Word-start match on the first four letters of the longest word of a
  /// country name, which also catches Polish inflected forms.
  static RegExp? _stem(String name) {
    final words = name.split(RegExp(r'[\s-]+'))
      ..sort((a, b) => b.length - a.length);
    if (words.isEmpty || words.first.length < 4) return null;
    final stem = RegExp.escape(words.first.substring(0, 4));
    return RegExp('(^|[^\\p{L}])$stem', caseSensitive: false, unicode: true);
  }
}
