import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/app/providers/firebase_providers.dart';
import 'package:mnd_rider/core/constants/firebase_collections.dart';
import 'package:mnd_rider/core/services/analytics_service.dart';
import 'package:mnd_rider/core/services/firebase/firebase_storage_service.dart';
import 'package:mnd_rider/features/auth/data/rider_registration_validator.dart';
import 'package:mnd_rider/features/auth/domain/rider_auth_issue.dart';
import 'package:mnd_rider/features/auth/domain/rider_profile_document.dart';
import 'package:mnd_rider/features/auth/domain/rider_registration_form.dart';
import 'package:mnd_rider/features/auth/domain/rider_service_type.dart';

final Provider<RiderAuthRepository> riderAuthRepositoryProvider =
    Provider<RiderAuthRepository>((Ref ref) {
      return RiderAuthRepository(
        auth: ref.watch(firebaseAuthProvider),
        firestore: ref.watch(firestoreProvider),
        storage: ref.watch(firebaseStorageServiceProvider),
        functions: ref.watch(firebaseFunctionsProvider),
      );
    });

class RiderAuthRepository {
  RiderAuthRepository({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
    required FirebaseStorageService storage,
    required FirebaseFunctions functions,
  }) : _auth = auth,
       _firestore = firestore,
       _storage = storage,
       _functions = functions;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorageService _storage;
  final FirebaseFunctions _functions;

  CollectionReference<Map<String, dynamic>> get _riders =>
      _firestore.collection(FirebaseCollections.riders);

  User? get currentUser => _auth.currentUser;

  Future<RiderProfileDocument?> fetchRiderProfile(String uid) async {
    final DocumentSnapshot<Map<String, dynamic>> snap = await _riders
        .doc(uid)
        .get();
    if (!snap.exists || snap.data() == null) {
      return null;
    }
    return RiderProfileDocument.fromFirestore(snap.id, snap.data()!);
  }

  Stream<RiderProfileDocument?> watchRiderProfile(String uid) {
    return _riders.doc(uid).snapshots().map((
      DocumentSnapshot<Map<String, dynamic>> snap,
    ) {
      if (!snap.exists || snap.data() == null) {
        return null;
      }
      return RiderProfileDocument.fromFirestore(snap.id, snap.data()!);
    });
  }

  /// Requests an OTP via SMSlenz Cloud Function. Returns server `sessionId`.
  ///
  /// [purpose]: `rider_login` (must already be registered) or `rider_register`.
  Future<String> sendPhoneOtp(
    String e164Phone, {
    required String purpose,
  }) async {
    final HttpsCallableResult<dynamic> result = await _functions
        .httpsCallable('requestPhoneOtp')
        .call(<String, dynamic>{'phone': e164Phone, 'purpose': purpose});
    final Object? data = result.data;
    if (data is Map) {
      final Object? sessionId = data['sessionId'];
      if (sessionId is String && sessionId.isNotEmpty) {
        return sessionId;
      }
    }
    throw FirebaseAuthException(code: 'otp-start-failed');
  }

