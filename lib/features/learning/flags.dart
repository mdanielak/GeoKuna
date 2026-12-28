import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';

import '../../l10n/app_language.dart';
import '../atlas/continent.dart';
import '../atlas/english_names.dart';
import 'capitals.dart';

enum FlagDifficulty { choice, firstLetter, write, map }

class FlagQuestion {
  const FlagQuestion({
    required this.countryId,
    required this.countryName,
    required this.aliases,
    this.conflicts = const [],
    required this.assetPath,
    required this.options,
    required this.sha256,
  });
  factory FlagQuestion.fromJson(Map<String, dynamic> json) => FlagQuestion(
    countryId: json['country_id'] as String,
    conflicts: (json['conflicts'] as List? ?? const []).cast<String>(),
    countryName: json['country_name'] as String,
    aliases: (json['aliases'] as List).cast<String>(),
    assetPath: json['asset_path'] as String,
    sha256: json['sha256'] as String,
    options: (json['options'] as List? ?? const []).cast<String>(),
  );
  final String countryId, countryName, assetPath, sha256;
  final List<String> aliases, options, conflicts;
  String get firstLetter => countryName.substring(0, 1);
  Map<String, dynamic> toJson() => {
    'country_id': countryId,
    'country_name': countryName,
    'aliases': aliases,
    if (conflicts.isNotEmpty) 'conflicts': conflicts,
    'asset_path': assetPath,
    'sha256': sha256,
    'options': options,
  };
}

class FlagCatalog {
  FlagCatalog(this.version, this.facts) {
    if (facts.length < 4 ||
        facts.map((f) => f.countryId).toSet().length != facts.length ||
        facts.map((f) => normalizeAnswer(f.countryName)).toSet().length !=
            facts.length ||
        facts.any(
          (f) =>
              !f.assetPath.startsWith('assets/flags/') ||
              f.assetPath.contains('..') ||
              !f.assetPath.endsWith('.png') ||
              f.sha256.length != 64,
        )) {
      throw const FormatException('Niespójna paczka flag');
    }
  }
  final String version;
  final List<FlagQuestion> facts;
  List<FlagQuestion> questions(List<String> ids, Random random) => ids.map((
    id,
  ) {
    final fact = facts.firstWhere((f) => f.countryId == id);
    final accepted = [
      fact.countryName,
      ...fact.aliases,
    ].map(normalizeAnswer).toSet();
    final others =
        facts
            .where((f) => !accepted.contains(normalizeAnswer(f.countryName)))
            .map((f) => f.countryName)
            .toList()
          ..shuffle(random);
    final options = [fact.countryName, ...others.take(3)]..shuffle(random);
    return FlagQuestion(
      countryId: id,
      countryName: fact.countryName,
      aliases: fact.aliases,
      conflicts: conflictingNames(
        accepted,
        facts.expand((f) => [f.countryName, ...f.aliases]),
      ),
      assetPath: fact.assetPath,
      sha256: fact.sha256,
      options: options,
    );
  }).toList();
  static final _cache = <(Continent, AppLanguage), Future<FlagCatalog>>{};

  @visibleForTesting
  static void clearCache() => _cache.clear();

  static Future<FlagCatalog> load({
    Continent continent = Continent.europe,
    AppLanguage language = AppLanguage.pl,
  }) => _cache[(continent, language)] ??= _loadUncached(continent, language);

  static Future<FlagCatalog> _loadUncached(
    Continent continent,
    AppLanguage language,
  ) async {
    final json = jsonDecode(
      await rootBundle.loadString(continent.contentPath('flags.json')),
    ) as Map<String, dynamic>;
    final facts = (json['flags'] as List).cast<Map<String, dynamic>>();
    if (facts.any((f) => f['status'] != 'verified')) {
      throw const FormatException('Niezweryfikowana flaga');
    }
    final english = await EnglishArea.load(continent);
    return FlagCatalog(json['version'] as String, [
      for (final fact in facts)
        FlagQuestion.fromJson(
          _inLanguage(fact, english[fact['country_id']]!, language),
        ),
    ]);
  }

  /// Shows the name in [language]; the names in both stay accepted.
  static Map<String, dynamic> _inLanguage(
    Map<String, dynamic> fact,
    EnglishArea area,
    AppLanguage language,
  ) {
    final polish = fact['country_name'] as String;
    final shown = language == AppLanguage.pl ? polish : area.name;
    return {
      ...fact,
      'country_name': shown,
      'aliases': otherAnswers(shown, [
        polish,
        ...(fact['aliases'] as List).cast<String>(),
        ...area.names,
      ]),
    };
  }
}

AnswerEvaluation evaluateFlagAnswer(String input, FlagQuestion question) =>
    evaluateTextAnswer(input, [
      question.countryName,
      ...question.aliases,
    ], conflicts: question.conflicts);
