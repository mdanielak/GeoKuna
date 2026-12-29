import 'package:material_ui/material_ui.dart';

import '../../../app/style/geo_look.dart';
import '../../../app/theme.dart';
import '../../../l10n/l10n.dart';

/// Country/flag/capital fact card with the kuna-with-loupe badge.
class TriviaCard extends StatelessWidget {
  const TriviaCard({super.key, required this.text, this.compact = false});
  final String text;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = GeoColors.of(context);
    // Large text needs the width more than the picture does.
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final imageSize = compact
        ? 40.0
        : largeText
        ? 52.0
        : 88.0;
    return Semantics(
      container: true,
      label: '${context.l10n.triviaTitle} $text',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.triviaContainer,
          borderRadius: BorderRadius.circular(compact ? 14 : 16),
          border: Border.all(color: colors.triviaBorder),
        ),
        child: Padding(
          padding: EdgeInsets.all(compact ? 10 : 12),
          child: Row(
            crossAxisAlignment: compact || largeText
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              Image.asset(
                'assets/v2/kuna_lupa.webp',
                width: imageSize,
                height: imageSize,
                cacheWidth: compact ? 120 : 192,
              ),
              SizedBox(width: compact ? 10 : 14),
              Expanded(
                child: compact
                    ? Text(
                        text,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: colors.onTriviaContainer),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.triviaTitle,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontSize: 18,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                  color: colors.triviaTitle,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            text,
                            style: TextStyle(
                              color: colors.onTriviaContainer,
                              letterSpacing: 0,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Flag/coat-of-arms frame with subtle grey fill so white fields stay visible.
class FlagFrame extends StatelessWidget {
  const FlagFrame({
    super.key,
    required this.assetPath,
    required this.semanticLabel,
    this.width,
    this.height = 156,
    this.padding = 8,
    this.borderRadius = 12,
  });

  final String assetPath;
  final String semanticLabel;
  final double? width;
  final double height;
  final double padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = GeoColors.of(context);
    return Container(
      width: width,
      height: height,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: colors.flagFrame,
        border: Border.all(color: colors.flagFrameBorder),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Image.asset(
        assetPath,
        fit: BoxFit.contain,
        semanticLabel: semanticLabel,
      ),
    );
  }
}

/// Outlined A–D radio card list shared between choice questions and practice.
class ChoiceOptionList extends StatelessWidget {
  const ChoiceOptionList({
    super.key,
    required this.options,
    required this.selected,
    required this.enabled,
    required this.onChanged,
    this.boldSelected = false,
    this.correctAnswer,
  });

  final List<String> options;
  final String? selected;
  final bool enabled;
  final ValueChanged<String?> onChanged;
  final bool boldSelected;
  final String? correctAnswer;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return RadioGroup<String>(
      groupValue: selected,
      onChanged: onChanged,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(1);
          final twoColumns = constraints.maxWidth >= 600 && scale < 1.5;
          final itemWidth = twoColumns
              ? (constraints.maxWidth - 10) / 2
              : constraints.maxWidth;
          return Wrap(
            spacing: 10,
            runSpacing: 0,
            children: [
              for (var i = 0; i < options.length; i++)
                SizedBox(
                  width: itemWidth,
                  child: Card.filled(
                    margin: const EdgeInsets.only(bottom: 10),
                    color: correctAnswer != null && options[i] == correctAnswer
                        ? GeoColors.of(context).correctContainer
                        : selected == options[i] && correctAnswer != null
                        ? GeoColors.of(context).wrongContainer
                        : selected == options[i]
                        ? scheme.primaryContainer.withValues(alpha: .45)
                        : null,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        GeoLook.of(context).buttonRadius + 2,
                      ),
                      side: BorderSide(
                        color:
                            correctAnswer != null && options[i] == correctAnswer
                            ? GeoColors.of(context).onCorrectContainer
                            : selected == options[i] && correctAnswer != null
                            ? GeoColors.of(context).onWrongContainer
                            : selected == options[i]
                            ? scheme.primary
                            : GeoLook.of(context).border,
                        width:
                            selected == options[i] ||
                                (correctAnswer != null &&
                                    options[i] == correctAnswer)
                            ? 2
                            : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: RadioListTile<String>(
                      value: options[i],
                      enabled: enabled,
                      title: Text(
                        '${String.fromCharCode(65 + i)}. ${options[i]}${correctAnswer != null && options[i] == correctAnswer
                            ? ' ✓'
                            : correctAnswer != null && selected == options[i] && selected != correctAnswer
                            ? ' ✕'
                            : ''}',
                        style: boldSelected
                            ? TextStyle(
                                fontWeight:
                                    selected == options[i] ||
                                        (correctAnswer != null &&
                                            options[i] == correctAnswer)
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Explains typo tolerance and diacritic normalization in written questions.
Future<void> showAnswerRulesDialog(BuildContext context) => showDialog<void>(
  context: context,
  builder: (dialogContext) => AlertDialog(
    title: Text(dialogContext.l10n.answerRulesTitle),
    content: Text(dialogContext.l10n.answerRules),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(dialogContext).pop(),
        child: Text(dialogContext.l10n.gotIt),
      ),
    ],
  ),
);

/// Compact badge shown on questions temporarily served at an easier tier
/// in Automatyczny mode. [countryName] must be omitted on flag questions.
class AutoEasierChip extends StatelessWidget {
  const AutoEasierChip({super.key, this.countryName});
  final String? countryName;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final name = countryName;
    final label = name == null ? l10n.easier : l10n.easierFor(name);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: scheme.onSecondaryContainer,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
