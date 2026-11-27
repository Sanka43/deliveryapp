import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:mnd_delivery_app/core/constants/firebase_collections.dart';
import 'package:mnd_delivery_app/core/utils/user_facing_error.dart';
import 'package:mnd_delivery_app/features/customer/domain/entities/customer_profile.dart';
import 'package:mnd_delivery_app/features/customer/domain/profile_update_result.dart';

class CustomerProfileRepository {
  CustomerProfileRepository({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
    FirebaseStorage? storage,
  })  : _auth = auth,
        _firestore = firestore,
        _storage = storage ?? FirebaseStorage.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  DocumentReference<Map<String, dynamic>> _customerDoc(String uid) =>
      _firestore.collection(FirebaseCollections.customers).doc(uid);

  Reference _profilePhotoRef(String uid) =>
      _storage.ref().child('customers/$uid/profile.jpg');

  Reference _employerLogoRef(String uid) =>
      _storage.ref().child('customers/$uid/employer_logo.jpg');

  /// Live profile from Auth + [customers] doc for [user].
  ///
  /// Callers rebind per user (see [customerProfileStreamProvider]); don't wrap
  /// this in authStateChanges().asyncExpand — asyncExpand never cancels the
  /// old user's never-ending listener, so a sign-out leaves it stuck on
  /// permission-denied.
  Stream<CustomerProfile> watchProfile(User user) {
    return _customerDoc(user.uid).snapshots().map(
      (DocumentSnapshot<Map<String, dynamic>> snapshot) {
        if (!snapshot.exists && !snapshot.metadata.isFromCache) {
          unawaited(ensureCustomerProfile(user));
        }
        return CustomerProfile.merge(user, snapshot.data());
      },
    );
  }

