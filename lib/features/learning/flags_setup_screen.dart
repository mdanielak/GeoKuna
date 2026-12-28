import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../l10n/l10n.dart';
import '../settings/app_preferences.dart';
import '../settings/difficulty_sheet.dart';
import 'flags.dart';
import 'learning_types.dart';

class FlagsSetupScreen extends ConsumerWidget {
  const FlagsSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final continent = ref.watch(selectedContinentProvider);
    return Scaffold(
      appBar: regionAppBar(
        context,
        continent: continent,
        title: l10n.symbolsTitle(continent.name),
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
                                      l10n.flagsSetupTitle(continent.name),
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      l10n.flagsSetupCount(
                                        flags.facts.length,
                                        continent.name,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Card.filled(
                                      child: ListTile(
                                        leading: const Icon(Icons.tune),
                                        title: Text(
                                          l10n.levelLabel(
                                            selectedDifficulty.label(l10n),
                                          ),
                                        ),
                                        subtitle: Text(
                                          selectedDifficulty.description(l10n),
                                        ),
                                        trailing: const Icon(Icons.expand_more),
                                        onTap: () => showDifficultySheet(
                                          context,
                                          ref,
                                          continent: continent,
                                          current: selectedDifficulty,
                                          activeSession: pending || pendingMap,
                                          activeNotice:
                                              l10n.activeSessionLevelNotice,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Text(l10n.flagsSetupTypo),
                                    const SizedBox(height: 16),
                                    FilledButton(
                                      onPressed: () => _start(
                                        context,
                                        ref,
                                        selectedDifficulty.mode,
                                      ),
                                      child: Text(
                                        pending
                                            ? l10n.flagsResume(continent.name)
                                            : l10n.flagsStart(continent.name),
                                      ),
                                    ),
                                    const SizedBox(height: 28),
                                    Text(
                                      l10n.symbolOnMap(continent.name),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(l10n.flagsMapHelp(continent.name)),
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
                                            ? l10n.flagsMapResume
                                            : l10n.flagsMapStart,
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
