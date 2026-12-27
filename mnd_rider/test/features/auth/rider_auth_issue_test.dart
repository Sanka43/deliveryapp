import 'dart:ui';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mnd_rider/features/auth/data/rider_auth_repository.dart';
import 'package:mnd_rider/features/auth/data/rider_registration_validator.dart';
import 'package:mnd_rider/features/auth/domain/rider_auth_issue.dart';
import 'package:mnd_rider/features/auth/domain/rider_registration_form.dart';
import 'package:mnd_rider/features/auth/presentation/rider_auth_issue_text.dart';
import 'package:mnd_rider/l10n/gen/app_localizations.dart';

void main() {
  final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
  final AppLocalizations si = lookupAppLocalizations(const Locale('si'));

  test('auth exceptions map to codes, text comes from the locale', () {
    final RiderAuthIssue issue = RiderAuthRepository.mapAuthError(
      FirebaseAuthException(code: 'invalid-verification-code'),
    );
    expect(issue.code, RiderAuthIssueCode.invalidOtp);
    expect(en.authIssue(issue), 'Invalid or expired OTP. Try again.');
    expect(si.authIssue(issue), isNot(en.authIssue(issue)));
  });

  test('server message from our function is kept', () {
    final RiderAuthIssue issue = RiderAuthRepository.mapAuthError(
      FirebaseFunctionsException(
        code: 'not-found',
        message: 'Number not registered',
      ),
    );
    expect(issue.isNotRegistered, isTrue);
    expect(en.authIssue(issue), 'Number not registered');
  });

  test('validators return codes', () {
    const RiderRegistrationValidator v = RiderRegistrationValidator();
    expect(v.validateOtp('12'), RiderAuthIssueCode.otpCodeInvalid);
    expect(v.validateOtp('123456'), isNull);
    expect(v.validatePhoneLogin('12'), RiderAuthIssueCode.phoneInvalidLogin);
    final RiderRegistrationValidationResult r = v.validate(
      const RiderRegistrationForm(),
    );
    expect(
      r[RiderVehiclePhotoSide.left.fieldErrorKey],
      RiderAuthIssueCode.vehiclePhotoLeftMissing,
    );
    expect(
      en.authIssueCode(RiderAuthIssueCode.vehiclePhotoLeftMissing),
      'Add a left side photo.',
    );
  });
}
