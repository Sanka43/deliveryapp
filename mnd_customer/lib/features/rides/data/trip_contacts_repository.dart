import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_delivery_app/app/providers/firebase_providers.dart';
import 'package:mnd_delivery_app/core/constants/firebase_collections.dart';

/// `trips/{tripId}/contacts/current`, readable only by the trip's customer
/// and assigned rider while the trip is active.
class TripContacts {
  const TripContacts({
    this.riderName = '',
    this.riderPhone = '',
    this.customerName = '',
    this.customerPhone = '',
  });

  final String riderName;
  final String riderPhone;
  final String customerName;
  final String customerPhone;

  factory TripContacts.fromMap(Map<String, dynamic> m) => TripContacts(
        riderName: (m['riderName'] as String?)?.trim() ?? '',
        riderPhone: (m['riderPhone'] as String?)?.trim() ?? '',
        customerName: (m['customerName'] as String?)?.trim() ?? '',
        customerPhone: (m['customerPhone'] as String?)?.trim() ?? '',
      );
}

/// Live contacts for a trip. Emits null when the doc is missing or the read
/// is denied, so the UI falls back to the callable lookup.
final AutoDisposeStreamProviderFamily<TripContacts?, String>
    tripContactsProvider =
    StreamProvider.autoDispose.family<TripContacts?, String>(
  (Ref ref, String tripId) {
    final FirebaseFirestore db = ref.watch(firestoreProvider);
    return db
        .collection(FirebaseCollections.trips)
        .doc(tripId)
        .collection('contacts')
        .doc('current')
        .snapshots()
        .map<TripContacts?>((DocumentSnapshot<Map<String, dynamic>> s) {
      final Map<String, dynamic>? d = s.data();
      return d == null ? null : TripContacts.fromMap(d);
    }).handleError((Object _) {});
  },
);
