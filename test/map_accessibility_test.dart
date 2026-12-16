import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geokuna/features/atlas/catalog.dart';
import 'package:geokuna/features/atlas/country_map.dart';
import 'package:geokuna/features/settings/app_preferences.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'map actions use spatial labels and can zoom and select a microstate',
    (tester) async {
      final catalog = (await tester.runAsync(Catalog.load))!;
      final selected = <String>[];
      Widget map({bool locked = false, Set<String> wrong = const {}}) =>
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 390,
                height: 450,
                child: CountryMap(
                  catalog: catalog,
                  appearance: MapAppearance.atlas,
                  quizMode: true,
                  targetId: 'DEU',
                  wrongCountryIds: wrong,
                  locked: locked,
                  onSelected: selected.add,
                ),
              ),
            ),
          );

      Finder area(String id) => find.descendant(
        of: find.byKey(ValueKey('map-area-$id')),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              (widget.properties.label?.contains('Położenie:') ?? false),
        ),
      );
      MapCamera camera() =>
          MapCamera.of(tester.element(find.byType(PolygonLayer<String>)));

      await tester.pumpWidget(map());
      await tester.pumpAndSettle();
      final mapNode = tester.getSemantics(find.bySemanticsLabel('Mapa'));
      final initialCenter = camera().center;
      mapNode.owner!.performAction(
        mapNode.id,
        SemanticsAction.customAction,
        CustomSemanticsAction.getIdentifier(
          const CustomSemanticsAction(label: 'Przesuń na wschód'),
        ),
      );
      await tester.pumpAndSettle();
      expect(camera().center.longitude, greaterThan(initialCenter.longitude));

      final vatican = tester.getSemantics(area('VAT'));
      final data = vatican.getSemanticsData();
      expect(data.label, contains('Małe państwo'));
      expect(data.label, isNot(contains('Watykan')));
      expect(tester.getSemantics(area('DEU')).label, isNot(contains('Niemcy')));
      final overview = camera().zoom;
      vatican.owner!.performAction(
        vatican.id,
        SemanticsAction.customAction,
        CustomSemanticsAction.getIdentifier(
          const CustomSemanticsAction(label: 'Przybliż ten obszar'),
        ),
      );
      await tester.pumpAndSettle();
      expect(camera().zoom, greaterThan(overview));
      expect(camera().center, catalog.country('VAT').center);
      expect(selected, isEmpty);

      final zoomedVatican = tester.getSemantics(area('VAT'));
      zoomedVatican.owner!.performAction(zoomedVatican.id, SemanticsAction.tap);
      expect(selected, ['VAT']);

      await tester.pumpWidget(map(wrong: {'VAT'}));
      Focus.of(
        tester.element(
          find.descendant(
            of: find.byKey(const ValueKey('map-area-SMR')),
            matching: find.byType(DecoratedBox),
          ),
        ),
      ).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(selected, ['VAT', 'SMR']);

      await tester.pumpWidget(map(locked: true, wrong: {'VAT', 'SMR'}));
      expect(
        tester
            .getSemantics(area('VAT'))
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isFalse,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(selected, ['VAT', 'SMR']);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
