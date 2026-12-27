import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxila_one/app/app.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';
import 'package:taxila_one/core/settings/settings_store.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    developer.log(
      details.exceptionAsString(),
      name: 'taxila_one',
      error: details.exception,
      stackTrace: details.stack,
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    developer.log(
      'Uncaught error',
      name: 'taxila_one',
      error: error,
      stackTrace: stack,
    );
    return false;
  };

  LicenseRegistry.addLicense(() async* {
    for (final (font, file) in [
      ('Inter', 'assets/fonts/OFL-Inter.txt'),
      ('Source Serif 4', 'assets/fonts/OFL-SourceSerif4.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        font,
      ], await rootBundle.loadString(file));
    }
  });

  final settings = await SharedPrefsSettingsStore.open();

  runApp(
    ProviderScope(
      overrides: [settingsStoreProvider.overrideWithValue(settings)],
      child: const TaxilaOneApp(),
    ),
  );
}
