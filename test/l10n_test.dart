import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:geokuna/features/atlas/continent.dart';
import 'package:geokuna/l10n/app_language.dart';
import 'package:geokuna/l10n/l10n.dart';

void main() {
  final pl = lookupAppLocalizations(fallbackLocale);
  final en = lookupAppLocalizations(AppLanguage.en.locale);

  // A missing text would silently appear in Polish.
  test('every text is translated', () {
    Map<String, String> texts(String code) => {
      for (final MapEntry(:key, :value) in (jsonDecode(
        File('lib/l10n/app_$code.arb').readAsStringSync(),
      ) as Map<String, dynamic>).entries)
        if (!key.startsWith('@')) key: value as String,
    };
    expect(texts('en').keys, texts('pl').keys);
    expect(texts('en').values.where(RegExp('[ąćęłńśźż]').hasMatch), [
      'Język / Language',
    ]);
  });

  test('English counts', () {
    expect([0, 1, 2].map(en.daysCount), ['0 days', '1 day', '2 days']);
    expect(en.streakMissed(1, en.daysCount(1)), 'We missed you yesterday!');
    expect(en.offlineMissing(3, 9, 1.25, 1234.5), contains('1,234.5 MB'));
    expect(pl.offlineComplete(12.34), contains('12,3 MB'));
  });

  test('Polish counts use the right form', () {
    expect([0, 1, 2, 5, 12, 22, 25].map(pl.tokensCount), [
      '0 żetonów',
      '1 żeton',
      '2 żetony',
      '5 żetonów',
      '12 żetonów',
      '22 żetony',
      '25 żetonów',
    ]);
    expect([0, 1, 2, 5].map(pl.daysCount), [
      '0 dni',
      '1 dzień',
      '2 dni',
      '5 dni',
    ]);
    expect([1, 3, 5].map(pl.planLeft), [
      'Zostało 1 pytanie w rozpoczętej wyprawie',
      'Zostały 3 pytania w rozpoczętej wyprawie',
      'Zostało 5 pytań w rozpoczętej wyprawie',
    ]);
    expect(pl.streakMissed(1, pl.daysCount(1)), 'Wczoraj Cię tu nie było!');
    expect(pl.streakMissed(2, pl.daysCount(2)), 'Nie było Cię tu przez 2 dni!');
  });

  test('every area has its own name and titles', () {
    for (final text in [
      for (final l10n in [pl, en]) ...[
        l10n.regionName,
        l10n.atlasTitle,
        l10n.mapTitle,
        l10n.symbolsTitle,
        l10n.capitalsTitle,
      ],
    ]) {
      final titles = {for (final area in Continent.values) text(area.name)};
      expect(titles, hasLength(Continent.values.length));
      for (final area in Continent.values) {
        // An unknown name falls through to the id itself.
        expect(text(area.name), isNot(contains(area.name)));
      }
    }
  });
}
