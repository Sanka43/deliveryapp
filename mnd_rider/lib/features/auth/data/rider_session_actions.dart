import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/app/providers/firebase_providers.dart';
import 'package:mnd_rider/core/services/rider_location_service.dart';
import 'package:mnd_rider/core/utils/report_error.dart';
import 'package:mnd_rider/features/auth/data/rider_auth_repository.dart';
import 'package:mnd_rider/features/dashboard/presentation/providers/rider_dashboard_provider.dart';
import 'package:mnd_rider/features/delivery_requests/presentation/providers/order_request_session_provider.dart';
import 'package:mnd_rider/features/presence/data/rider_presence_repository.dart';

/// Firestore writes resolve only on server ack, so each cleanup step is capped;
/// otherwise an unreachable backend blocks sign-out forever.
const Duration _kSignOutStepTimeout = Duration(seconds: 4);

/// Signs out: stops GPS, goes offline, clears session state, FCM, Firebase Auth.
Future<void> riderSignOutAndClear(WidgetRef ref) async {
  try {
    await ref.read(riderLocationServiceProvider).setTrackingEnabled(false)
        .timeout(_kSignOutStepTimeout);
  } catch (e, st) {
    reportHandledError(e, st, context: 'sign-out: stop tracking');
  }
  try {
    await ref.read(riderDashboardProvider.notifier).setOnline(false)
        .timeout(_kSignOutStepTimeout);
  } catch (e, st) {
    reportHandledError(e, st, context: 'sign-out: dashboard offline');
  }
  // After sign-out there is no auth to retry with, so try twice now. If both
  // fail the server's stale-presence sweep flips the rider offline.
  for (int attempt = 0; attempt < 2; attempt++) {
    try {
      await ref
          .read(riderPresenceRepositoryProvider)
          .setOnline(false)
          .timeout(_kSignOutStepTimeout);
      break;
    } catch (e, st) {
      if (attempt == 1) {
        reportHandledError(e, st, context: 'sign-out: presence offline');
      }
    }
  }
  ref.read(orderRequestSessionProvider.notifier).resetSession();
  try {
    await ref.read(firebaseMessagingServiceProvider).unsubscribeOnSignOut()
        .timeout(_kSignOutStepTimeout);
  } catch (e, st) {
    reportHandledError(e, st, context: 'sign-out: FCM unsubscribe');
  }
  await ref.read(riderAuthRepositoryProvider).signOut();
}
