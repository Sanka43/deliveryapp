import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/app/providers/firebase_providers.dart';
import 'package:mnd_rider/core/constants/firebase_collections.dart';
import 'package:mnd_rider/core/utils/user_facing_error.dart';
import 'package:mnd_rider/features/payments/domain/payment_account.dart';

/// BRUM's bank accounts, in the order the admin set. Rules only allow reading
/// active ones, so the query has to ask for exactly that.
final AutoDisposeStreamProvider<List<PaymentAccount>> paymentAccountsProvider =
    StreamProvider.autoDispose<List<PaymentAccount>>((Ref ref) {
  return ref
      .watch(firestoreProvider)
      .collection(FirebaseCollections.paymentAccounts)
      .where('active', isEqualTo: true)
      .snapshots()
      .map((QuerySnapshot<Map<String, dynamic>> snap) {
    return snap.docs
        .map((QueryDocumentSnapshot<Map<String, dynamic>> d) =>
            PaymentAccount.fromDoc(d.id, d.data()))
        .toList()
      ..sort((PaymentAccount a, PaymentAccount b) =>
          a.sortOrder.compareTo(b.sortOrder));
  });
});

class RideQrPaymentRepository {
  RideQrPaymentRepository(this._ref);

  final Ref _ref;

  /// Sends the customer's QR payment for checking. Returns an error message,
  /// or null on success.
  Future<String?> submit({
    required String tripId,
    String reference = '',
    Uint8List? slipBytes,
  }) async {
    final String? uid = _ref.read(firebaseAuthProvider).currentUser?.uid;
    if (uid == null) {
      return 'You must be signed in.';
    }
    try {
      final String? slipPath = slipBytes == null
          ? null
          : await _ref.read(firebaseStorageServiceProvider).uploadRideQrSlip(
                riderId: uid,
                bytes: slipBytes,
              );
      await _ref
          .read(firebaseFunctionsProvider)
          .httpsCallable('submitRideQrPayment')
          .call<dynamic>(<String, dynamic>{
        'tripId': tripId,
        if (reference.trim().isNotEmpty) 'reference': reference.trim(),
        'slipPath': ?slipPath,
      });
      return null;
    } on FirebaseFunctionsException catch (e) {
      return e.message ?? 'Could not send the payment.';
    } catch (e) {
      return userFacingError(e, fallback: 'Could not send the payment.');
    }
  }
}

final Provider<RideQrPaymentRepository> rideQrPaymentRepositoryProvider =
    Provider<RideQrPaymentRepository>(RideQrPaymentRepository.new);
