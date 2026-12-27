import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_rider/features/auth/domain/rider_auth_issue.dart';
import 'package:mnd_rider/app/providers/rider_auth_state_provider.dart';
import 'package:mnd_rider/features/auth/data/rider_auth_repository.dart';
import 'package:mnd_rider/features/auth/data/rider_registration_validator.dart';
import 'package:mnd_rider/features/auth/domain/rider_profile_document.dart';
import 'package:mnd_rider/features/auth/domain/rider_registration_form.dart';

final StreamProvider<RiderProfileDocument?> riderAuthProfileProvider =
    StreamProvider<RiderProfileDocument?>((Ref ref) {
      final String? uid = ref.watch(riderAuthStateProvider).valueOrNull?.uid;
      if (uid == null) {
        return Stream<RiderProfileDocument?>.value(null);
      }
      return ref.watch(riderAuthRepositoryProvider).watchRiderProfile(uid);
    });

final Provider<AsyncValue<bool>> riderHasCompleteProfileProvider =
    Provider<AsyncValue<bool>>((Ref ref) {
      return ref
          .watch(riderAuthProfileProvider)
          .whenData(
            (RiderProfileDocument? doc) => doc?.isRegistrationComplete ?? false,
          );
    });

class RiderRegistrationSubmitState {
  const RiderRegistrationSubmitState({
    this.isLoading = false,
    this.error,
    this.fieldErrors = const <String, RiderAuthIssueCode>{},
  });

  final bool isLoading;
  final RiderAuthIssue? error;
  final Map<String, RiderAuthIssueCode> fieldErrors;

  RiderRegistrationSubmitState copyWith({
    bool? isLoading,
    RiderAuthIssue? error,
    Map<String, RiderAuthIssueCode>? fieldErrors,
    bool clearError = false,
  }) {
    return RiderRegistrationSubmitState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      fieldErrors: fieldErrors ?? this.fieldErrors,
    );
  }
}

final StateNotifierProvider<
  RiderRegistrationFormNotifier,
  RiderRegistrationForm
>
riderRegistrationFormProvider =
    StateNotifierProvider<RiderRegistrationFormNotifier, RiderRegistrationForm>(
      (Ref ref) => RiderRegistrationFormNotifier(),
    );

class RiderRegistrationFormNotifier
    extends StateNotifier<RiderRegistrationForm> {
  RiderRegistrationFormNotifier() : super(const RiderRegistrationForm());

  void update(RiderRegistrationForm form) => state = form;

  /// Clears in-memory form data after a successful submit.
  void clearSensitive() {
    state = const RiderRegistrationForm();
  }
}

final StateNotifierProvider<
  RiderRegistrationController,
  RiderRegistrationSubmitState
>
riderRegistrationSubmitProvider =
    StateNotifierProvider<
      RiderRegistrationController,
      RiderRegistrationSubmitState
    >((Ref ref) => RiderRegistrationController(ref));

class RiderRegistrationController
    extends StateNotifier<RiderRegistrationSubmitState> {
  RiderRegistrationController(this._ref)
    : super(const RiderRegistrationSubmitState());

  final Ref _ref;
  final RiderRegistrationValidator _validator =
      const RiderRegistrationValidator();

  RiderAuthIssue _mapSubmitError(Object e) {
    return RiderAuthRepository.mapAuthError(e);
  }

  /// Validates the held form and surfaces field errors without writing Auth/Firestore.
  bool validateOnly() {
    final RiderRegistrationForm form = _ref.read(riderRegistrationFormProvider);
    final RiderRegistrationValidationResult result = _validator.validate(form);
    if (!result.isValid) {
      state = state.copyWith(fieldErrors: result.fieldErrors, clearError: true);
      return false;
    }
    state = state.copyWith(
      fieldErrors: <String, RiderAuthIssueCode>{},
      clearError: true,
    );
    return true;
  }

  /// Validates a single wizard step (0–2) and surfaces only those field errors.
  bool validateStepOnly(int step) {
    final RiderRegistrationForm form = _ref.read(riderRegistrationFormProvider);
    final RiderRegistrationValidationResult result = _validator.validateStep(
      form,
      step,
    );
    if (!result.isValid) {
      state = state.copyWith(fieldErrors: result.fieldErrors, clearError: true);
      return false;
    }
    state = state.copyWith(
      fieldErrors: <String, RiderAuthIssueCode>{},
      clearError: true,
    );
    return true;
  }

  Future<bool> submit() async {
    if (_ref.read(riderRegistrationFormProvider).isBlank) {
      // The app process was very likely killed and restarted (e.g. the
      // rider switched away to read the OTP SMS) between filling the form
      // and this final submit, wiping the in-memory draft. OTP verification
      // itself doesn't depend on this draft, so it can still succeed while
      // leaving nothing to actually register — surface that plainly instead
      // of a generic "check your details" message.
      state = state.copyWith(
        error: const RiderAuthIssue(RiderAuthIssueCode.registrationDetailsLost),
        fieldErrors: const <String, RiderAuthIssueCode>{},
      );
      return false;
    }
    if (!validateOnly()) {
      return false;
    }

    state = state.copyWith(
      isLoading: true,
      clearError: true,
      fieldErrors: <String, RiderAuthIssueCode>{},
    );
    try {
      final RiderRegistrationForm form = _ref.read(
        riderRegistrationFormProvider,
      );
      await _ref.read(riderAuthRepositoryProvider).registerRider(form);
      _ref.read(riderRegistrationFormProvider.notifier).clearSensitive();
      state = state.copyWith(isLoading: false, clearError: true);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _mapSubmitError(e));
      return false;
    }
  }
}
