/// Auth, OTP and registration problems as codes; the UI turns them into
/// localized text (see `presentation/rider_auth_issue_text.dart`).
enum RiderAuthIssueCode {
  invalidPhone,
  invalidOtp,
  notRegistered,
  alreadyRegistered,
  verificationExpired,
  tooManyAttempts,
  smsSendFailed,
  authFailed,
  uploadDenied,
  uploadCancelled,
  uploadTimeout,
  uploadFailed,
  phoneMismatch,
  phoneNotVerified,
  sessionMismatch,
  verificationTimeout,
  signInFailed,
  signInUnavailable,
  profileSaveDenied,
  profileSaveFailed,
  otpStartFailed,
  otpCompleteFailed,
  registrationDetailsLost,
  // Field validation.
  fullNameShort,
  phoneInvalidRegister,
  phoneInvalidLogin,
  otpCodeInvalid,
  nicInvalid,
  vehicleTypeMissing,
  vehicleNumberInvalid,
  cityMissing,
  serviceTypesMissing,
  profilePhotoMissing,
  licenseFrontMissing,
  licenseBackMissing,
  vehiclePhotoFrontMissing,
  vehiclePhotoBackMissing,
  vehiclePhotoLeftMissing,
  vehiclePhotoRightMissing,
  licenseExpiryMissing,
  licenseExpired,
  insurancePhotoMissing,
  insuranceExpiryMissing,
  insuranceExpired,
  revenuePhotoMissing,
  revenueExpiryMissing,
  revenueExpired,
}

class RiderAuthIssue {
  const RiderAuthIssue(this.code, {this.serverMessage});

  final RiderAuthIssueCode code;

  /// Message sent by our own Cloud Function, shown as-is when present.
  final String? serverMessage;

  bool get isNotRegistered =>
      code == RiderAuthIssueCode.notRegistered ||
      (serverMessage?.toLowerCase().contains('not registered') ?? false);

  @override
  bool operator ==(Object other) =>
      other is RiderAuthIssue &&
      other.code == code &&
      other.serverMessage == serverMessage;

  @override
  int get hashCode => Object.hash(code, serverMessage);

  @override
  String toString() => 'RiderAuthIssue($code, $serverMessage)';
}
