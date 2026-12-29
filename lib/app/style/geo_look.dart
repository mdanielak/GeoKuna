import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'app_style.dart';

/// Tokens of one [AppStyle]: surfaces, ink, lines, corners and heading
/// letters. Read with `GeoLook.of(context)`; Material roles and widget themes
/// are built from it in [GeoTheme.of].
@immutable
class GeoLook extends ThemeExtension<GeoLook> {
  const GeoLook._({
    required this.style,
    required this.seed,
    required this.primary,
    this.onPrimary = Colors.white,
    this.night = false,
    required this.accent,
    required this.paper,
    required this.surface,
    required this.elevated,
    required this.card,
    required this.ink,
    required this.mutedInk,
    required this.outline,
    required this.border,
    required this.fieldBorder,
    required this.progress,
    required this.progressTrack,
    required this.bar,
    required this.onBar,
    required this.systemBar,
    required this.navBar,
    required this.onNavBar,
    required this.lineWidth,
    required this.cardRadius,
    required this.buttonRadius,
    required this.dialogRadius,
    required this.fieldRadius,
    required this.headingFamily,
    this.headingWeight = FontWeight.w700,
    this.headingSpacing = 0,
    this.bodyFamily,
    this.textFactor = 1,
    this.roundChips = false,
  });

  static const classic = GeoLook._(
    style: AppStyle.classic,
    seed: GeoTheme.seed,
    primary: GeoTheme.seed,
    accent: GeoTheme.seed,
    paper: GeoTheme.paper,
    surface: GeoTheme.ivory,
    elevated: GeoTheme.creamElevated,
    card: GeoTheme.creamCard,
    ink: GeoTheme.ink,
    mutedInk: GeoTheme.mutedInk,
    outline: Color(0xFF8AA878),
    border: GeoTheme.border,
    fieldBorder: GeoTheme.fieldBorder,
    progress: GeoTheme.progress,
    progressTrack: GeoTheme.progressTrack,
    bar: GeoTheme.paper,
    onBar: GeoTheme.ink,
    systemBar: GeoTheme.paper,
    navBar: GeoTheme.creamCard,
    onNavBar: GeoTheme.ink,
    lineWidth: 1,
    cardRadius: 20,
    buttonRadius: 16,
    dialogRadius: 24,
    fieldRadius: 14,
    headingFamily: 'Nunito',
    headingWeight: FontWeight.w800,
    headingSpacing: -.2,
    roundChips: true,
  );

  static const atlas = GeoLook._(
    style: AppStyle.atlas,
    seed: Color(0xFF2C6A86),
    primary: Color(0xFF1B2730),
    accent: Color(0xFFA62B63),
    paper: Color(0xFFF8F9F7),
    surface: Color(0xFFFFFFFF),
    elevated: Color(0xFFF1F4F3),
    card: Color(0xFFEDF1F1),
    ink: Color(0xFF1B2730),
    mutedInk: Color(0xFF45545D),
    outline: Color(0xFF64737B),
    border: Color(0xFF8D999F),
    fieldBorder: Color(0xFF64737B),
    progress: Color(0xFFA62B63),
    progressTrack: Color(0xFFDDE3E4),
    bar: Color(0xFFF8F9F7),
    onBar: Color(0xFF1B2730),
    systemBar: Color(0xFFF8F9F7),
    navBar: Color(0xFFF8F9F7),
    onNavBar: Color(0xFF1B2730),
    lineWidth: 1,
    cardRadius: 0,
    buttonRadius: 0,
    dialogRadius: 0,
    fieldRadius: 0,
    headingFamily: 'Brygada 1918',
    bodyFamily: 'Alegreya Sans',
    textFactor: 1.08,
  );

