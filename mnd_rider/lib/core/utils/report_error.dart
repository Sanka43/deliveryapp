import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Logs an error that is handled (swallowed) on purpose so it is still
/// visible: always in debug output, and as a non-fatal in Crashlytics on
/// native platforms. Never throws.
void reportHandledError(Object error, StackTrace? stack, {String? context}) {
  debugPrint('${context ?? 'handled error'}: $error');
  if (kIsWeb || kDebugMode) {
    return;
  }
  try {
    FirebaseCrashlytics.instance.recordError(
      error,
      stack,
      reason: context,
      fatal: false,
    );
  } catch (_) {
    // Crashlytics itself unavailable — nothing more to do.
  }
}
