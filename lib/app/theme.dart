import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

import '../features/atlas/continent.dart';
import 'style/app_style.dart';
import 'style/geo_look.dart';
import 'style/style_headers.dart';
import 'style/trail_parts.dart';

/// GeoKuna design tokens (look v2: GeoKuna_Production_v2_1
/// `design/color_tokens.json`). Material roles come from the brand green on
/// cream paper; [GeoColors] holds the few app-specific roles Material lacks
/// (answer states, trivia, streak). Map palettes live in
/// `map_style.dart`, because each map style has its own cartographic colours.
/// The constants describe the classic style; shared widgets read [GeoLook].
abstract final class GeoTheme {
  static const seed = Color(0xFF0B6B3A);
  static const paper = Color(0xFFFFF9E9);
  static const ivory = Color(0xFFFFFDF6);
  static const creamCard = Color(0xFFF6EFD9);
  static const creamElevated = Color(0xFFFCF5E1);
  static const ink = Color(0xFF0F3D27);
  static const mutedInk = Color(0xFF3A5745);
  static const border = Color(0xFFCFE4B2);

  /// Edge of a control and filled part of a progress bar: at least 3:1
  /// against the background, unlike the decorative [border] of cards.
  static const fieldBorder = Color(0xFF789666);
  static const progress = Color(0xFF3F8F3A);
  static const progressTrack = Color(0xFFE5DEC8);
  static const bannerScrim = Color(0x59082616);

  static ThemeData light() => of(AppStyle.classic);

  static ThemeData of(AppStyle style) {
    final look = GeoLook.forStyle(style);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: look.seed,
          surface: look.paper,
          brightness: look.night ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: look.primary,
          onPrimary: look.onPrimary,
          secondaryContainer: look.night ? const Color(0xFF2F4F6A) : null,
          onSecondaryContainer: look.night ? look.ink : null,
          onSurface: look.ink,
          onSurfaceVariant: look.mutedInk,
          outline: look.outline,
          outlineVariant: look.border,
          surfaceContainerLowest: look.surface,
          surfaceContainerLow: look.elevated,
          surfaceContainer: look.card,
          surfaceContainerHigh: look.card,
          surfaceContainerHighest: look.card,
        );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: look.bodyFamily,
      fontFamilyFallback: look.bodyFamily == null ? null : GeoLook.fontFallback,
      typography: look.textFactor == 1
          ? null
          : Typography.material2021(
              platform: defaultTargetPlatform,
              colorScheme: scheme,
              englishLike: Typography.englishLike2021.apply(
                fontSizeFactor: look.textFactor,
              ),
            ),
    );
    // Type scale: the body letters of the style (Roboto, bundled, in the
    // classic one); headings that carry the question or a screen's subject
    // in its heading letters.
    final text = base.textTheme.copyWith(
      headlineMedium: look.heading(base.textTheme.headlineMedium),
      headlineSmall: look.heading(base.textTheme.headlineSmall),
      titleLarge: look.heading(base.textTheme.titleLarge),
      labelMedium: base.textTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    );
    return base.copyWith(
      textTheme: text,
      scaffoldBackgroundColor: look.paper,
      appBarTheme: AppBarTheme(
        backgroundColor: look.bar,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: look.overlay,
        centerTitle: false,
        foregroundColor: look.onBar,
        iconTheme: IconThemeData(color: look.onBar),
        titleTextStyle: look
            .heading(base.textTheme.titleLarge)
            ?.copyWith(fontSize: 22, color: look.onBar),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(look.cardRadius),
          side: look.line,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: look.surface,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: look.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(look.dialogRadius),
          side: look.line,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: look.border.withValues(alpha: .7),
        thickness: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: look.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(look.fieldRadius),
          borderSide: BorderSide(color: look.fieldBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(look.fieldRadius),
          borderSide: BorderSide(color: look.fieldBorder),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: look.roundChips
            ? StadiumBorder(side: look.line)
            : RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(look.cardRadius),
                side: look.line,
              ),
        backgroundColor: look.surface,
        selectedColor: look.accent,
        secondarySelectedColor: look.accent,
        labelStyle: base.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: WidgetStateColor.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? Colors.white : look.ink,
          ),
        ),
      ),
      // Compact bottom bar: icons and labels, without the tall M3 default.
      navigationBarTheme: NavigationBarThemeData(
        height: 56,
        backgroundColor: look.navBar,
        indicatorColor: const Color(0xFFDDEFC6),
        labelPadding: const EdgeInsets.only(top: 2),
        labelTextStyle: WidgetStatePropertyAll(
          base.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: ink,
          ),
        ),
        iconTheme: const WidgetStatePropertyAll(
          IconThemeData(size: 22, color: ink),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: look.progress,
        linearTrackColor: look.progressTrack,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(look.buttonRadius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          side: BorderSide(color: look.border, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(look.buttonRadius),
          ),
        ),
      ),
      extensions: [look.night ? GeoColors.night : GeoColors.light, look],
    );
  }
}