  static const trail = GeoLook._(
    style: AppStyle.trail,
    seed: Color(0xFF1E7B3A),
    primary: Color(0xFF17693A),
    accent: Color(0xFFC4161C),
    paper: Color(0xFFDDE7CF),
    surface: Color(0xFFFFFFFF),
    elevated: Color(0xFFF4F7EE),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF161A17),
    mutedInk: Color(0xFF3F4A41),
    outline: Color(0xFF5E6B60),
    border: Color(0xFF161A17),
    fieldBorder: Color(0xFF5E6B60),
    progress: Color(0xFF17693A),
    progressTrack: Color(0xFFBCCAAB),
    bar: Color(0xFFFFFFFF),
    onBar: Color(0xFF161A17),
    systemBar: Color(0xFFFFFFFF),
    navBar: Color(0xFFFFFFFF),
    onNavBar: Color(0xFF161A17),
    lineWidth: 1.4,
    cardRadius: 0,
    buttonRadius: 0,
    dialogRadius: 0,
    fieldRadius: 0,
    headingFamily: 'Barlow Condensed',
    bodyFamily: 'Barlow',
  );

  /// The dark style: the kuna writes at night, by the light of its lantern.
  /// Paper things (stamps, the picture's edge) stay light but toned down.
  static const postcard = GeoLook._(
    style: AppStyle.postcard,
    night: true,
    seed: Color(0xFFE9B44C),
    primary: Color(0xFFF0C36A),
    onPrimary: Color(0xFF23190A),
    accent: Color(0xFFCC402B),
    paper: Color(0xFF101E2B),
    surface: Color(0xFF1B3042),
    elevated: Color(0xFF1B3042),
    card: Color(0xFF1B3042),
    ink: Color(0xFFF0E9D8),
    mutedInk: Color(0xFFB7C2CA),
    outline: Color(0xFF8496A4),
    border: Color(0xFF3A5266),
    fieldBorder: Color(0xFF8496A4),
    progress: Color(0xFFE9B44C),
    progressTrack: Color(0xFF34495B),
    bar: Color(0xFF14283A),
    onBar: Color(0xFFF0E9D8),
    systemBar: Color(0xFF0B1620),
    navBar: Color(0xFF0B1620),
    onNavBar: Color(0xFFF0E9D8),
    lineWidth: 1,
    cardRadius: 2,
    buttonRadius: 2,
    dialogRadius: 2,
    fieldRadius: 2,
    headingFamily: 'Brygada 1918',
    bodyFamily: 'Barlow',
  );

  static GeoLook forStyle(AppStyle style) => switch (style) {
    AppStyle.classic => classic,
    AppStyle.atlas => atlas,
    AppStyle.trail => trail,
    AppStyle.postcard => postcard,
  };

  static GeoLook of(BuildContext context) =>
      Theme.of(context).extension<GeoLook>() ?? classic;

  final AppStyle style;

  /// [seed] gives the Material containers; [primary] fills buttons; [accent]
  /// marks the chosen tab or chip and the learner's progress.
  final Color seed, primary, onPrimary, accent;

  /// Light letters on dark paper; also darkens the maps.
  final bool night;
  final Color paper, surface, elevated, card;
  final Color ink, mutedInk;

  /// Edge of a control ([fieldBorder], at least 3:1) and of a card.
  final Color outline, border, fieldBorder;
  final Color progress, progressTrack;

  /// App bar, the phone's own bars and the bottom navigation.
  final Color bar, onBar, systemBar, navBar, onNavBar;
  final double lineWidth;
  final double cardRadius, buttonRadius, dialogRadius, fieldRadius;
  final String headingFamily;
  final FontWeight headingWeight;
  final double headingSpacing;

  /// Null: Roboto from the SDK.
  final String? bodyFamily;

  /// Alegreya Sans is small for its size.
  final double textFactor;
  final bool roundChips;

  /// For letters outside the bundled Latin set.
  static const fontFallback = ['Roboto'];

  BorderSide get line => BorderSide(color: border, width: lineWidth);

  /// Radius of a corner that is [classicRadius] in the classic style.
  double corner(double classicRadius) =>
      style == AppStyle.classic ? classicRadius : cardRadius;

  bool get _darkBar => bar.computeLuminance() < .3;

  SystemUiOverlayStyle get overlay {
    final icons = _darkBar ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: icons,
      statusBarBrightness: _darkBar ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: systemBar,
      systemNavigationBarIconBrightness: icons,
      systemNavigationBarContrastEnforced: false,
    );
  }

  /// Letters of headings (bundled, see [styleFontsProvider]).
  TextStyle? heading(TextStyle? style) => style?.copyWith(
    fontFamily: headingFamily,
    fontFamilyFallback: fontFallback,
    fontWeight: headingWeight,
    letterSpacing: headingSpacing,
  );

  /// Heading letters in a fixed [size], for the drawn parts of a style.
  TextStyle title(double size, {Color? color, FontWeight? weight}) => TextStyle(
    fontFamily: headingFamily,
    fontFamilyFallback: fontFallback,
    fontWeight: weight ?? headingWeight,
    letterSpacing: headingSpacing,
    fontSize: size,
    height: 1.1,
    color: color ?? ink,
  );

  /// Names of waters and notes on old maps.
  TextStyle italic(double size, {Color? color}) => TextStyle(
    fontFamily: 'Brygada 1918',
    fontFamilyFallback: fontFallback,
    fontStyle: FontStyle.italic,
    fontWeight: FontWeight.w400,
    fontSize: size,
    height: 1.2,
    color: color ?? ink,
  );

  @override
  GeoLook copyWith() => this;

  @override
  GeoLook lerp(GeoLook? other, double t) => t < .5 ? this : other ?? this;
}

const _brygada = (
  'Brygada 1918',
  ['Brygada1918-Regular', 'Brygada1918-SemiBold', 'Brygada1918-Bold'],
);
const _barlow = (
  'Barlow',
  ['Barlow-Regular', 'Barlow-Medium', 'Barlow-SemiBold'],
);

/// Font files of a style, read only when it is chosen: declared in the
/// pubspec, the web app would download all of them at every start.
const styleFonts = {
  AppStyle.classic: <(String, List<String>)>[],
  AppStyle.atlas: [
    _brygada,
    ('Brygada 1918', ['Brygada1918-Italic']),
    (
      'Alegreya Sans',
      ['AlegreyaSans-Regular', 'AlegreyaSans-Medium', 'AlegreyaSans-Bold'],
    ),
  ],
  AppStyle.trail: [
    _barlow,
    (
      'Barlow Condensed',
      [
        'BarlowCondensed-Medium',
        'BarlowCondensed-SemiBold',
        'BarlowCondensed-Bold',
      ],
    ),
  ],
  AppStyle.postcard: [
    _brygada,
    _barlow,
    ('Kalam', ['Kalam-Regular']),
  ],
};

/// Resolves when the letters of the style are ready.
final styleFontsProvider = FutureProvider.family<void, AppStyle>((
  ref,
  style,
) async {
  for (final (family, files) in styleFonts[style]!) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load('assets/fonts/styles/$file.ttf'));
    }
    await loader.load();
  }
});
