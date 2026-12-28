import 'dart:ui';

import 'package:intl/date_symbol_data_local.dart';
import 'package:taxila_one/l10n/l10n.dart';

/// Strings for notifications, which are built without a BuildContext:
/// the device locale if the app supports it, else English. Also loads
/// that locale's date symbols, which may not be loaded yet when a sync
/// runs before the first frame.
Future<AppLocalizations> notificationLocalizations() async {
  final device = PlatformDispatcher.instance.locale;
  final supported = AppLocalizations.supportedLocales.any(
    (l) => l.languageCode == device.languageCode,
  );
  final l10n = lookupAppLocalizations(supported ? device : const Locale('en'));
  await initializeDateFormatting(l10n.localeName);
  return l10n;
}
