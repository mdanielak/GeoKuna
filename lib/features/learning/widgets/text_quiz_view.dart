import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/style/geo_look.dart';
import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../core/database/database.dart';
import '../../../l10n/l10n.dart';
import '../../atlas/catalog.dart';
import '../answer_feedback.dart';
import '../capitals.dart' show CapitalFact;
import '../country_trivia.dart';
import '../learning_session.dart';
import 'map_quiz_view.dart';
import 'flag_frame.dart';
import 'quiz_shared_widgets.dart';

class TextQuizView extends ConsumerStatefulWidget {
  const TextQuizView({
    super.key,
    required this.catalog,
    required this.session,
    required this.attempt,
    required this.busy,
    required this.questionLabel,
    required this.trivia,
    required this.onSubmit,
  });

  final Catalog catalog;
  final LearningSession session;
  final Attempt? attempt;
  final bool busy;
  final String questionLabel;
  final CountryTriviaFact? trivia;
  final void Function({
    required String? selected,
    required String typed,
    bool gaveUp,
  })
  onSubmit;

  @override
  ConsumerState<TextQuizView> createState() => _TextQuizViewState();
}

class _TextQuizViewState extends ConsumerState<TextQuizView> {
  final _controller = TextEditingController();
  String? _selected;

  /// Choice in the A–D practice after „Nie wiem, pomóż” (never saved).
  String? _practicePick;
  bool _showHelpSolution = false;

