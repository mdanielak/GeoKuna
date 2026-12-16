import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../atlas/continent.dart';
import '../settings/app_preferences.dart';
import '../settings/difficulty_sheet.dart';
import 'flags.dart';
import 'learning_types.dart';

class FlagsSetupScreen extends ConsumerWidget {
  const FlagsSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final continent = ref.watch(selectedContinentProvider);
    return Scaffold(
      appBar: regionAppBar(
        context,
        continent: continent,
        title: '${continent.symbolsLabel} ${continent.genitive}',
      ),
      body: SafeArea(
        top: false,
        child: ref
            .watch(appPreferencesProvider)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => LoadError(
                onRetry: () => ref.invalidate(appPreferencesProvider),
              ),
              data: (preferences) => ref
                  .watch(flagsProvider)
                  .when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, _) =>
                        LoadError(onRetry: () => ref.invalidate(flagsProvider)),
                    data: (flags) => ref
                        .watch(dashboardProvider)
                        .when(
                          loading: () =>
                              const Center(child: CircularProgressIndicator()),
                          error: (_, _) => LoadError(
                            onRetry: () => ref.invalidate(dashboardProvider),
                          ),
                          data: (data) {
                            final selectedDifficulty = preferences
                                .difficultyFor(continent);
                            final pending = data.flagsSessions.any(
                              (s) =>
                                  s.row.difficulty == selectedDifficulty.mode,
                            );
                            final pendingMap = data.flagsSessions.any(
                              (s) =>
                                  s.row.difficulty ==
                                  mapDifficultyFor(selectedDifficulty),
                            );
                            return Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 620,
                                ),
                                child: ListView(
                                  padding: const EdgeInsets.all(24),
                                  children: [
                                    Text(
                                      continent == Continent.poland
                                          ? 'Rozpoznawaj herby województw.'
                                          : 'Rozpoznawaj flagi ${continent.areaNoun}.',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${flags.facts.length} ${continent == Continent.poland ? 'herbów' : 'flag'} · 10 pytań w rundzie',
                                    ),
                                    const SizedBox(height: 16),
                                    Card.filled(
                                      child: ListTile(
                                        leading: const Icon(Icons.tune),
                                        title: Text(
                                          'Poziom: ${selectedDifficulty.label}',
                                        ),
                                        subtitle: Text(
                                          selectedDifficulty.description,
                                        ),
                                        trailing: const Icon(Icons.expand_more),
                                        onTap: () => showDifficultySheet(
                                          context,
                                          ref,
                                          continent: continent,
                                          current: selectedDifficulty,
                                          activeSession: pending || pendingMap,
                                          activeNotice: 'Rozpoczęta sesja zachowuje swój poziom; wybór dotyczy innych poziomów i nowych sesji.',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    const Text(
                                      'Przy wpisywaniu dopuszczamy jedną literówkę. Polskie znaki nie są wymagane.',
                                    ),
                                    const SizedBox(height: 16),
                                    FilledButton(
                                      onPressed: () => _start(
                                        context,
                                        ref,
                                        selectedDifficulty.mode,
                                      ),
                                      child: Text(
                                        pending
                                            ? 'Wznów: ${continent == Continent.poland ? 'herby' : 'Rozpoznawaj flagi'}'
                                            : continent == Continent.poland
                                            ? 'Rozpoznawaj herby'
                                            : 'Rozpoznawaj flagi',
                                      ),
                                    ),
                                    const SizedBox(height: 28),
                                    Text(
                                      '${continent.symbolLabel} na mapie',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Rozpoznaj ${continent == Continent.poland ? 'herb' : 'flagę'} i wskaż ${continent.areaAccusative} na mapie. Masz trzy próby.',
                                    ),
                                    const SizedBox(height: 12),
                                    FilledButton.tonalIcon(
                                      onPressed: () => _start(
                                        context,
                                        ref,
                                        FlagDifficulty.map.name,
                                      ),
                                      icon: const Icon(Icons.public),
                                      label: Text(
                                        pendingMap
                                            ? 'Wznów: Wskaż na mapie'
                                            : 'Wskaż na mapie',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                  ),
            ),
      ),
    );
  }

  Future<void> _start(BuildContext context, WidgetRef ref, String mode) async {
    await context.push('/learn?topic=flags&level=$mode');
    if (context.mounted) invalidateProgressProviders(ref.invalidate);
  }
}