  Future<void> verifyPhoneOtp({
    required String verificationId,
    required String smsCode,
    required String e164Phone,
  }) async {
    if (verificationId.isEmpty) {
      throw FirebaseAuthException(code: 'invalid-verification-id');
    }

    final HttpsCallableResult<dynamic> result = await _functions
        .httpsCallable('verifyPhoneOtp')
        .call(<String, dynamic>{
          'phone': e164Phone,
          'otp': smsCode.trim(),
          'sessionId': verificationId,
        });

    final Object? data = result.data;
    String? customToken;
    if (data is Map) {
      final Object? raw = data['customToken'];
      if (raw is String && raw.isNotEmpty) {
        customToken = raw;
      }
    }
    if (customToken == null) {
      throw FirebaseAuthException(code: 'otp-complete-failed');
    }

    await _auth.signInWithCustomToken(customToken);
    unawaited(AnalyticsService.logLogin());
    await _auth.currentUser?.reload();
    if (!isPhoneVerifiedFor(e164Phone)) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      await _auth.currentUser?.reload();
    }
    // Custom token already signed the rider in. Do not throw phone-mismatch
    // after the OTP was consumed — phoneNumber can lag on custom tokens.
    if (_auth.currentUser == null) {
      throw FirebaseAuthException(code: 'otp-complete-failed');
    }
  }

  /// True when the signed-in Auth user has completed phone OTP for [e164Phone].
  bool isPhoneVerifiedFor(String e164Phone) {
    final String? verified = _auth.currentUser?.phoneNumber?.trim();
    if (verified == null || verified.isEmpty) {
      return false;
    }
    return verified == e164Phone.trim();
  }

  Future<void> registerRider(RiderRegistrationForm form) async {
    final String e164 = normalizeSriLankaPhone('+94', form.phone);
    final User? current = _auth.currentUser;
    if (current == null) {
      throw FirebaseAuthException(code: 'phone-not-verified');
    }
    // Custom-token sign-in can leave phoneNumber empty briefly; only reject
    // when Auth already has a *different* number.
    if (isPhoneVerifiedFor(e164) == false &&
        (current.phoneNumber?.trim().isNotEmpty ?? false)) {
      throw FirebaseAuthException(code: 'phone-not-verified');
    }

    final User user = current;

    final RiderProfileDocument? existing = await fetchRiderProfile(user.uid);
    if (existing != null && existing.isRegistrationComplete) {
      throw FirebaseAuthException(code: 'already-exists');
    }

    await user.updateDisplayName(form.fullName.trim());

    // Ensure Storage sees a fresh auth token after phone OTP sign-in.
    await user.getIdToken(true);

    // Upload all photos concurrently — sequential uploads of 9 photos made
    // the submitting screen hang for a long time on mobile data.
    final List<RiderVehiclePhotoSide> vehicleSides =
        RiderVehiclePhotoSide.values;
    final List<String> urls = await Future.wait(<Future<String>>[
      _storage.uploadRiderProfilePhoto(
        riderId: user.uid,
        bytes: form.profilePhotoBytes!,
      ),
      _storage.uploadRiderLicensePhoto(
        riderId: user.uid,
        bytes: form.licensePhotoFrontBytes!,
        side: 'front',
      ),
      _storage.uploadRiderLicensePhoto(
        riderId: user.uid,
        bytes: form.licensePhotoBackBytes!,
        side: 'back',
      ),
      _storage.uploadRiderInsurancePhoto(
        riderId: user.uid,
        bytes: form.insurancePhotoBytes!,
      ),
      _storage.uploadRiderRevenueLicensePhoto(
        riderId: user.uid,
        bytes: form.revenueLicensePhotoBytes!,
      ),
      for (final RiderVehiclePhotoSide side in vehicleSides)
        _storage.uploadRiderVehiclePhoto(
          riderId: user.uid,
          bytes: form.vehiclePhotoBytesFor(side)!,
          side: side.firestoreKey,
        ),
    ]);
    final String profileUrl = urls[0];
    final String licenseFrontUrl = urls[1];
    final String licenseBackUrl = urls[2];
    final String insuranceUrl = urls[3];
    final String revenueLicenseUrl = urls[4];
    final Map<String, String> vehiclePhotoUrls = <String, String>{
      for (int i = 0; i < vehicleSides.length; i++)
        vehicleSides[i].firestoreKey: urls[5 + i],
    };
    final String vehicleUrl =
        vehiclePhotoUrls[RiderVehiclePhotoSide.front.firestoreKey]!;

    // Fresh ID token so Firestore rules can see phone_number / phoneVerified.
    await user.getIdToken(true);

    await _riders.doc(user.uid).set(<String, dynamic>{
      'uid': user.uid,
      'fullName': form.fullName.trim(),
      'phone': e164,
      'nicNumber': form.nicNumber.trim().toUpperCase(),
      'profilePhotoUrl': profileUrl,
      'licensePhotoUrl': licenseFrontUrl,
      'licensePhotoBackUrl': licenseBackUrl,
      'licenseExpiresAt': Timestamp.fromDate(
        DateTime(
          form.licenseExpiresAt!.year,
          form.licenseExpiresAt!.month,
          form.licenseExpiresAt!.day,
        ),
      ),
      'vehiclePhotoUrl': vehicleUrl,
      'vehiclePhotos': vehiclePhotoUrls,
      'insurancePhotoUrl': insuranceUrl,
      'insuranceExpiresAt': Timestamp.fromDate(
        DateTime(
          form.insuranceExpiresAt!.year,
          form.insuranceExpiresAt!.month,
          form.insuranceExpiresAt!.day,
        ),
      ),
      'revenueLicensePhotoUrl': revenueLicenseUrl,
      'revenueLicenseExpiresAt': Timestamp.fromDate(
        DateTime(
          form.revenueLicenseExpiresAt!.year,
          form.revenueLicenseExpiresAt!.month,
          form.revenueLicenseExpiresAt!.day,
        ),
      ),
      'vehicleType': form.vehicleType!.firestoreValue,
      'serviceTypes': form.serviceTypes
          .map((RiderServiceType t) => t.firestoreValue)
          .toList(),
      'vehicleNumber': form.vehicleNumber.trim().toUpperCase(),
      'city': form.city.trim(),
      'email': user.email?.trim() ?? '',
      'role': 'rider',
      'status': existing != null && existing.isApprovedToDrive
          ? existing.status
          : 'pending',
      'online': false,
      'registrationComplete': true,
      'phoneVerified': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> signOut() => _auth.signOut();

  static RiderAuthIssue mapAuthError(Object e) {
    RiderAuthIssue server(RiderAuthIssueCode fallback) {
      final String? msg = (e as FirebaseFunctionsException).message?.trim();
      return RiderAuthIssue(
        fallback,
        serverMessage: msg != null && msg.isNotEmpty ? msg : null,
      );
    }

    if (e is FirebaseFunctionsException) {
      switch (e.code) {
        case 'invalid-argument':
          return server(RiderAuthIssueCode.invalidPhone);
        case 'permission-denied':
          return const RiderAuthIssue(RiderAuthIssueCode.invalidOtp);
        case 'not-found':
          return server(RiderAuthIssueCode.notRegistered);
        case 'already-exists':
          return server(RiderAuthIssueCode.alreadyRegistered);
        case 'failed-precondition':
        case 'deadline-exceeded':
          return server(RiderAuthIssueCode.verificationExpired);
        case 'resource-exhausted':
          return server(RiderAuthIssueCode.tooManyAttempts);
        case 'unavailable':
          return server(RiderAuthIssueCode.smsSendFailed);
        default:
          return server(RiderAuthIssueCode.authFailed);
      }
    }
    if (e is FirebaseException && e.plugin == 'firebase_storage') {
      switch (e.code) {
        case 'unauthorized':
        case 'permission-denied':
          return const RiderAuthIssue(RiderAuthIssueCode.uploadDenied);
        case 'canceled':
          return const RiderAuthIssue(RiderAuthIssueCode.uploadCancelled);
        case 'retry-limit-exceeded':
          return const RiderAuthIssue(RiderAuthIssueCode.uploadTimeout);
        default:
          return const RiderAuthIssue(RiderAuthIssueCode.uploadFailed);
      }
    }
    if (e is FirebaseAuthException) {
      final RiderAuthIssueCode code = switch (e.code) {
        'invalid-phone-number' => RiderAuthIssueCode.invalidPhone,
        'invalid-verification-code' => RiderAuthIssueCode.invalidOtp,
        'invalid-verification-id' => RiderAuthIssueCode.verificationExpired,
        'phone-mismatch' => RiderAuthIssueCode.phoneMismatch,
        'too-many-requests' => RiderAuthIssueCode.tooManyAttempts,
        'phone-not-verified' => RiderAuthIssueCode.phoneNotVerified,
        'session-mismatch' => RiderAuthIssueCode.sessionMismatch,
        'timeout' => RiderAuthIssueCode.verificationTimeout,
        'invalid-custom-token' ||
        'custom-token-mismatch' => RiderAuthIssueCode.signInFailed,
        'operation-not-allowed' => RiderAuthIssueCode.signInUnavailable,
        'already-exists' => RiderAuthIssueCode.alreadyRegistered,
        'otp-start-failed' => RiderAuthIssueCode.otpStartFailed,
        'otp-complete-failed' => RiderAuthIssueCode.otpCompleteFailed,
        _ => RiderAuthIssueCode.authFailed,
      };
      return RiderAuthIssue(code);
    }
    if (e is FirebaseException && e.plugin == 'cloud_firestore') {
      return RiderAuthIssue(
        e.code == 'permission-denied'
            ? RiderAuthIssueCode.profileSaveDenied
            : RiderAuthIssueCode.profileSaveFailed,
      );
    }
    return const RiderAuthIssue(RiderAuthIssueCode.authFailed);
  }
}