/// AppBar of the screens about one region. The atlas and the trail draw their
/// own head; [mark] is the trail mark of the training.
AppBar regionAppBar(
  BuildContext context, {
  required Continent continent,
  required String title,
  List<Widget> actions = const [],
  Color mark = TrailColors.green,
}) {
  final look = GeoLook.of(context);
  return AppBar(
    toolbarHeight: 52,
    systemOverlayStyle: look.overlay,
    flexibleSpace: ExcludeSemantics(
      child: switch (look.style) {
        AppStyle.atlas => AtlasHeader(continent),
        AppStyle.trail => TrailHeader(continent, mark: mark),
        _ => _LandscapeHeader(continent),
      },
    ),
    title: look.style == AppStyle.trail
        ? TrailTitle(title, mark: mark)
        : Text(
            title,
            style: look
                .heading(Theme.of(context).textTheme.titleMedium)
                ?.copyWith(fontSize: 18, color: look.onBar),
          ),
    actions: actions,
  );
}

/// The region's v2 landscape with a left paper fade, so the back button and
/// title stay legible at any text size.
class _LandscapeHeader extends StatelessWidget {
  const _LandscapeHeader(this.continent);
  final Continent continent;

  @override
  Widget build(BuildContext context) {
    final look = GeoLook.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/v2/quiz_header_${continent.artId}.webp',
          fit: BoxFit.cover,
          alignment: Alignment.bottomRight,
          cacheWidth: 1080,
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              stops: const [0, .58, .92],
              colors: [
                look.bar.withValues(alpha: .96),
                look.bar.withValues(alpha: .88),
                look.bar.withValues(alpha: .15),
              ],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0, .42],
              colors: [
                look.bar.withValues(alpha: .7),
                // Not Colors.transparent: that is black and greys the fade.
                look.bar.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// App-specific colour roles; read with `GeoColors.of(context)`.
@immutable
class GeoColors extends ThemeExtension<GeoColors> {
  const GeoColors({
    required this.correct,
    required this.correctContainer,
    required this.onCorrectContainer,
    required this.wrong,
    required this.wrongContainer,
    required this.onWrongContainer,
    required this.typoContainer,
    required this.onTypoContainer,
    required this.triviaContainer,
    required this.triviaBorder,
    required this.triviaTitle,
    required this.onTriviaContainer,
    required this.flagFrame,
    required this.flagFrameBorder,
    required this.speechBubble,
    required this.streak,
  });

  static const light = GeoColors(
    correct: Color(0xFF2E7D57),
    correctContainer: Color(0xFFE2F1E5),
    onCorrectContainer: Color(0xFF185B2A),
    wrong: Color(0xFFA63A2B),
    wrongContainer: Color(0xFFFCE8E6),
    onWrongContainer: Color(0xFF8C1D18),
    typoContainer: Color(0xFFFFF1C2),
    onTypoContainer: Color(0xFF624700),
    triviaContainer: Color(0xFFFCF0CF),
    triviaBorder: Color(0xFFE5C46B),
    triviaTitle: Color(0xFF5C3F00),
    onTriviaContainer: Color(0xFF3B2F12),
    // Barely grey so white flag fields (Netherlands, Poland) stay visible.
    flagFrame: Color(0xFFE9E8E3),
    flagFrameBorder: Color(0xFF7C887E),
    speechBubble: Color(0xFFFFFDF6),
    streak: Color(0xFFC25A00),
  );

  static const night = GeoColors(
    correct: Color(0xFF7FCF9F),
    correctContainer: Color(0xFF17402F),
    onCorrectContainer: Color(0xFFC4ECD3),
    wrong: Color(0xFFFF9C8B),
    wrongContainer: Color(0xFF50262A),
    onWrongContainer: Color(0xFFFFD6CF),
    typoContainer: Color(0xFF463A17),
    onTypoContainer: Color(0xFFFFE7A6),
    triviaContainer: Color(0xFF2D2C26),
    triviaBorder: Color(0xFF8C7335),
    triviaTitle: Color(0xFFF0C36A),
    onTriviaContainer: Color(0xFFF0E9D8),
    // Dark enough for white flag fields, light enough for black ones.
    flagFrame: Color(0xFF3B5265),
    flagFrameBorder: Color(0xFF8496A4),
    speechBubble: Color(0xFF223A4E),
    streak: Color(0xFFFFAE57),
  );

  final Color correct, correctContainer, onCorrectContainer;
  final Color wrong, wrongContainer, onWrongContainer;
  final Color typoContainer, onTypoContainer;
  final Color triviaContainer, triviaBorder, triviaTitle;
  final Color onTriviaContainer;
  final Color flagFrame, flagFrameBorder, speechBubble, streak;

  static GeoColors of(BuildContext context) =>
      Theme.of(context).extension<GeoColors>() ?? light;

  @override
  GeoColors copyWith() => this;

  @override
  GeoColors lerp(GeoColors? other, double t) => t < .5 ? this : other ?? this;
}
