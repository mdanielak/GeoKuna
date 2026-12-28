import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../l10n/l10n.dart';

/// Concise, plain-language guide to how GeoKuna schedules reviews, qualifies
/// countries, handles mistakes, awards medals and tracks streaks.
class HowItWorksScreen extends StatelessWidget {
  const HowItWorksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = GeoColors.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.guideTitle)),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                Card.filled(
                  margin: EdgeInsets.zero,
                  color: colors.triviaContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ExcludeSemantics(
                          child: Image.asset(
                            'assets/v2/kuna_lupa.webp',
                            width: 56,
                            height: 56,
                            cacheWidth: 168,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.guideIntroTitle,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: colors.onTriviaContainer,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.guideIntro,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.onTriviaContainer,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _GuideSection(
                  icon: Icons.today_outlined,
                  title: l10n.guideTodayTitle,
                  paragraphs: [
                    l10n.guideToday1,
                    l10n.guideToday2,
                    l10n.guideToday3,
                    l10n.guideToday4,
                  ],
                ),
                _GuideSection(
                  icon: Icons.verified_outlined,
                  title: l10n.guideQualifiedTitle,
                  paragraphs: [
                    l10n.guideQualified1,
                    l10n.guideQualified2,
                    l10n.guideQualified3,
                    l10n.guideQualified4,
                    l10n.guideQualified5,
                  ],
                ),
                _GuideSection(
                  icon: Icons.psychology_outlined,
                  title: l10n.guideMistakesTitle,
                  paragraphs: [
                    l10n.guideMistakes1,
                    l10n.guideMistakes2,
                    l10n.guideMistakes3,
                    l10n.guideMistakes4,
                  ],
                ),
                _GuideSection(
                  icon: Icons.workspace_premium_outlined,
                  title: l10n.guideLevelsTitle,
                  paragraphs: [
                    l10n.guideLevels1,
                    l10n.guideLevels2,
                    l10n.guideLevels3,
                  ],
                ),
                _GuideSection(
                  icon: Icons.local_fire_department,
                  title: l10n.guideStreakTitle,
                  paragraphs: [
                    l10n.guideStreak1,
                    l10n.guideStreak2,
                    l10n.guideStreak3,
                  ],
                ),
                _GuideSection(
                  icon: Icons.offline_pin_outlined,
                  title: l10n.guideOfflineTitle,
                  paragraphs: [l10n.guideOffline1, l10n.guideOffline2],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GuideSection extends StatelessWidget {
  const _GuideSection({
    required this.icon,
    required this.title,
    required this.paragraphs,
  });

  final IconData icon;
  final String title;
  final List<String> paragraphs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card.filled(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < paragraphs.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              Text(paragraphs[i], style: theme.textTheme.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}
