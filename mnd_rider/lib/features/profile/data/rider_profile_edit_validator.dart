import 'package:mnd_rider/features/auth/domain/rider_auth_issue.dart';
import 'package:mnd_rider/features/auth/data/rider_registration_validator.dart';
import 'package:mnd_rider/features/profile/domain/rider_profile_edit_form.dart';

class RiderProfileEditValidationResult {
  const RiderProfileEditValidationResult({
    this.fieldErrors = const <String, RiderAuthIssueCode>{},
  });

  final Map<String, RiderAuthIssueCode> fieldErrors;

  bool get isValid => fieldErrors.isEmpty;

  RiderAuthIssueCode? operator [](String key) => fieldErrors[key];
}

class RiderProfileEditValidator {
  const RiderProfileEditValidator();

  static final RegExp _nicPattern = RegExp(r'^(\d{9}[vVxX]|\d{12})$');

  RiderProfileEditValidationResult validate(RiderProfileEditForm form) {
    final Map<String, RiderAuthIssueCode> errors =
        <String, RiderAuthIssueCode>{};

    if (form.fullName.trim().length < 2) {
      errors['fullName'] = RiderAuthIssueCode.fullNameShort;
    }

    final RiderAuthIssueCode? phoneErr = const RiderRegistrationValidator()
        .validatePhoneLogin(form.phoneLocal);
    if (phoneErr != null) {
      errors['phone'] = phoneErr;
    }

    if (!_nicPattern.hasMatch(form.nicNumber.trim())) {
      errors['nicNumber'] = RiderAuthIssueCode.nicInvalid;
    }

    if (form.city.trim().length < 2) {
      errors['city'] = RiderAuthIssueCode.cityMissing;
    }

    if (form.vehicleNumber.trim().length < 3) {
      errors['vehicleNumber'] = RiderAuthIssueCode.vehicleNumberInvalid;
    }

    return RiderProfileEditValidationResult(fieldErrors: errors);
  }
}
