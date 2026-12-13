import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_delivery_app/app/providers/firebase_providers.dart';
import 'package:mnd_delivery_app/core/constants/firebase_collections.dart';
import 'package:mnd_delivery_app/features/rides/domain/entities/payment_account.dart';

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
        .map(
          (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
              PaymentAccount.fromDoc(d.id, d.data()),
        )
        .toList()
      ..sort(
        (PaymentAccount a, PaymentAccount b) =>
            a.sortOrder.compareTo(b.sortOrder),
      );
  });
});

/// Whether rides may be paid through PayHere. Stays off until the admin turns
/// it on, so read `.valueOrNull ?? false`: while loading or on an error the
/// option is hidden rather than offered and then refused.
final StreamProvider<bool> ridePayHereEnabledProvider =
    StreamProvider<bool>((Ref ref) {
  return ref
      .watch(firestoreProvider)
      .collection('platform_config')
      .doc('payments')
      .snapshots()
      .map(
        (DocumentSnapshot<Map<String, dynamic>> snap) =>
            snap.data()?['ridePayHereEnabled'] == true,
      );
});
