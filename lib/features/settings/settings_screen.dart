import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/version.dart';
import '../../core/database/database.dart' show ProgressStorage;
import '../../l10n/app_language.dart';
import '../../l10n/l10n.dart';
import '../atlas/catalog.dart';
import '../atlas/continent.dart';
import 'app_preferences.dart';
import 'progress_backup.dart';
import 'offline_materials_stub.dart'
    if (dart.library.js_interop) 'offline_materials_web.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _all = false;
  late Continent _resetContinent;
  bool _busy = false;
  String? _error;
  String? _backupStatus;

  @override
  void initState() {
    super.initState();
    _resetContinent = ref.read(selectedContinentProvider);
  }

  void _invalidateProgress() => invalidateProgressProviders(ref.invalidate);

  /// Runs one backup action with the shared busy/error state.
  Future<void> _backupAction(Future<String?> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _backupStatus = null;
    });
    try {
      final message = await action();
      if (message != null && mounted) setState(() => _backupStatus = message);
    } on BackupException catch (e) {
      if (mounted) setState(() => _error = e.problem.message(context.l10n));
    } catch (e, st) {
      debugPrint('SettingsScreen backup error: $e\n$st');
      if (mounted) {
        setState(() => _error = context.l10n.backupFileError);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _export() => _backupAction(() async {
    final l10n = context.l10n;
    final backup = ref.read(backupProvider);
    final saved = await FilePicker.saveFile(
      fileName: backup.fileName(DateTime.now()),
      bytes: utf8.encode(await backup.export()),
      mimeType: 'application/json',
      dialogTitle: l10n.backupSaveDialog,
    );
    return saved == null ? null : l10n.backupSaved;
  });

  Future<void> _import() => _backupAction(() async {
    final l10n = context.l10n;
    final file = await FilePicker.pickFile(
      dialogTitle: l10n.backupPickDialog,
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (file == null || !mounted) return null;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.backupLoadConfirmTitle),
        content: Text(l10n.backupLoadConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.backupLoad),
          ),
        ],
      ),
    );
    if (confirmed != true) return null;
    final summary = await ref
        .read(backupProvider)
        .import(utf8.decode(await file.readAsBytes()));
    ref.invalidate(appPreferencesProvider);
    _invalidateProgress();
    return l10n.backupLoaded(summary.answers, summary.days);
  });

  Future<void> _savePreference(
    Future<void> Function(AppPreferencesController) save,
    String error,
  ) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await save(ref.read(appPreferencesProvider.notifier));
    } catch (e, st) {
      debugPrint('SettingsScreen preference error: $e\n$st');
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setAppearance(MapAppearance value) => _savePreference(
    (p) => p.setAppearance(value),
    context.l10n.mapStyleSaveError,
  );

  Future<void> _setPace(DailyPace value) =>
      _savePreference((p) => p.setPace(value), context.l10n.paceSaveError);

  Future<void> _setLanguage(LanguageChoice value) => _savePreference(
    (p) => p.setLanguage(value),
    context.l10n.languageSaveError,
  );

  Future<void> _setDifficulty(Continent continent, LearningDifficulty value) =>
      _savePreference(
        (p) => p.setDifficulty(continent, value),
        context.l10n.levelSaveError,
      );

  Future<void> _reset() async {
    final l10n = context.l10n;
    final continent = _resetContinent;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.resetConfirmTitle),
        content: Text(
          _all
              ? l10n.resetConfirmAll
              : l10n.resetConfirmRegion(continent.label(l10n)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.resetKeep),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.resetConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final reset = ref.read(resetProvider);
      if (_all) {
        await reset.all();
      } else {
        final catalog = await CatalogMeta.load(continent: continent);
        await reset.continent(
          continent,
          catalog.countries.map((c) => c.id).toSet(),
        );
      }
      _invalidateProgress();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.resetDone)));
        context.go('/');
      }
    } catch (e, st) {
      debugPrint('SettingsScreen reset error: $e\n$st');
      if (mounted) {
        setState(() => _error = l10n.resetError);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final preferences = ref.watch(appPreferencesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                if (preferences.value case final value?) ...[
                  // Room for the label on the border of the field.
                  const SizedBox(height: 8),
                  _LanguagePreference(
                    value: value.language,
                    enabled: !_busy,
                    onChanged: _setLanguage,
                  ),
                  const SizedBox(height: 24),
                ],
                Text(
                  l10n.mapLookTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(l10n.mapLookHint),
                const SizedBox(height: 12),
                preferences.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => Text(l10n.settingsLoadError),
                  data: (value) => Column(
                    children: [
                      RadioGroup<MapAppearance>(
                        groupValue: value.appearance,
                        onChanged: (appearance) {
                          if (!_busy &&
                              appearance != null &&
                              appearance != value.appearance) {
                            _setAppearance(appearance);
                          }
                        },
                        child: AbsorbPointer(
                          absorbing: _busy,
                          child: Column(
                            children: [
                              for (final appearance in MapAppearance.values)
                                _AppearanceCard(
                                  appearance: appearance,
                                  selected: value.appearance == appearance,
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card.filled(
                        margin: EdgeInsets.zero,
                        clipBehavior: Clip.antiAlias,
                        child: ExpansionTile(
                          title: Text(l10n.dailyLearningTitle),
                          subtitle: Text(
                            l10n.dailyLearningSummary(
                              value.pace.label(l10n),
                              value.pace.questions,
                              value.pace.newCards,
                            ),
                          ),
                          childrenPadding: const EdgeInsets.only(bottom: 8),
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(l10n.dailyLearningHelp),
                            ),
                            RadioGroup<DailyPace>(
                              groupValue: value.pace,
                              onChanged: (pace) {
                                if (!_busy &&
                                    pace != null &&
                                    pace != value.pace) {
                                  _setPace(pace);
                                }
                              },
                              child: AbsorbPointer(
                                absorbing: _busy,
                                child: Column(
                                  children: [
                                    for (final pace in DailyPace.values)
                                      RadioListTile<DailyPace>(
                                        value: pace,
                                        title: Text(pace.label(l10n)),
                                        subtitle: Text(
                                          l10n.dailyLearningOption(
                                            pace.questions,
                                            pace.newCards,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Card.filled(
                        margin: EdgeInsets.zero,
                        clipBehavior: Clip.antiAlias,
                        child: ExpansionTile(
                          title: Text(l10n.learningLevelTitle),
                          subtitle: Text(
                            l10n.learningLevelSummary(Continent.values.length),
                          ),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            12,
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(l10n.learningLevelHelp),
                            ),
                            for (final region in Continent.values)
                              _DifficultyPreference(
                                continent: region,
                                value: value.difficultyFor(region),
                                enabled: !_busy,
                                onChanged: (difficulty) =>
                                    _setDifficulty(region, difficulty),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ],
                if (_backupStatus != null) ...[
                  const SizedBox(height: 12),
                  Semantics(liveRegion: true, child: Text(_backupStatus!)),
                ],
                const SizedBox(height: 28),
                Card.filled(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: const Icon(Icons.help_outline),
                    title: Text(l10n.howLearningWorks),
                    subtitle: Text(l10n.howLearningWorksHint),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/how-it-works'),
                  ),
                ),
                ...offlineMaterials(),
                const SizedBox(height: 16),
                Card.filled(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.backupTitle,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(l10n.backupHelp),
                        const _StorageNote(),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.tonalIcon(
                              onPressed: _busy ? null : _export,
                              icon: const Icon(Icons.save_alt),
                              label: Text(l10n.backupSave),
                            ),
                            OutlinedButton.icon(
                              onPressed: _busy ? null : _import,
                              icon: const Icon(Icons.upload_file),
                              label: Text(l10n.backupLoad),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Card.filled(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.resetTitle,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(l10n.resetHelp),
                        const SizedBox(height: 8),
                        RadioGroup<bool>(
                          groupValue: _all,
                          onChanged: (value) {
                            if (!_busy && value != null) {
                              setState(() => _all = value);
                            }
                          },
                          child: Column(
                            children: [
                              RadioListTile<bool>(
                                contentPadding: EdgeInsets.zero,
                                value: false,
                                title: Text(
                                  l10n.resetOnlyRegion(
                                    _resetContinent.label(l10n),
                                  ),
                                ),
                                subtitle: Text(l10n.resetOnlyRegionHint),
                              ),
                              if (!_all)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: DropdownButtonFormField<Continent>(
                                    initialValue: _resetContinent,
                                    decoration: InputDecoration(
                                      labelText: l10n.resetRegionField,
                                    ),
                                    isExpanded: true,
                                    items: [
                                      for (final region in Continent.values)
                                        DropdownMenuItem(
                                          value: region,
                                          child: Text(region.label(l10n)),
                                        ),
                                    ],
                                    onChanged: _busy
                                        ? null
                                        : (region) {
                                            if (region != null) {
                                              setState(
                                                () => _resetContinent = region,
                                              );
                                            }
                                          },
                                  ),
                                ),
                              RadioListTile<bool>(
                                contentPadding: EdgeInsets.zero,
                                value: true,
                                title: Text(l10n.resetAll),
                                subtitle: Text(l10n.resetAllHint),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _reset,
                          icon: _busy
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.restart_alt),
                          label: Text(_busy ? l10n.saving : l10n.resetButton),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                const _AboutApp(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({required this.appearance, required this.selected});
  final MapAppearance appearance;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final icon = switch (appearance) {
      MapAppearance.atlas => Icons.public,
      MapAppearance.paper => Icons.map_outlined,
      MapAppearance.relief => Icons.terrain,
    };
    final scheme = Theme.of(context).colorScheme;
    return Card.filled(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      color: selected ? scheme.secondaryContainer : null,
      child: RadioListTile<MapAppearance>(
        value: appearance,
        title: Text(appearance.label(context.l10n)),
        subtitle: Text(appearance.description(context.l10n)),
        secondary: Icon(icon, size: 30),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        selected: selected,
        // The default (secondary) is lighter than unselected text, so the
        // chosen style looked disabled.
        activeColor: scheme.primary,
        controlAffinity: ListTileControlAffinity.trailing,
      ),
    );
  }
}

/// First on the screen and named in both languages, so that it can be found
/// in the wrong one.
class _LanguagePreference extends StatelessWidget {
  const _LanguagePreference({
    required this.value,
    required this.enabled,
    required this.onChanged,
  });
  final LanguageChoice value;
  final bool enabled;
  final ValueChanged<LanguageChoice> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DropdownButtonFormField<LanguageChoice>(
      key: ValueKey(value),
      initialValue: value,
      decoration: InputDecoration(
        labelText: l10n.languageLabel,
        helperText: l10n.languageHelp,
        helperMaxLines: 8,
      ),
      isExpanded: true,
      items: [
        for (final choice in LanguageChoice.values)
          DropdownMenuItem(
            value: choice,
            child: Text(l10n.languageName(choice.name)),
          ),
      ],
      onChanged: enabled
          ? (choice) {
              if (choice != null && choice != value) onChanged(choice);
            }
          : null,
    );
  }
}

class _DifficultyPreference extends StatelessWidget {
  const _DifficultyPreference({
    required this.continent,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });
  final Continent continent;
  final LearningDifficulty value;
  final bool enabled;
  final ValueChanged<LearningDifficulty> onChanged;

  @override
  Widget build(BuildContext context) => Card.filled(
    margin: const EdgeInsets.only(bottom: 10),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            continent.label(context.l10n),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<LearningDifficulty>(
            key: ValueKey('${continent.name}-${value.name}'),
            initialValue: value,
            decoration: InputDecoration(labelText: context.l10n.quizLevelField),
            isExpanded: true,
            items: [
              for (final difficulty in LearningDifficulty.menuOrder)
                DropdownMenuItem(
                  value: difficulty,
                  child: Text(difficulty.label(context.l10n)),
                ),
            ],
            onChanged: enabled
                ? (difficulty) {
                    if (difficulty != null && difficulty != value) {
                      onChanged(difficulty);
                    }
                  }
                : null,
          ),
          const SizedBox(height: 8),
          Text(value.description(context.l10n)),
        ],
      ),
    ),
  );
}

/// App and content versions, so a reported mistake can be traced to a pack.
class _AboutApp extends ConsumerWidget {
  const _AboutApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String pack(String? version) =>
        version == null ? '…' : version.split('-').last;
    final continent = ref.watch(selectedContinentProvider);
    final l10n = context.l10n;
    final small = Theme.of(context).textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'GeoKuna $appVersion ($appBuild)',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 4),
        Text(
          l10n.aboutTrivia(
            pack(ref.watch(countryTriviaProvider).asData?.value.version),
            pack(ref.watch(capitalTriviaProvider).asData?.value.version),
            pack(ref.watch(flagTriviaProvider).asData?.value.version),
          ),
          style: small,
        ),
        Text(
          l10n.aboutRegion(
            continent.label(l10n),
            pack(ref.watch(catalogProvider).asData?.value.version),
            pack(ref.watch(capitalsProvider).asData?.value.version),
            pack(ref.watch(flagsProvider).asData?.value.version),
          ),
          style: small,
        ),
        const SizedBox(height: 6),
        Text(l10n.aboutAuthor, style: small),
      ],
    );
  }
}

/// Where progress is kept; red when the browser keeps it only until closing.
class _StorageNote extends ConsumerWidget {
  const _StorageNote();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storage = ref.watch(progressStorageProvider).asData?.value;
    if (storage == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        context.l10n.storageNote(storage.name),
        style:
            storage == ProgressStorage.memoryOnly ||
                storage == ProgressStorage.browserOneTab
            ? TextStyle(color: Theme.of(context).colorScheme.error)
            : Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}
