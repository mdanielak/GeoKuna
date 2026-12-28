import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'app/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(GeoTheme.systemOverlayStyle);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Nunito',
    ], await rootBundle.loadString('assets/fonts/OFL-Nunito.txt'));
  });
  final container = ProviderContainer();
  // The saved language may differ from the phone's: read it before the first
  // frame, but do not let a slow database hold the app back.
  await container
      .read(languageProvider.future)
      .then<void>((_) {}, onError: (_) {})
      .timeout(const Duration(seconds: 2), onTimeout: () {});
  runApp(
    UncontrolledProviderScope(container: container, child: const GeoKunaApp()),
  );
}
