import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/app/providers/firebase_providers.dart';
import 'package:mnd_rider/core/constants/firebase_collections.dart';
import 'package:mnd_rider/features/subscription/domain/rider_fee.dart';

/// Live pay-per-ride rates from `platform_config/fees`, admin-editable.
final StreamProvider<RiderFeeRates> riderFeeRatesProvider =
    StreamProvider<RiderFeeRates>((Ref ref) {
      return ref
          .watch(firestoreProvider)
          .collection(FirebaseCollections.platformConfig)
          .doc(FirebaseCollections.platformFeesDocId)
          .snapshots()
          .map(
            (DocumentSnapshot<Map<String, dynamic>> snap) =>
                RiderFeeRates.fromConfig(snap.data()),
          );
    });
