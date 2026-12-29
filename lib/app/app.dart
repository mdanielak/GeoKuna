import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';
import 'style/app_style.dart';
import 'style/geo_look.dart';
import 'style/style_parts.dart';
import 'theme.dart';
import '../features/settings/app_preferences.dart';
import '../l10n/app_language.dart';
import '../l10n/l10n.dart';
import 'page_language_stub.dart'
    if (dart.library.js_interop) 'page_language_web.dart';

import '../features/home/home_screen.dart';
import '../features/home/atlas_screen.dart';
import '../features/home/how_it_works_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/progress/learning_overview_screen.dart';
import '../features/settings/appearance_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/atlas/continent.dart';
import '../features/learning/learning_screen.dart';
import '../features/learning/session_repository.dart';
import '../features/learning/capitals.dart';
import '../features/learning/flags.dart';
import '../features/learning/flags_setup_screen.dart';

GoRouter _createRouter() => GoRouter(
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => _TabShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: '/', builder: (_, _) => const HomeScreen())],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/atlas', builder: (_, _) => const AtlasScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/learning',
              builder: (_, _) => const LearningOverviewScreen(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/daily',
      builder: (_, state) => LearningScreen(
        key: ValueKey(state.uri.toString()),
        daily: true,
        dailyMode:
            DailyMode.values.asNameMap()[state.uri.queryParameters['mode']] ??
            DailyMode.regular,
      ),
    ),
    GoRoute(
      path: '/progress',
      builder: (_, state) {
        final continentParam = state.uri.queryParameters['continent'];
        final continent = Continent.values
            .where((c) => c.name == continentParam)
            .firstOrNull;
        return ProgressScreen(
          continent: continent,
          initialCountry: state.uri.queryParameters['country'],
          initialHardOnly: state.uri.queryParameters['hard'] == '1',
          initialReviewOnly: state.uri.queryParameters['review'] == '1',
        );
      },
    ),
    GoRoute(
      path: '/learning/:continent',
      builder: (_, state) => LearningOverviewScreen(
        continent:
            Continent.values
                .where((c) => c.name == state.pathParameters['continent'])
                .firstOrNull ??
            Continent.europe,
      ),
    ),
    GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
    GoRoute(path: '/appearance', builder: (_, _) => const AppearanceScreen()),
    GoRoute(path: '/how-it-works', builder: (_, _) => const HowItWorksScreen()),
    GoRoute(path: '/flags', builder: (_, _) => const FlagsSetupScreen()),
    GoRoute(path: '/capitals', redirect: (_, _) => '/learn?topic=capitals'),
    GoRoute(
      path: '/learn',
      builder: (_, state) {
        Widget screen(String? preferredMode) => LearningScreen(
          key: ValueKey(state.uri.toString()),
          flagDifficulty: state.uri.queryParameters['topic'] == 'flags'
              ? FlagDifficulty.values
                        .where(
                          (d) =>
                              d.name ==
                              (state.uri.queryParameters['level'] ??
                                  preferredMode),
                        )
                        .firstOrNull ??
                    FlagDifficulty.write
              : null,
          capitalDifficulty: state.uri.queryParameters['topic'] == 'capitals'
              ? CapitalDifficulty.values
                        .where(
                          (d) =>
                              d.name ==
                              (state.uri.queryParameters['level'] ??
                                  preferredMode),
                        )
                        .firstOrNull ??
                    CapitalDifficulty.write
              : null,
        );
        final topic = state.uri.queryParameters['topic'];
        if ((topic != 'capitals' && topic != 'flags') ||
            state.uri.queryParameters.containsKey('level')) {
          return screen(null);
        }
        return Consumer(
          builder: (context, ref, _) {
            final continent = ref.watch(selectedContinentProvider);
            return ref
                .watch(appPreferencesProvider)
                .when(
                  loading: () => const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => LoadError(
                    onRetry: () => ref.invalidate(appPreferencesProvider),
                  ),
                  data: (preferences) =>
                      screen(preferences.difficultyFor(continent).mode),
                );
          },
        );
      },
    ),
  ],
);

class GeoKunaApp extends ConsumerStatefulWidget {
  const GeoKunaApp({super.key});
  @override
  ConsumerState<GeoKunaApp> createState() => _GeoKunaAppState();
}

class _GeoKunaAppState extends ConsumerState<GeoKunaApp>
    with WidgetsBindingObserver {
  late final _router = _createRouter();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      invalidateProgressProviders(ref.invalidate, includeDashboard: false);
    }
  }

  @override
  void didChangeLocales(List<Locale>? locales) =>
      ref.invalidate(deviceLanguageProvider);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final device = ref.watch(deviceLanguageProvider);
    final language = ref.watch(languageProvider).value ?? device;
    setPageLanguage(language.name);
    final style = ref.watch(appStyleProvider);
    setPageColor(GeoLook.forStyle(style).bar.toARGB32() & 0xFFFFFF);
    // Kept alive while the style is on; its letters appear when ready.
    ref.watch(styleFontsProvider(style));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: GeoLook.forStyle(style).overlay,
      child: MaterialApp.router(
        title: 'GeoKuna',
        debugShowCheckedModeBanner: false,
        locale: language.locale,
        supportedLocales: [for (final l in AppLanguage.values) l.locale],
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: GeoTheme.of(style),
        routerConfig: _router,
      ),
    );
  }
}

/// Bottom navigation for the three top-level places; Back returns to Today.
class _TabShell extends StatelessWidget {
  const _TabShell({required this.shell});
  final StatefulNavigationShell shell;

  void _open(int index) =>
      shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: shell.currentIndex == 0,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) shell.goBranch(0);
    },
    child: Scaffold(
      body: shell,
      bottomNavigationBar: GeoLook.of(context).style != AppStyle.classic
          ? StyleNavBar(
              labels: [
                context.l10n.navToday,
                context.l10n.navAtlas,
                context.l10n.navLearning,
              ],
              selected: shell.currentIndex,
              onSelected: _open,
            )
          : NavigationBar(
              selectedIndex: shell.currentIndex,
              onDestinationSelected: _open,
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.today_outlined),
                  selectedIcon: const Icon(Icons.today),
                  label: context.l10n.navToday,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.map_outlined),
                  selectedIcon: const Icon(Icons.map),
                  label: context.l10n.navAtlas,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.insights_outlined),
                  selectedIcon: const Icon(Icons.insights),
                  label: context.l10n.navLearning,
                ),
              ],
            ),
    ),
  );
}

class LoadError extends StatelessWidget {
  const LoadError({super.key, required this.onRetry});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 40),
          const SizedBox(height: 16),
          Text(context.l10n.loadErrorMessage, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: Text(context.l10n.retryLoad)),
        ],
      ),
    ),
  );
}
