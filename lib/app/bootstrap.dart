import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taxila_one/app/app.dart';
import 'package:taxila_one/app/app_config.dart';
import 'package:taxila_one/app/router.dart';
import 'package:taxila_one/core/notifications/local_notification_gateway.dart';
import 'package:taxila_one/core/notifications/notification_providers.dart';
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

  // The container is created after the gateway, but a tapped notification
  // can only arrive once the app is running, by which time it exists.
  late final ProviderContainer container;
  final notifications = await LocalNotificationGateway.create(
    onTap: (route) => container.read(routerProvider).go(route),
  );
  final deviceZone = notifications.deviceTimeZone;

  container = ProviderContainer(
    overrides: [
      settingsStoreProvider.overrideWithValue(settings),
      notificationGatewayProvider.overrideWithValue(notifications),
      foreignDeviceTimeZoneProvider.overrideWithValue(
        deviceZone == null || deviceZone == AppConfig.timeZone
            ? null
            : deviceZone,
      ),
    ],
  );

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const TaxilaOneApp(),
    ),
  );
}
