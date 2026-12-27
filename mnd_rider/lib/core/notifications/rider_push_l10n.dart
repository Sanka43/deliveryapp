import 'dart:ui';

import 'package:mnd_rider/features/language/domain/rider_language.dart';
import 'package:mnd_rider/features/language/presentation/providers/rider_locale_provider.dart'
    show kRiderLocalePrefKey;
import 'package:mnd_rider/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Localizations for code with no BuildContext (FCM background isolate,
/// foreground push, notification taps). Reads the saved app language from
/// SharedPreferences, else the phone language, else English.
Future<AppLocalizations> riderPushL10n() async {
  String? saved;
  try {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    saved = prefs.getString(kRiderLocalePrefKey);
  } catch (_) {
    saved = null;
  }
  final RiderLanguage lang = resolveRiderLanguage(
    saved,
    PlatformDispatcher.instance.locales,
  );
  return lookupAppLocalizations(Locale(lang.code));
}