  /// Ensures a customer profile document exists for this user.
  /// Dual-role support: if a user registered as a rider first, this
  /// automatically creates their customer document, prefilling name from the rider profile.
  Future<void> ensureCustomerProfile(User user) async {
    try {
      final DocumentReference<Map<String, dynamic>> ref = _customerDoc(user.uid);
      final DocumentSnapshot<Map<String, dynamic>> snap = await ref.get();
      if (snap.exists) {
        return;
      }
      String? resolvedName = user.displayName;
      if (resolvedName == null || resolvedName.trim().isEmpty) {
        try {
          final DocumentSnapshot<Map<String, dynamic>> riderDoc =
              await _firestore.collection(FirebaseCollections.riders).doc(user.uid).get();
          final String? riderFullName = riderDoc.data()?['fullName'] as String?;
          if (riderFullName != null && riderFullName.trim().isNotEmpty) {
            resolvedName = riderFullName.trim();
          }
        } catch (_) {}
      }

      await ref.set(<String, dynamic>{
        'uid': user.uid,
        'role': 'customer',
        'displayName': resolvedName,
        'email': user.email,
        'phoneNumber': user.phoneNumber,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  /// One-shot read of Auth + [customers] doc for the signed-in user.
  Future<CustomerProfile?> fetchCurrentProfile() async {
    final User? user = _auth.currentUser;
    if (user == null) {
      return null;
    }
    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await _customerDoc(user.uid).get();
    return CustomerProfile.merge(user, snapshot.data());
  }

  /// Writes [displayName], optional [email], and optional [bio] to Firestore and syncs name to Firebase Auth.
  Future<ProfileUpdateResult> updateProfile({
    required String displayName,
    String? email,
    String? bio,
  }) async {
    final User? user = _auth.currentUser;
    if (user == null) {
      return ProfileUpdateResult.failure('You must be signed in.');
    }

    final String trimmedName = displayName.trim();
    if (trimmedName.isEmpty) {
      return ProfileUpdateResult.failure('Please enter your name.');
    }

    final String? emailTrimmed = email?.trim();
    final String? emailField =
        emailTrimmed == null || emailTrimmed.isEmpty ? null : emailTrimmed;

    final String? bioTrimmed = bio?.trim();
    final String? bioField =
        bioTrimmed == null || bioTrimmed.isEmpty ? null : bioTrimmed;

    final Map<String, dynamic> payload = <String, dynamic>{
      'displayName': trimmedName,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (emailField != null) {
      payload['email'] = emailField;
    } else {
      payload['email'] = FieldValue.delete();
    }
    if (bioField != null) {
      payload['bio'] = bioField;
    } else {
      payload['bio'] = FieldValue.delete();
    }

    try {
      final DocumentReference<Map<String, dynamic>> ref = _customerDoc(user.uid);
      // A missing doc makes this merge a *create*, which the rules only allow
      // with uid + role — e.g. when post-OTP _ensureUserProfile failed.
      final DocumentSnapshot<Map<String, dynamic>> existing = await ref.get();
      if (!existing.exists) {
        payload['uid'] = user.uid;
        payload['role'] = 'customer';
        payload['createdAt'] = FieldValue.serverTimestamp();
        final String? phone = user.phoneNumber?.trim();
        if (phone != null && phone.isNotEmpty) {
          payload['phoneNumber'] = phone;
        }
        if (emailField == null) {
          payload.remove('email');
        }
        if (bioField == null) {
          payload.remove('bio');
        }
      }
      await ref.set(payload, SetOptions(merge: true));
    } catch (e) {
      return ProfileUpdateResult.failure(
        userFacingError(e, fallback: 'Could not save your profile.'),
      );
    }

    try {
      await user.updateDisplayName(trimmedName);
      await user.reload();
    } catch (e) {
      return ProfileUpdateResult.failure(
        userFacingError(
          e,
          fallback: 'Saved to cloud, but could not refresh sign-in name.',
        ),
      );
    }

    return const ProfileUpdateResult.success();
  }

  /// Uploads [file] to Storage and writes [photoUrl] on the customer doc + Auth.
  Future<ProfileUpdateResult> uploadProfilePhoto(File file) async {
    final User? user = _auth.currentUser;
    if (user == null) {
      return ProfileUpdateResult.failure('You must be signed in.');
    }

    try {
      final Reference ref = _profilePhotoRef(user.uid);
      await ref.putFile(
        file,
        SettableMetadata(contentType: 'image/jpeg'),
      );
      final String downloadUrl = await ref.getDownloadURL();

      await _customerDoc(user.uid).set(
        <String, dynamic>{
          'photoUrl': downloadUrl,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await user.updatePhotoURL(downloadUrl);
      await user.reload();
      return const ProfileUpdateResult.success();
    } catch (e) {
      return ProfileUpdateResult.failure(
        userFacingError(e, fallback: 'Could not upload profile photo.'),
      );
    }
  }

  /// Removes the Storage object and clears [photoUrl] on Firestore + Auth.
  Future<ProfileUpdateResult> removeProfilePhoto() async {
    final User? user = _auth.currentUser;
    if (user == null) {
      return ProfileUpdateResult.failure('You must be signed in.');
    }

    try {
      try {
        await _profilePhotoRef(user.uid).delete();
      } on FirebaseException catch (e) {
        if (e.code != 'object-not-found') {
          rethrow;
        }
      }

      await _customerDoc(user.uid).set(
        <String, dynamic>{
          'photoUrl': FieldValue.delete(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await user.updatePhotoURL(null);
      await user.reload();
      return const ProfileUpdateResult.success();
    } catch (e) {
      return ProfileUpdateResult.failure(
        userFacingError(e, fallback: 'Could not remove profile photo.'),
      );
    }
  }

  /// Clears profile photo, saved addresses, and the customer profile document.
  /// Caller must delete the Firebase Auth user afterwards.
  Future<void> wipeAccountOwnedData(String uid) async {
    try {
      await _profilePhotoRef(uid).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') {
        // Best-effort: continue wiping Firestore even if Storage fails.
      }
    } catch (_) {}

    final QuerySnapshot<Map<String, dynamic>> addresses =
        await _customerDoc(uid).collection('saved_addresses').get();
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in addresses.docs) {
      await doc.reference.delete();
    }

    final DocumentSnapshot<Map<String, dynamic>> profile =
        await _customerDoc(uid).get();
    if (profile.exists) {
      await _customerDoc(uid).delete();
    }
  }

  /// Saves or updates the employer / hiring business profile for job postings.
  Future<void> updateEmployerProfile({
    required String businessName,
    File? logoFile,
    String? phone,
    String? whatsapp,
    String? location,
  }) async {
    final User? user = _auth.currentUser;
    if (user == null) {
      throw StateError('You must be signed in.');
    }

    String? logoUrl;
    if (logoFile != null) {
      final Reference ref = _employerLogoRef(user.uid);
      final UploadTask task = ref.putFile(
        logoFile,
        SettableMetadata(contentType: 'image/jpeg'),
      );
      final TaskSnapshot snap = await task;
      logoUrl = await snap.ref.getDownloadURL();
    }

    final Map<String, dynamic> payload = <String, dynamic>{
      'employerBusinessName': businessName.trim(),
      if (logoUrl != null) 'employerLogoUrl': logoUrl,
      if (phone != null) 'employerPhone': phone.trim(),
      if (whatsapp != null) 'employerWhatsapp': whatsapp.trim(),
      if (location != null) 'employerLocation': location.trim(),
      'employerProfileUpdatedAt': FieldValue.serverTimestamp(),
    };

    await _customerDoc(user.uid).set(payload, SetOptions(merge: true));
  }
}
