import 'package:material_ui/material_ui.dart';

import '../../app/style/geo_look.dart';
import '../../app/theme.dart';
import '../../l10n/l10n.dart';
import '../atlas/continent.dart';

class AnswerFeedback extends StatelessWidget {
  const AnswerFeedback({
    super.key,
    required this.correct,
    required this.typoAccepted,
    required this.answer,
    required this.solution,
    this.note = '',
    this.subject,
  });
  final bool correct, typoAccepted;
  final String answer, solution, note;

  /// What [solution] names; a capital when not given.
  final String? subject;
  Widget _block(
    BuildContext context,
    String key,
    Color background,
    Color foreground,
    IconData icon,
    String text,
  ) => Container(
    key: ValueKey(key),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(GeoLook.of(context).corner(16)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: foreground),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: TextStyle(color: foreground)),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = GeoColors.of(context);
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (typoAccepted) ...[
            _block(
              context,
              'answer-feedback-typo',
              colors.typoContainer,
              colors.onTypoContainer,
              Icons.spellcheck,
              l10n.feedbackTypo(answer),
            ),
            const SizedBox(height: 8),
          ] else if (!correct) ...[
            _block(
              context,
              'answer-feedback-wrong',
              colors.wrongContainer,
              colors.onWrongContainer,
              Icons.cancel_outlined,
              answer.isEmpty
                  ? l10n.feedbackNoAnswer
                  : l10n.feedbackWrong(answer),
            ),
            const SizedBox(height: 8),
          ],
          _block(
            context,
            'answer-feedback-correct',
            colors.correctContainer,
            colors.onCorrectContainer,
            Icons.check_circle_outline,
            typoAccepted
                ? l10n.feedbackSpelling(solution)
                : correct
                ? l10n.feedbackCorrect(
                    subject ?? l10n.capitalSubject(Continent.europe.name),
                    solution,
                  )
                : l10n.feedbackSolution(solution),
          ),
          if (correct && !typoAccepted)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(l10n.yourAnswer(answer)),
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
      ),
    );
  }
}
