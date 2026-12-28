import 'package:flutter_test/flutter_test.dart';
import 'package:geokuna/features/atlas/continent.dart';
import 'package:geokuna/l10n/l10n.dart';

void main() {
  final pl = lookupAppLocalizations(fallbackLocale);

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
      pl.regionName,
      pl.atlasTitle,
      pl.mapTitle,
      pl.symbolsTitle,
      pl.capitalsTitle,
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
