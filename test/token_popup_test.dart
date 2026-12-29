import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geokuna/app/providers.dart';
import 'package:geokuna/core/database/database.dart';
import 'package:geokuna/features/learning/streaks.dart';
import 'package:geokuna/features/learning/token_popup.dart';
import 'package:geokuna/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a new token turns in a popup, once a day', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    Future<void> openSummary(Key key) async {
      await tester.pumpWidget(
        ProviderScope(
          key: key,
          overrides: [
            databaseProvider.overrideWithValue(db),
            streakProvider.overrideWith(
              (ref) async => const StreakSummary(
                current: 7,
                best: 7,
                practisedToday: true,
                tokens: 1,
                tokenEarnedToday: true,
              ),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('pl'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const TokenCelebration(child: Text('Podsumowanie')),
          ),
        ),
      );
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 500));
      }
    }

    await openSummary(const ValueKey(1));
    expect(find.byType(SpinningToken), findsOneWidget);
    expect(
      find.text('Gdy opuścisz dzień nauki, uratuje Twoją passę.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Super!'));
    await tester.pump();
    await tester.tap(find.text('Super!'));
    await tester.pumpAndSettle();
    expect(find.byType(SpinningToken), findsNothing);

    await openSummary(const ValueKey(2));
    expect(find.byType(SpinningToken), findsNothing);
  });
}
