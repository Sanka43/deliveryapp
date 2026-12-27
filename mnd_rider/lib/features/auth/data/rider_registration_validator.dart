import 'dart:typed_data';

import 'package:mnd_rider/features/auth/domain/rider_auth_issue.dart';
import 'package:mnd_rider/features/auth/domain/rider_registration_form.dart';

class RiderRegistrationValidationResult {
  const RiderRegistrationValidationResult({
    this.fieldErrors = const <String, RiderAuthIssueCode>{},
  });

  final Map<String, RiderAuthIssueCode> fieldErrors;

  bool get isValid => fieldErrors.isEmpty;

  RiderAuthIssueCode? operator [](String key) => fieldErrors[key];
}

class RiderRegistrationValidator {
  const RiderRegistrationValidator();

  static final RegExp _nicPattern = RegExp(r'^(\d{9}[vVxX]|\d{12})$');

  /// Sri Lanka mobile: 9 digits starting with 7 (771234567) or leading 0 (0771234567).
  static final RegExp _phoneLocalPattern = RegExp(r'^(0)?7[0-9]{8}$');

  static const List<Set<String>> stepFieldKeys = <Set<String>>[
    <String>{'fullName', 'phone', 'nicNumber', 'city', 'serviceTypes'},
    <String>{'profilePhoto', 'licensePhotoFront', 'licensePhotoBack'},
    <String>{
      'vehicleType',
      'vehicleNumber',
      'vehiclePhoto_front',
      'vehiclePhoto_back',
      'vehiclePhoto_left',
      'vehiclePhoto_right',
      'licenseExpiresAt',
      'insurancePhoto',
      'insuranceExpiresAt',
      'revenueLicensePhoto',
      'revenueLicenseExpiresAt',
    },
  ];

  RiderRegistrationValidationResult validate(RiderRegistrationForm form) {
    return RiderRegistrationValidationResult(fieldErrors: _collectErrors(form));
  }

  /// Validates only fields for the given wizard step (0–2).
  RiderRegistrationValidationResult validateStep(
    RiderRegistrationForm form,
    int step,
  ) {
    final Set<String> keys = step >= 0 && step < stepFieldKeys.length
        ? stepFieldKeys[step]
        : <String>{};
    final Map<String, RiderAuthIssueCode> all = _collectErrors(form);
    final Map<String, RiderAuthIssueCode> filtered =
        <String, RiderAuthIssueCode>{
          for (final MapEntry<String, RiderAuthIssueCode> e in all.entries)
            if (keys.contains(e.key)) e.key: e.value,
        };
    return RiderRegistrationValidationResult(fieldErrors: filtered);
  }

  Map<String, RiderAuthIssueCode> _collectErrors(RiderRegistrationForm form) {
    final Map<String, RiderAuthIssueCode> errors =
        <String, RiderAuthIssueCode>{};

    if (form.fullName.trim().length < 2) {
      errors['fullName'] = RiderAuthIssueCode.fullNameShort;
    }

    if (!_phoneLocalPattern.hasMatch(form.phone.trim())) {
      errors['phone'] = RiderAuthIssueCode.phoneInvalidRegister;
    }

    if (!_nicPattern.hasMatch(form.nicNumber.trim())) {
      errors['nicNumber'] = RiderAuthIssueCode.nicInvalid;
    }

    if (form.vehicleType == null) {
      errors['vehicleType'] = RiderAuthIssueCode.vehicleTypeMissing;
    }

    if (form.vehicleNumber.trim().length < 3) {
      errors['vehicleNumber'] = RiderAuthIssueCode.vehicleNumberInvalid;
    }

    if (form.city.trim().length < 2) {
      errors['city'] = RiderAuthIssueCode.cityMissing;
    }

    if (form.serviceTypes.isEmpty) {
      errors['serviceTypes'] = RiderAuthIssueCode.serviceTypesMissing;
    }

    if (form.profilePhotoBytes == null || form.profilePhotoBytes!.isEmpty) {
      errors['profilePhoto'] = RiderAuthIssueCode.profilePhotoMissing;
    }

    if (form.licensePhotoFrontBytes == null ||
        form.licensePhotoFrontBytes!.isEmpty) {
      errors['licensePhotoFront'] = RiderAuthIssueCode.licenseFrontMissing;
    }

    if (form.licensePhotoBackBytes == null ||
        form.licensePhotoBackBytes!.isEmpty) {
      errors['licensePhotoBack'] = RiderAuthIssueCode.licenseBackMissing;
    }

    for (final RiderVehiclePhotoSide side in RiderVehiclePhotoSide.values) {
      final Uint8List? bytes = form.vehiclePhotoBytesFor(side);
      if (bytes == null || bytes.isEmpty) {
        errors[side.fieldErrorKey] = side.missingPhotoIssue;
      }
    }

    if (form.licenseExpiresAt == null) {
      errors['licenseExpiresAt'] = RiderAuthIssueCode.licenseExpiryMissing;
    } else if (!_isFutureOrToday(form.licenseExpiresAt!)) {
      errors['licenseExpiresAt'] = RiderAuthIssueCode.licenseExpired;
    }

    if (form.insurancePhotoBytes == null || form.insurancePhotoBytes!.isEmpty) {
      errors['insurancePhoto'] = RiderAuthIssueCode.insurancePhotoMissing;
    }

    if (form.insuranceExpiresAt == null) {
      errors['insuranceExpiresAt'] = RiderAuthIssueCode.insuranceExpiryMissing;
    } else if (!_isFutureOrToday(form.insuranceExpiresAt!)) {
      errors['insuranceExpiresAt'] = RiderAuthIssueCode.insuranceExpired;
    }

    if (form.revenueLicensePhotoBytes == null ||
        form.revenueLicensePhotoBytes!.isEmpty) {
      errors['revenueLicensePhoto'] = RiderAuthIssueCode.revenuePhotoMissing;
    }

    if (form.revenueLicenseExpiresAt == null) {
      errors['revenueLicenseExpiresAt'] =
          RiderAuthIssueCode.revenueExpiryMissing;
    } else if (!_isFutureOrToday(form.revenueLicenseExpiresAt!)) {
      errors['revenueLicenseExpiresAt'] = RiderAuthIssueCode.revenueExpired;
    }

    return errors;
  }

  bool _isFutureOrToday(DateTime date) {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime day = DateTime(date.year, date.month, date.day);
    return !day.isBefore(today);
  }

  RiderAuthIssueCode? validatePhoneLogin(String localDigits) {
    if (!_phoneLocalPattern.hasMatch(localDigits.trim())) {
      return RiderAuthIssueCode.phoneInvalidLogin;
    }
    return null;
  }

  RiderAuthIssueCode? validateOtp(String code) {
    final String trimmed = code.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(trimmed)) {
      return RiderAuthIssueCode.otpCodeInvalid;
    }
    return null;
  }
}

/// Normalizes local input to 9 digits (strips leading 0 and +94 prefixes).
String normalizeLocalSriLankaDigits(String raw) {
  String digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('94') && digits.length >= 11) {
    digits = digits.substring(digits.length - 9);
  }
  if (digits.length == 10 && digits.startsWith('0')) {
    digits = digits.substring(1);
  }
  return digits;
}

String normalizeSriLankaPhone(String dialCode, String localDigits) {
  final String local = normalizeLocalSriLankaDigits(localDigits);
  final String code = dialCode.startsWith('+') ? dialCode : '+$dialCode';
  return '$code$local';
}
