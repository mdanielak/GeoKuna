import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'app/style/geo_look.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Nunito',
    ], await rootBundle.loadString('assets/fonts/OFL-Nunito.txt'));
    yield LicenseEntryWithLineBreaks(const [
      'Alegreya Sans',
      'Barlow',
      'Barlow Condensed',
      'Brygada 1918',
      'Kalam',
    ], await rootBundle.loadString('assets/fonts/styles/OFL.txt'));
  });
  final container = ProviderContainer();
  // The saved language may differ from the phone's and the style from the
  // classic one: read them before the first frame, but do not let a slow
  // database hold the app back.
  await container
      .read(languageProvider.future)
      .then<void>((_) {}, onError: (_) {})
      .then(
        (_) => container.read(
          styleFontsProvider(container.read(appStyleProvider)).future,
        ),
      )
      .then<void>((_) {}, onError: (_) {})
      .timeout(const Duration(seconds: 2), onTimeout: () {});
  SystemChrome.setSystemUIOverlayStyle(
    GeoLook.forStyle(container.read(appStyleProvider)).overlay,
  );
  runApp(
    UncontrolledProviderScope(container: container, child: const GeoKunaApp()),
  );
}
