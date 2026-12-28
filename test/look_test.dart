import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geokuna/app/theme.dart';
import 'package:geokuna/features/atlas/continent.dart';
import 'package:geokuna/features/atlas/continent_chips.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('control edges and progress stand out from the background', () {
    double contrast(Color a, Color b) {
      final (x, y) = (a.computeLuminance() + .05, b.computeLuminance() + .05);
      return x > y ? x / y : y / x;
    }

    expect(
      contrast(GeoTheme.progress, GeoTheme.progressTrack),
      greaterThanOrEqualTo(2.99),
    );
    for (final surface in [GeoTheme.ivory, GeoTheme.paper]) {
      expect(contrast(GeoTheme.fieldBorder, surface), greaterThan(3));
    }
  });

  testWidgets('the row of areas opens at the selected one', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: ContinentChips(continent: Continent.poland)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final chip = tester.getRect(find.widgetWithText(ChoiceChip, 'Polska'));
    expect(chip.left, greaterThanOrEqualTo(0));
    expect(chip.right, lessThanOrEqualTo(390));
  });
}
