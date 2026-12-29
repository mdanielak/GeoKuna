import '../../l10n/l10n.dart';

/// Look of the screens, chosen in Settings. Learning is the same in each.
enum AppStyle {
  classic,

  /// School atlas: map frame, index tabs, scale bar.
  atlas,

  /// Hiking trail: signpost, trail marks, contour lines.
  trail,

  /// Postcard from the kuna and a stamp album.
  postcard;

  String label(AppLocalizations l10n) => l10n.appStyleName(name);
  String description(AppLocalizations l10n) => l10n.appStyleDescription(name);
}
