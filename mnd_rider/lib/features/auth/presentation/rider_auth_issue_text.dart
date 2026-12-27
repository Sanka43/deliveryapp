import 'package:mnd_rider/features/auth/domain/rider_auth_issue.dart';
import 'package:mnd_rider/features/auth/domain/rider_registration_form.dart';
import 'package:mnd_rider/l10n/gen/app_localizations.dart';

/// Localized text for auth/registration issue codes.
extension RiderAuthIssueText on AppLocalizations {
  String authIssue(RiderAuthIssue issue) =>
      issue.serverMessage ?? authIssueCode(issue.code);

  String authIssueCode(RiderAuthIssueCode code) => switch (code) {
    RiderAuthIssueCode.invalidPhone => authErrInvalidPhone,
    RiderAuthIssueCode.invalidOtp => authErrInvalidOtp,
    RiderAuthIssueCode.notRegistered => authErrNotRegistered,
    RiderAuthIssueCode.alreadyRegistered => authErrAlreadyRegistered,
    RiderAuthIssueCode.verificationExpired => authErrVerificationExpired,
    RiderAuthIssueCode.tooManyAttempts => authErrTooManyAttempts,
    RiderAuthIssueCode.smsSendFailed => authErrSmsSendFailed,
    RiderAuthIssueCode.authFailed => authErrAuthFailed,
    RiderAuthIssueCode.uploadDenied => authErrUploadDenied,
    RiderAuthIssueCode.uploadCancelled => authErrUploadCancelled,
    RiderAuthIssueCode.uploadTimeout => authErrUploadTimeout,
    RiderAuthIssueCode.uploadFailed => authErrUploadFailed,
    RiderAuthIssueCode.phoneMismatch => authErrPhoneMismatch,
    RiderAuthIssueCode.phoneNotVerified => authErrPhoneNotVerified,
    RiderAuthIssueCode.sessionMismatch => authErrSessionMismatch,
    RiderAuthIssueCode.verificationTimeout => authErrVerificationTimeout,
    RiderAuthIssueCode.signInFailed => authErrSignInFailed,
    RiderAuthIssueCode.signInUnavailable => authErrSignInUnavailable,
    RiderAuthIssueCode.profileSaveDenied => authErrProfileSaveDenied,
    RiderAuthIssueCode.profileSaveFailed => authErrProfileSaveFailed,
    RiderAuthIssueCode.otpStartFailed => authErrOtpStartFailed,
    RiderAuthIssueCode.otpCompleteFailed => authErrOtpCompleteFailed,
    RiderAuthIssueCode.registrationDetailsLost =>
      authErrRegistrationDetailsLost,
    RiderAuthIssueCode.fullNameShort => valFullNameShort,
    RiderAuthIssueCode.phoneInvalidRegister => valPhoneInvalidRegister,
    RiderAuthIssueCode.phoneInvalidLogin => valPhoneInvalidLogin,
    RiderAuthIssueCode.otpCodeInvalid => valOtpCodeInvalid,
    RiderAuthIssueCode.nicInvalid => valNicInvalid,
    RiderAuthIssueCode.vehicleTypeMissing => valVehicleTypeMissing,
    RiderAuthIssueCode.vehicleNumberInvalid => valVehicleNumberInvalid,
    RiderAuthIssueCode.cityMissing => valCityMissing,
    RiderAuthIssueCode.serviceTypesMissing => valServiceTypesMissing,
    RiderAuthIssueCode.profilePhotoMissing => valProfilePhotoMissing,
    RiderAuthIssueCode.licenseFrontMissing => valLicenseFrontMissing,
    RiderAuthIssueCode.licenseBackMissing => valLicenseBackMissing,
    RiderAuthIssueCode.vehiclePhotoFrontMissing => valVehiclePhotoFront,
    RiderAuthIssueCode.vehiclePhotoBackMissing => valVehiclePhotoBack,
    RiderAuthIssueCode.vehiclePhotoLeftMissing => valVehiclePhotoLeft,
    RiderAuthIssueCode.vehiclePhotoRightMissing => valVehiclePhotoRight,
    RiderAuthIssueCode.licenseExpiryMissing => valLicenseExpiryMissing,
    RiderAuthIssueCode.licenseExpired => valLicenseExpired,
    RiderAuthIssueCode.insurancePhotoMissing => valInsurancePhotoMissing,
    RiderAuthIssueCode.insuranceExpiryMissing => valInsuranceExpiryMissing,
    RiderAuthIssueCode.insuranceExpired => valInsuranceExpired,
    RiderAuthIssueCode.revenuePhotoMissing => valRevenuePhotoMissing,
    RiderAuthIssueCode.revenueExpiryMissing => valRevenueExpiryMissing,
    RiderAuthIssueCode.revenueExpired => valRevenueExpired,
  };

  String vehicleSideLabel(RiderVehiclePhotoSide side) => switch (side) {
    RiderVehiclePhotoSide.front => vehicleSideFront,
    RiderVehiclePhotoSide.back => vehicleSideBack,
    RiderVehiclePhotoSide.left => vehicleSideLeft,
    RiderVehiclePhotoSide.right => vehicleSideRight,
  };

  String vehicleSideHint(RiderVehiclePhotoSide side) => switch (side) {
    RiderVehiclePhotoSide.front => vehicleSideFrontHint,
    RiderVehiclePhotoSide.back => vehicleSideBackHint,
    RiderVehiclePhotoSide.left => vehicleSideLeftHint,
    RiderVehiclePhotoSide.right => vehicleSideRightHint,
  };
}
