import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// Language used when no [AppLocalizations] is above a widget, e.g. in a test
/// that pumps one screen without the whole app.
const fallbackLocale = Locale('pl');

extension L10nContext on BuildContext {
  /// Texts in the language of the app.
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ??
      lookupAppLocalizations(fallbackLocale);
}
