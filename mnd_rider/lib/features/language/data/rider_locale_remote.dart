import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/app/providers/firebase_providers.dart';
import 'package:mnd_rider/core/constants/firebase_collections.dart';
import 'package:mnd_rider/features/language/domain/rider_language.dart';

/// `riders/{uid}.locale` for the signed-in rider.
///
/// The rules allow only `{locale, updatedAt}` with locale in en/si/ta and deny
/// deleting the field, so this only ever writes a resolved [RiderLanguage].
abstract class RiderLocaleRemote {
  /// Current doc value, or null when signed out / missing.
  Future<String?> read();

  /// Writes the code; no-op when signed out.
  Future<void> write(RiderLanguage language);
}

final Provider<RiderLocaleRemote> riderLocaleRemoteProvider =
    Provider<RiderLocaleRemote>(
      (Ref ref) => FirestoreRiderLocaleRemote(
        ref.watch(firebaseAuthProvider),
        ref.watch(firestoreProvider),
      ),
    );

class FirestoreRiderLocaleRemote implements RiderLocaleRemote {
  FirestoreRiderLocaleRemote(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>>? get _doc {
    final String? uid = _auth.currentUser?.uid;
    return uid == null
        ? null
        : _db.collection(FirebaseCollections.riders).doc(uid);
  }

  @override
  Future<String?> read() async {
    final DocumentReference<Map<String, dynamic>>? doc = _doc;
    if (doc == null) return null;
    final Object? v = (await doc.get()).data()?[FirebaseCollections.riderLocale];
    return v is String ? v : null;
  }

  @override
  Future<void> write(RiderLanguage language) async {
    final DocumentReference<Map<String, dynamic>>? doc = _doc;
    if (doc == null) return;
    await doc.update(<String, Object>{
      FirebaseCollections.riderLocale: language.code,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