  @override
  void didUpdateWidget(TextQuizView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session.row.id != widget.session.row.id ||
        oldWidget.session.index != widget.session.index) {
      _controller.clear();
      _selected = null;
      _practicePick = null;
      _showHelpSolution = false;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      widget.attempt != null ||
      (widget.session.difficultyNameAt(widget.session.index) == 'choice'
          ? _selected != null
          : _controller.text.trim().isNotEmpty);

  void _submit({bool gaveUp = false}) {
    if (widget.busy || (!gaveUp && !_canSubmit)) return;
    widget.onSubmit(
      selected: _selected,
      typed: gaveUp ? '' : _controller.text,
      gaveUp: gaveUp,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final session = widget.session;
    final attempt = widget.attempt;
    final flag = session.isFlagAt(session.index);
    final question = flag ? null : session.capitalQuestionAt(session.index);
    final progress =
        (session.index + (attempt != null ? 1 : 0)) / session.countryIds.length;
    // After „Nie wiem, pomóż” notes and facts wait for the A–D choice:
    // they could give the answer away.
    final revealed =
        attempt != null &&
        (!session.gaveUpCurrent || _practicePick != null || _showHelpSolution);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            widget.questionLabel,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                          if (session.isAutoEasierAt(session.index))
                            AutoEasierChip(
                              countryName: flag
                                  ? null
                                  : widget.catalog
                                        .country(session.targetId)
                                        .name,
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      const SizedBox(height: 20),
                      if (flag) ...[
                        // The room is kept before the picture is read, so that
                        // the answers do not jump.
                        SizedBox(
                          height: FlagFrame.questionHeight(
                            constraints.maxHeight,
                          ),
                          child: Center(
                            child: FlagFrame(
                              assetPath: session
                                  .flagQuestionAt(session.index)
                                  .assetPath,
                              semanticLabel: l10n.symbolToRecognise(
                                ref.watch(selectedContinentProvider).name,
                              ),
                              height: FlagFrame.questionHeight(
                                constraints.maxHeight,
                              ),
                              showZoom: true,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          widget.catalog.continent.symbolQuestion(l10n),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w500),
                        ),
                      ] else ...[
                        Text(
                          _capitalized(
                            widget.catalog
                                .country(session.targetId)
                                .questionName,
                          ),
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          question!.fact.prompt == CapitalFact.defaultPrompt
                              ? widget.catalog.continent.capitalPrompt(l10n)
                              : question.fact.prompt,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w400),
                        ),
                      ],
                      const SizedBox(height: 20),
                      if (attempt == null) _capitalInput(session),
                      if (attempt != null && session.gaveUpCurrent)
                        _gaveUpPractice(session)
                      else if (attempt != null)
                        AnswerFeedback(
                          correct: attempt.correct,
                          typoAccepted: attempt.typoAccepted,
                          answer: attempt.answer,
                          solution: flag
                              ? session
                                    .flagQuestionAt(session.index)
                                    .countryName
                              : question!.fact.name,
                          note: flag ? '' : question!.fact.note,
                          subject: flag
                              ? widget.catalog.continent.areaSubject(l10n)
                              : widget.catalog.continent.capitalSubject(l10n),
                        ),
                      if (attempt != null &&
                          session.isContrastAt(session.index) &&
                          flag)
                        _contrastFlags(session),
                      if (revealed)
                        InsightNote(catalog: widget.catalog, session: session),
                      if (revealed && widget.trivia != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: TriviaCard(text: widget.trivia!.text),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            // Pinned above the soft keyboard and bottom inset so the main CTA
            // stays reachable one-handed at any scroll position.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _controller,
                builder: (context, _, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FilledButton(
                      onPressed: widget.busy || !_canSubmit
                          ? null
                          : attempt != null &&
                                session.gaveUpCurrent &&
                                _practicePick == null &&
                                !_showHelpSolution
                          ? () => setState(() => _showHelpSolution = true)
                          : _submit,
                      child: Text(
                        widget.busy
                            ? l10n.saving
                            : attempt == null
                            ? l10n.checkAnswer
                            : session.gaveUpCurrent &&
                                  _practicePick == null &&
                                  !_showHelpSolution
                            ? l10n.showAnswer
                            : session.index == session.countryIds.length - 1
                            ? l10n.seeResult
                            : l10n.nextQuestion,
                      ),
                    ),
                    if (attempt == null &&
                        session.difficultyNameAt(session.index) !=
                            'choice') ...[
                      const SizedBox(height: 8),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: GeoColors.of(context).wrong,
                          side: BorderSide(
                            color: GeoColors.of(context).wrong
                                .withValues(alpha: .45),
                            width: 1.5,
                          ),
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: widget.busy
                            ? null
                            : () => _submit(gaveUp: true),
                        child: Text(l10n.giveUp),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// After „Nie wiem, pomóż”: the same question as unscored A–D practice.
  Widget _gaveUpPractice(LearningSession session) {
    final l10n = context.l10n;
    final flag = session.isFlagAt(session.index);
    final options = flag
        ? session.flagQuestionAt(session.index).options
        : session.capitalQuestionAt(session.index).options;
    final solution = flag
        ? session.flagQuestionAt(session.index).countryName
        : session.capitalQuestionAt(session.index).fact.name;
    final note = flag ? '' : session.capitalQuestionAt(session.index).fact.note;
    final subject = flag
        ? widget.catalog.continent.areaSubject(l10n)
        : widget.catalog.continent.capitalSubject(l10n);
    final colors = GeoColors.of(context);
    final pick = _practicePick;
    final right = pick == solution;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_showHelpSolution && pick == null)
          AnswerFeedback(
            correct: false,
            typoAccepted: false,
            answer: '',
            solution: solution,
            note: note,
            subject: subject,
          )
        else ...[
          Text(l10n.chooseCorrect),
          const SizedBox(height: 4),
          Text(
            l10n.practiceNotScored,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          ChoiceOptionList(
            options: options,
            selected: pick,
            enabled: pick == null,
            correctAnswer: pick == null ? null : solution,
            onChanged: (value) {
              if (pick == null) setState(() => _practicePick = value);
            },
          ),
          if (pick != null) ...[
            Semantics(
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: right
                      ? colors.correctContainer
                      : colors.wrongContainer,
                  borderRadius: BorderRadius.circular(
                    GeoLook.of(context).corner(16),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      right
                          ? Icons.check_circle_outline
                          : Icons.cancel_outlined,
                      color: right
                          ? colors.onCorrectContainer
                          : colors.onWrongContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        right
                            ? l10n.feedbackCorrect(subject, solution)
                            : l10n.feedbackSolution(solution),
                        style: TextStyle(
                          color: right
                              ? colors.onCorrectContainer
                              : colors.onWrongContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Card.filled(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 20,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(note)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ],
      ],
    );
  }

  Widget _capitalInput(LearningSession session) {
    final l10n = context.l10n;
    final region = widget.catalog.continent.name;
    final flag = session.isFlagAt(session.index);
    final options = flag
        ? session.flagQuestionAt(session.index).options
        : session.capitalQuestionAt(session.index).options;
    final firstLetter = flag
        ? session.flagQuestionAt(session.index).firstLetter
        : session.capitalQuestionAt(session.index).fact.firstLetter;
    final difficulty = session.difficultyNameAt(session.index);
    if (difficulty == 'choice') {
      return ChoiceOptionList(
        options: options,
        selected: _selected,
        enabled: !widget.busy,
        boldSelected: true,
        onChanged: (value) {
          if (!widget.busy) setState(() => _selected = value);
        },
      );
    }
    final hint = difficulty == 'firstLetter';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          hint
              ? l10n.firstLetterHint(firstLetter)
              : flag
              ? l10n.typeAreaName(region)
              : l10n.typeCapitalName(region),
        ),
        const SizedBox(height: 16),
        TextFormField(
          key: ValueKey('capital-input-${session.row.id}-${session.index}'),
          controller: _controller,
          enabled: !widget.busy,
          maxLength: 100,
          autocorrect: false,
          enableSuggestions: false,
          textCapitalization: hint
              ? TextCapitalization.none
              : TextCapitalization.words,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            counterText: '',
            labelText: hint
                ? l10n.remainingLetters
                : flag
                ? l10n.areaNameField(region)
                : l10n.capitalNameField(region),
            prefixIcon: hint
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      firstLetter,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  )
                : null,
          ),
          onFieldSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 12),
        Text(l10n.typoAllowed),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            // Flush with the text above; the 48 px tap height stays.
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 48),
            ),
            onPressed: () => showAnswerRulesDialog(context),
            child: Text(l10n.answerRulesTitle),
          ),
        ),
      ],
    );
  }

  Widget _contrastFlags(LearningSession session) {
    final catalog = ref.watch(flagsProvider).asData?.value;
    final targetId = session.contrastTargetId;
    if (catalog == null || targetId == null) return const SizedBox.shrink();
    final target = catalog.facts.where((fact) => fact.countryId == targetId);
    final partner = session.flagQuestionAt(session.index);
    if (target.isEmpty) return const SizedBox.shrink();
    final original = target.first;
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Semantics(
        container: true,
        label: l10n.flagComparison(original.countryName, partner.countryName),
        child: Card.filled(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.compareFlags,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _FlagComparisonItem(
                        name: original.countryName,
                        assetPath: original.assetPath,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _FlagComparisonItem(
                        name: partner.countryName,
                        assetPath: partner.assetPath,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FlagComparisonItem extends StatelessWidget {
  const _FlagComparisonItem({required this.name, required this.assetPath});
  final String name;
  final String assetPath;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      FlagFrame(
        assetPath: assetPath,
        semanticLabel: context.l10n.flagOf(name),
        height: 72,
      ),
      const SizedBox(height: 6),
      Text(name, textAlign: TextAlign.center),
    ],
  );
}

String _capitalized(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
