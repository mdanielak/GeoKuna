import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geokuna/app/style/app_style.dart';
import 'package:geokuna/app/style/geo_look.dart';
import 'package:geokuna/features/atlas/continent.dart';
import 'package:geokuna/features/atlas/continent_chips.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('control edges and progress stand out from the background', () {
    double contrast(Color a, Color b) {
      final (x, y) = (a.computeLuminance() + .05, b.computeLuminance() + .05);
      return x > y ? x / y : y / x;
    }

    for (final style in AppStyle.values) {
      final look = GeoLook.forStyle(style);
      expect(
        contrast(look.progress, look.progressTrack),
        greaterThanOrEqualTo(2.99),
        reason: style.name,
      );
      for (final surface in [look.surface, look.paper]) {
        expect(contrast(look.fieldBorder, surface), greaterThan(3));
        expect(contrast(look.mutedInk, surface), greaterThan(4.5));
      }
      expect(contrast(look.accent, Colors.white), greaterThan(4.5));
      expect(contrast(look.onBar, look.bar), greaterThan(4.5));
      expect(contrast(look.onNavBar, look.navBar), greaterThan(4.5));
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
