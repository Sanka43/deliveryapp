import 'package:flutter/widgets.dart';
import 'package:mnd_rider/l10n/gen/app_localizations.dart';

export 'package:mnd_rider/l10n/gen/app_localizations.dart';

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
