import 'dart:convert';

import 'package:flutter/services.dart';

import 'continent.dart';

/// English name, capital and capital note of one area (`names_en.json`).
class EnglishArea {
  EnglishArea.fromJson(Map<String, dynamic> json)
    : name = json['name'] as String,
      aliases = _strings(json['aliases']),
      questionName = json['question_name'] as String?,
      plural = json['plural'] as bool? ?? false,
      mentions = _strings(json['mentions']),
      capital = json['capital'] as String,
      capitalAliases = _strings(json['capital_aliases']),
      capitalPrompt = json['capital_prompt'] as String?,
      capitalNote = json['capital_note'] as String?;

  static List<String> _strings(Object? list) =>
      (list as List? ?? const []).cast<String>();

  final String name, capital;
  final String? questionName, capitalPrompt, capitalNote;
  final bool plural;

  /// Beginnings of words that reveal the area in an English fact.
  final List<String> mentions;
  final List<String> aliases, capitalAliases;

  /// Every accepted English answer, the displayed one first.
  List<String> get names => [name, ...aliases];
  List<String> get capitals => [capital, ...capitalAliases];

  /// Areas of [continent] by id. Loaded in both languages: typed answers
  /// count in Polish and in English.
  static Future<Map<String, EnglishArea>> load(Continent continent) async {
    final json = jsonDecode(
      await rootBundle.loadString('assets/content/names_en.json'),
    ) as Map<String, dynamic>;
    final areas = (json['areas'] as Map<String, dynamic>)[continent.name];
    return {
      for (final MapEntry(:key, :value)
          in (areas as Map<String, dynamic>).entries)
        key: EnglishArea.fromJson(value as Map<String, dynamic>),
    };
  }
}

/// Accepted answers besides [shown], in the order given, without repeats.
List<String> otherAnswers(String shown, Iterable<String> answers) =>
    ({...answers}..remove(shown)).toList();
