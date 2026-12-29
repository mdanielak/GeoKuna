import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app.dart';
import '../../app/providers.dart';
import '../../app/style/app_style.dart';
import '../../app/style/geo_look.dart';
import '../../app/style/trail_parts.dart';
import '../../app/theme.dart';
import '../../l10n/l10n.dart';
import '../atlas/catalog.dart';
import 'capitals.dart';
import 'country_trivia.dart';
import 'flags.dart';
import 'quiz_controller.dart';
import 'session_repository.dart';
import 'widgets/map_quiz_view.dart';
import 'widgets/quiz_summary_view.dart';
import 'widgets/text_quiz_view.dart';

class LearningScreen extends ConsumerStatefulWidget {
  const LearningScreen({
    super.key,
    this.capitalDifficulty,
    this.flagDifficulty,
    this.daily = false,
    this.dailyMode = DailyMode.regular,
  });
  final FlagDifficulty? flagDifficulty;
  final CapitalDifficulty? capitalDifficulty;
  final bool daily;
  final DailyMode dailyMode;

  @override
  ConsumerState<LearningScreen> createState() => _LearningScreenState();
}

class _LearningScreenState extends ConsumerState<LearningScreen> {
  late Future<(Catalog, LearningSession?)> _initial;
  LearningSession? _session;
  bool _hasLoadedSession = false;
  String? _selected;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _initial = _load();
  }

  QuizController get _quiz => ref.read(quizControllerProvider);

  Future<(Catalog, LearningSession?)> _load() async {
    final loaded = await _quiz.open(
      QuizKind(
        daily: widget.daily,
        dailyMode: widget.dailyMode,
        flags: widget.flagDifficulty,
        capitals: widget.capitalDifficulty,
      ),
    );
    if (mounted) {
      setState(() {
        _session = loaded.$2;
        _hasLoadedSession = true;
      });
    }
    return loaded;
  }

  Future<void> _guessSelected(
    Catalog catalog,
    LearningSession session,
    String id,
  ) async {
    if (_busy || session.currentAttempt != null) return;
    setState(() => _busy = true);
    try {
      final updated = await _quiz.guess(catalog, session, id);
      if (!mounted) return;
      if (updated.currentMapGuesses.length ==
          session.currentMapGuesses.length) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.alreadyPointed(
                ref.read(selectedContinentProvider).name,
              ),
            ),
          ),
        );
      }
      setState(() {
        _session = updated;
        _selected = id;
      });
    } catch (e, st) {
      debugPrint('LearningScreen guess error: $e\n$st');
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.l10n.guessSaveError)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit(
    Catalog catalog,
    LearningSession session, {
    required String? selected,
    required String typed,
    bool gaveUp = false,
  }) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final updated = await _quiz.submit(
        catalog,
        session,
        selected: selected,
        typed: typed,
        gaveUp: gaveUp,
      );
      if (mounted) {
        setState(() {
          _session = updated;
          _selected = null;
        });
      }
    } catch (e, st) {
      debugPrint('LearningScreen submit error: $e\n$st');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.answerSaveError)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finishQuiz() async {
    if (_busy) return;
    final l10n = context.l10n;
    setState(() => _busy = true);
    try {
      final session = _session ?? (await _initial).$2;
      if (!mounted || session == null || session.completed) return;
      final shouldFinish = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.finishTitle(_kind)),
          content: Text(l10n.finishHelp),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.finishBack(_kind)),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.finishConfirm(_kind)),
            ),
          ],
        ),
      );
      if (shouldFinish != true || !mounted) return;

      final finished = await _quiz.finish(session);
      if (!mounted) return;
      setState(() {
        _session = finished;
        _selected = null;
      });
    } catch (e, st) {
      debugPrint('LearningScreen finish error: $e\n$st');
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.finishError(_kind))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// A Dziś series is a „wyprawa”; a hand-picked training is a „quiz”.
  String get _kind => widget.daily && !_errors ? 'expedition' : 'quiz';

  /// „Przećwicz dzisiejsze błędy”: a quiz started from Today.
  bool get _errors =>
      _session?.isErrorsPractice ?? widget.dailyMode == DailyMode.errors;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final continent = ref.watch(selectedContinentProvider);
    return Scaffold(
      appBar: regionAppBar(
        context,
        continent: continent,
        mark: widget.daily
            ? TrailColors.red
            : TrailColors.ofTopic(
                widget.flagDifficulty != null
                    ? 'flags'
                    : widget.capitalDifficulty != null
                    ? 'capitals'
                    : 'map',
              ),
        title: _errors
            ? l10n.errorsOf(continent.label(l10n))
            : widget.daily
            ? l10n.expeditionOf(continent.label(l10n))
            : widget.flagDifficulty != null
            ? l10n.symbolsTitle(continent.name)
            : widget.capitalDifficulty == null
            ? l10n.mapTitle(continent.name)
            : l10n.capitalsTitle(continent.name),
        actions: _hasLoadedSession && _session != null && !_session!.completed
            ? [
                IconButton(
                  tooltip: l10n.finishConfirm(_kind),
                  onPressed: _busy ? null : _finishQuiz,
                  style: IconButton.styleFrom(
                    // Keeps the cross legible on a landscape; a drawn header
                    // needs no plate.
                    backgroundColor: switch (GeoLook.of(context)) {
                      GeoLook(style: AppStyle.atlas || AppStyle.trail) => null,
                      final look => look.bar.withValues(alpha: .9),
                    },
                  ),
                  icon: const Icon(Icons.close),
                ),
              ]
            : const [],
      ),
      body: SafeArea(
        top: false,
        child: FutureBuilder<(Catalog, LearningSession?)>(
          future: _initial,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return LoadError(
                onRetry: () => setState(() => _initial = _load()),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final (catalog, initialSession) = snapshot.requireData;
            final session = _session ?? initialSession;
            if (session == null) return _emptyDaily();
            if (session.completed) {
              return QuizSummaryView(
                catalog: catalog,
                session: session,
                daily: widget.daily,
              );
            }
            final attempt = session.currentAttempt;
            final quizSeed = '${session.row.id}:${session.index}';
            final trivia = _trivia(catalog, session, quizSeed);
            final questionLabel = _questionLabel(session);
            if (session.isMapAt(session.index)) {
              final selected =
                  attempt?.answer ??
                  _selected ??
                  (session.currentMapGuesses.isEmpty
                      ? null
                      : session.currentMapGuesses.last.selectedCountryId);
              return MapQuizView(
                catalog: catalog,
                session: session,
                selected: selected,
                attempt: attempt,
                busy: _busy,
                questionLabel: questionLabel,
                trivia: trivia,
                onSelected: (id) => _guessSelected(catalog, session, id),
                onNext: () =>
                    _submit(catalog, session, selected: null, typed: ''),
              );
            }
            return TextQuizView(
              catalog: catalog,
              session: session,
              attempt: attempt,
              busy: _busy,
              questionLabel: questionLabel,
              trivia: trivia,
              onSubmit: ({required selected, required typed, gaveUp = false}) =>
                  _submit(
                    catalog,
                    session,
                    selected: selected,
                    typed: typed,
                    gaveUp: gaveUp,
                  ),
            );
          },
        ),
      ),
    );
  }

  /// One local fact for the current question: about the flag in flag
  /// questions, the capital in capital questions, otherwise the country.
  /// Skips facts naming countries asked later in this series.
  CountryTriviaFact? _trivia(
    Catalog catalog,
    LearningSession session,
    String seed,
  ) {
    final provider = session.isFlagAt(session.index)
        ? flagTriviaProvider
        : session.isCapitalAt(session.index)
        ? capitalTriviaProvider
        : countryTriviaProvider;
    final upcoming = [
      for (final id in session.countryIds.skip(session.index + 1))
        if (catalog.countries.any((c) => c.id == id))
          ...catalog.country(id).mentions,
    ];
    return ref
        .watch(provider)
        .asData
        ?.value
        .pick(session.targetId, seed: seed, avoid: upcoming);
  }

  String _questionLabel(LearningSession session) {
    final retries = [
      for (var i = 0; i < session.countryIds.length; i++)
        if (session.isRetryAt(i)) i,
    ];
    final baseCount = session.countryIds.length - retries.length;
    final questionNumber = [
      for (var i = 0; i <= session.index; i++)
        if (!session.isRetryAt(i)) i,
    ].length;
    final l10n = context.l10n;
    final label = l10n.questionNumber(questionNumber, baseCount);
    if (session.isRetryAt(session.index)) return l10n.questionRetry(label);
    if (session.isScaffoldAt(session.index)) return l10n.questionHint(label);
    if (session.isContrastAt(session.index)) return l10n.questionPair(label);
    return session.originAt(session.index) == 'control'
        ? l10n.questionControl(label)
        : label;
  }

  Widget _emptyDaily() {
    final l10n = context.l10n;
    final formats = MaterialLocalizations.of(context);
    final nextDue = ref.watch(dailyOverviewProvider).asData?.value.nextDue;
    final nextDueMessage = nextDue == null
        ? l10n.emptyNewLater
        : l10n.emptyNextReview(
            formats.formatMediumDate(nextDue.toLocal()),
            formats.formatTimeOfDay(
              TimeOfDay.fromDateTime(nextDue.toLocal()),
              alwaysUse24HourFormat: true,
            ),
          );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(24),
          children: [
            ExcludeSemantics(
              child: Image.asset(
                'assets/v2/kuna_happy.webp',
                height: 120,
                cacheWidth: 312,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _errors ? l10n.emptyErrorsTitle : l10n.emptyTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              _errors ? l10n.emptyErrors : nextDueMessage,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => context.go('/'),
              child: Text(l10n.backToStart),
            ),
          ],
        ),
      ),
    );
  }
}
