import 'package:diacritic/diacritic.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../l10n/l10n.dart';
import '../atlas/continent.dart';
import '../learning/learning_progress.dart';
import '../learning/memory.dart';

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({
    super.key,
    this.continent,
    this.initialCountry,
    this.initialHardOnly = false,
    this.initialReviewOnly = false,
  });
  final Continent? continent;
  final String? initialCountry;
  final bool initialHardOnly, initialReviewOnly;
  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  late final _search = TextEditingController(text: widget.initialCountry);
  late LearningProgressStatus? _status = widget.initialReviewOnly
      ? LearningProgressStatus.review
      : null;
  late bool _hardOnly = widget.initialHardOnly;
  String _skill = 'all';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _normalize(String value) =>
      removeDiacritics(value).toLowerCase().trim();

  void _clearFilters() => setState(() {
    _search.clear();
    _status = null;
    _hardOnly = false;
    _skill = 'all';
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final selected = ref.watch(selectedContinentProvider);
    final continent = widget.continent ?? selected;
    final progressAsync = widget.continent != null
        ? ref.watch(continentProgressProvider(widget.continent!))
        : ref.watch(learningProgressProvider);
    return Scaffold(
      appBar: regionAppBar(
        context,
        continent: continent,
        title: l10n.progressOf(continent.label(l10n)),
      ),
      body: SafeArea(
        top: false,
        child: progressAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => LoadError(
            onRetry: () => ref.invalidate(
              widget.continent != null
                  ? continentProgressProvider(widget.continent!)
                  : learningProgressProvider,
            ),
          ),
          data: (entries) {
            final visible = entries
                .where(
                  (e) =>
                      (_status == null || e.status == _status) &&
                      (!_hardOnly || e.isHard) &&
                      (_skill == 'all' || e.skillKey == _skill) &&
                      _normalize(e.country.name)
                          .contains(_normalize(_search.text)),
                )
                .toList();
            final groups = <String, List<LearningProgressEntry>>{};
            for (final entry in visible) {
              groups.putIfAbsent(entry.country.id, () => []).add(entry);
            }
            final countries = groups.values.toList();
            final hardCount = entries.where((e) => e.isHard).length;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: CustomScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: _search,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                isDense: true,
                                labelText: l10n.searchArea(continent.name),
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: _search.text.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: l10n.clearSearch,
                                        icon: const Icon(Icons.clear),
                                        onPressed: () =>
                                            setState(_search.clear),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                FilterChip(
                                  label: Text(l10n.filterAll),
                                  selected: _status == null && !_hardOnly,
                                  showCheckmark: false,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.padded,
                                  onSelected: (_) => setState(() {
                                    _status = null;
                                    _hardOnly = false;
                                  }),
                                ),
                                for (final status
                                    in LearningProgressStatus.values)
                                  FilterChip(
                                    label: Text(
                                      l10n.statusCount(
                                        status.label(l10n),
                                        entries
                                            .where((e) => e.status == status)
                                            .length,
                                      ),
                                    ),
                                    selected: _status == status,
                                    showCheckmark: false,
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.padded,
                                    onSelected: (selected) => setState(() {
                                      _status = selected ? status : null;
                                      if (selected) _hardOnly = false;
                                    }),
                                  ),
                                FilterChip(
                                  avatar: hardCount > 0
                                      ? Image.asset(
                                          'assets/v2/pose_compass.webp',
                                          cacheWidth: 96,
                                          excludeFromSemantics: true,
                                        )
                                      : null,
                                  label: Text(l10n.statusHardCount(hardCount)),
                                  selected: _hardOnly,
                                  showCheckmark: false,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.padded,
                                  onSelected: (selected) => setState(() {
                                    _hardOnly = selected;
                                    if (selected) _status = null;
                                  }),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            DropdownButtonFormField<String>(
                              key: ValueKey(_skill),
                              initialValue: _skill,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: l10n.skillField,
                                isDense: true,
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: 'all',
                                  child: Text(l10n.filterAll),
                                ),
                                for (final skill in <String, String>{
                                  for (final entry in entries)
                                    entry.skillKey: entry.skillLabel(l10n),
                                }.entries)
                                  DropdownMenuItem(
                                    value: skill.key,
                                    child: Text(skill.value),
                                  ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _skill = value);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (countries.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Card.filled(
                            margin: EdgeInsets.zero,
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                children: [
                                  ExcludeSemantics(
                                    child: Image.asset(
                                      'assets/v2/kuna_lupa.webp',
                                      width: 56,
                                      height: 56,
                                      cacheWidth: 168,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    l10n.filterEmpty,
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 12),
                                  OutlinedButton(
                                    onPressed: _clearFilters,
                                    child: Text(l10n.filterClear),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      sliver: SliverList.builder(
                        itemCount: countries.length,
                        itemBuilder: (context, i) {
                          final skills = countries[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card.filled(
                              margin: EdgeInsets.zero,
                              clipBehavior: Clip.antiAlias,
                              child: ExpansionTile(
                                key: ValueKey(
                                  '${skills.first.country.id}:$_status:$_hardOnly:$_skill:${_search.text}',
                                ),
                                title: Text(
                                  skills.first.country.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  skills
                                      .map((e) => e.status)
                                      .toSet()
                                      .map((s) => s.label(l10n))
                                      .join(' · '),
                                ),
                                initiallyExpanded:
                                    _search.text.isNotEmpty ||
                                    _status != null ||
                                    _hardOnly,
                                children: [
                                  for (final entry in skills)
                                    _SkillProgress(entry: entry),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SkillProgress extends StatelessWidget {
  const _SkillProgress({required this.entry});
  final LearningProgressEntry entry;

  String _date(BuildContext context, DateTime date) {
    final local = date.toLocal();
    final formats = MaterialLocalizations.of(context);
    return '${formats.formatMediumDate(local)}, ${formats.formatTimeOfDay(TimeOfDay.fromDateTime(local), alwaysUse24HourFormat: true)}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final icon =
        entry.qualified && entry.status == LearningProgressStatus.practising
        ? Icons.verified_outlined
        : switch (entry.status) {
            LearningProgressStatus.review => Icons.replay,
            LearningProgressStatus.practising => Icons.school_outlined,
            LearningProgressStatus.insufficient => Icons.help_outline,
          };
    return ListTile(
      leading: Icon(icon),
      title: Text(entry.skillLabel(l10n)),
      subtitle: Text(
        entry.reviewCount == 0
            ? l10n.statusNotPractised
            : [
                [
                  entry.status.label(l10n),
                  if (entry.qualified) l10n.statusQualified,
                ].join(' · '),
                if (entry.recoveryProgress case final done?)
                  l10n.recoveryProgress(done, recoveryTarget),
                if (entry.due case final due?)
                  l10n.nextReviewAt(_date(context, due)),
                l10n.gradedAttempts(entry.reviewCount),
              ].join('\n'),
      ),
      isThreeLine: false,
    );
  }
}
