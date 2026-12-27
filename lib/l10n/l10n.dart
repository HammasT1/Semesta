import 'package:flutter/widgets.dart';
import 'package:taxila_one/l10n/gen/app_localizations.dart';

export 'package:taxila_one/l10n/gen/app_localizations.dart';

extension L10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
