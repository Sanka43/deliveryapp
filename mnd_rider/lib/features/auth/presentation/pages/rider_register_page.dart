import 'package:mnd_rider/features/auth/presentation/rider_auth_issue_text.dart';
import 'package:mnd_rider/features/auth/domain/rider_auth_issue.dart';
import 'package:mnd_rider/l10n/l10n.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/constants/route_paths.dart';
import 'package:mnd_rider/core/widgets/rider_snackbar.dart';
import 'package:mnd_rider/features/auth/data/rider_auth_repository.dart';
import 'package:mnd_rider/features/auth/data/rider_registration_validator.dart';
import 'package:mnd_rider/features/auth/domain/rider_registration_form.dart';
import 'package:mnd_rider/features/auth/domain/rider_service_type.dart';
import 'package:mnd_rider/features/auth/domain/rider_vehicle_type.dart';
import 'package:mnd_rider/features/auth/presentation/providers/rider_phone_auth_provider.dart';
import 'package:mnd_rider/features/auth/presentation/providers/rider_registration_provider.dart';
import 'package:mnd_rider/features/auth/presentation/widgets/rider_auth_chrome.dart';
import 'package:mnd_rider/features/auth/presentation/widgets/rider_auth_light_background.dart';
import 'package:mnd_rider/features/auth/presentation/widgets/rider_legal_policy_dialog.dart';
import 'package:mnd_rider/features/auth/presentation/widgets/rider_photo_picker_tile.dart';
import 'package:mnd_rider/features/auth/presentation/widgets/registration/rider_registration_progress_bar.dart';

/// 3-step registration wizard (Personal → Documents → Vehicle) — light
/// chrome matching [RiderPhoneLoginPage].
class RiderRegisterPage extends ConsumerStatefulWidget {
  const RiderRegisterPage({super.key});

  @override
  ConsumerState<RiderRegisterPage> createState() => _RiderRegisterPageState();
}

class _RiderRegisterPageState extends ConsumerState<RiderRegisterPage> {
  static const Color _ink = AppColors.textCharcoal;
  static const Color _bg = AppColors.canvas;
  static const Color _field = AppColors.canvas;
  static const Color _muted = AppColors.textMuted;
  static const Color _accent = AppColors.brandPrimary;
  static const Color _border = AppColors.borderLight;

  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _nic = TextEditingController();
  final TextEditingController _vehicleNumber = TextEditingController();
  final TextEditingController _city = TextEditingController();

  RiderVehicleType? _vehicleType;
  final Set<RiderServiceType> _serviceTypes = <RiderServiceType>{};
  Uint8List? _profilePhotoBytes;
  Uint8List? _licensePhotoFrontBytes;
  Uint8List? _licensePhotoBackBytes;
  final Map<RiderVehiclePhotoSide, Uint8List> _vehiclePhotos =
      <RiderVehiclePhotoSide, Uint8List>{};
  Uint8List? _insurancePhotoBytes;
  Uint8List? _revenueLicensePhotoBytes;
  DateTime? _licenseExpiresAt;
  DateTime? _insuranceExpiresAt;
  DateTime? _revenueLicenseExpiresAt;
  bool _sendingOtp = false;
  bool _termsAccepted = false;

  static const RiderRegistrationValidator _validator =
      RiderRegistrationValidator();

  static const int _stepCount = 3;
  static String _stepTitle(BuildContext context, int step) => switch (step) {
    0 => context.l10n.personalDetails,
    1 => context.l10n.documentsTitle,
    _ => context.l10n.vehicleAndLicenses,
  };

  int _currentStep = 0;
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    _restoreDraft();
    for (final TextEditingController controller in <TextEditingController>[
      _name,
      _phone,
      _nic,
      _vehicleNumber,
      _city,
    ]) {
      controller.addListener(_onFormChanged);
    }
  }

  void _restoreDraft() {
    final RiderRegistrationForm draft = ref.read(riderRegistrationFormProvider);
    _name.text = draft.fullName;
    _phone.text = draft.phone;
    _nic.text = draft.nicNumber;
    _vehicleNumber.text = draft.vehicleNumber;
    _city.text = draft.city;
    _serviceTypes
      ..clear()
      ..addAll(draft.serviceTypes);
    _vehicleType = draft.vehicleType;
    _profilePhotoBytes = draft.profilePhotoBytes;
    _licensePhotoFrontBytes = draft.licensePhotoFrontBytes;
    _licensePhotoBackBytes = draft.licensePhotoBackBytes;
    _licenseExpiresAt = draft.licenseExpiresAt;
    _insurancePhotoBytes = draft.insurancePhotoBytes;
    _revenueLicensePhotoBytes = draft.revenueLicensePhotoBytes;
    _insuranceExpiresAt = draft.insuranceExpiresAt;
    _revenueLicenseExpiresAt = draft.revenueLicenseExpiresAt;
    for (final RiderVehiclePhotoSide side in RiderVehiclePhotoSide.values) {
      final Uint8List? bytes = draft.vehiclePhotoBytesFor(side);
      if (bytes != null && bytes.isNotEmpty) {
        _vehiclePhotos[side] = bytes;
      }
    }
    if (draft.hasAllVehiclePhotos && draft.fullName.trim().isNotEmpty) {
      _termsAccepted = true;
    }
  }

  void _onFormChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  bool get _isFormComplete => _validator.validate(_buildForm()).isValid;

  bool _canSubmit(bool busy) => !busy && _termsAccepted && _isFormComplete;

  @override
  void dispose() {
    for (final TextEditingController controller in <TextEditingController>[
      _name,
      _phone,
      _nic,
      _vehicleNumber,
      _city,
    ]) {
      controller.removeListener(_onFormChanged);
    }
    _name.dispose();
    _phone.dispose();
    _nic.dispose();
    _vehicleNumber.dispose();
    _city.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _showSnack(String message) {
    showRiderSnackBar(context, message);
  }

  RiderRegistrationForm _buildForm() {
    return RiderRegistrationForm(
      fullName: _name.text,
      phone: _phone.text,
      nicNumber: _nic.text,
      serviceTypes: _serviceTypes,
      vehicleType: _vehicleType,
      vehicleNumber: _vehicleNumber.text,
      city: _city.text,
      profilePhotoBytes: _profilePhotoBytes,
      licensePhotoFrontBytes: _licensePhotoFrontBytes,
      licensePhotoBackBytes: _licensePhotoBackBytes,
      licenseExpiresAt: _licenseExpiresAt,
      vehiclePhotoFrontBytes: _vehiclePhotos[RiderVehiclePhotoSide.front],
      vehiclePhotoBackBytes: _vehiclePhotos[RiderVehiclePhotoSide.back],
      vehiclePhotoLeftBytes: _vehiclePhotos[RiderVehiclePhotoSide.left],
      vehiclePhotoRightBytes: _vehiclePhotos[RiderVehiclePhotoSide.right],
      insurancePhotoBytes: _insurancePhotoBytes,
      insuranceExpiresAt: _insuranceExpiresAt,
      revenueLicensePhotoBytes: _revenueLicensePhotoBytes,
      revenueLicenseExpiresAt: _revenueLicenseExpiresAt,
    );
  }

  void _syncForm() {
    ref.read(riderRegistrationFormProvider.notifier).update(_buildForm());
  }

  void _finishRegistration() {
    context.go(RoutePaths.registerSubmitting);
  }

  Future<void> _submit() async {
    if (!_termsAccepted) {
      _showSnack(context.l10n.agreeToTermsError);
      return;
    }
    _syncForm();
    if (!ref.read(riderRegistrationSubmitProvider.notifier).validateOnly()) {
      setState(() {});
      return;
    }

    final String e164 = normalizeSriLankaPhone(
      RiderPhoneAuthController.dialCode,
      _phone.text.trim(),
    );
    final RiderAuthRepository authRepo = ref.read(riderAuthRepositoryProvider);

    if (authRepo.isPhoneVerifiedFor(e164)) {
      _finishRegistration();
      return;
    }

    // Drop stale login/register OTP sessions so we always request a fresh code.
    ref.read(riderPhoneAuthProvider.notifier).clearSession();

    // Avoid Auth uid / phone mismatches during registration OTP.
    final User? currentUser = authRepo.currentUser;
    if (currentUser != null && !authRepo.isPhoneVerifiedFor(e164)) {
      try {
        await authRepo.signOut();
      } catch (_) {}
      if (!mounted) {
        return;
      }
    }

    setState(() => _sendingOtp = true);
    final String? verificationId = await ref
        .read(riderPhoneAuthProvider.notifier)
        .sendOtp(_phone.text.trim(), intent: 'register', force: true);
    if (!mounted) {
      return;
    }
    setState(() => _sendingOtp = false);

    if (verificationId == null || verificationId.isEmpty) {
      final RiderAuthIssue? err = ref.read(riderPhoneAuthProvider).error;
      _showSnack(
        err != null
            ? context.l10n.authIssue(err)
            : context.l10n.couldNotSendCode,
      );
      return;
    }

    _showSnack(context.l10n.codeSentTo(_formatPhoneForSnack(e164)));
    context.go(RoutePaths.otp);
  }

  String _formatPhoneForSnack(String e164) {
    final String digits = e164.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length >= 11 && digits.startsWith('94')) {
      final String local = digits.substring(2);
      if (local.length == 9) {
        return '+94 ${local.substring(0, 2)} ${local.substring(2, 5)} ${local.substring(5)}';
      }
    }
    return e164;
  }

  Future<void> _goToLogin() async {
    try {
      await ref.read(riderAuthRepositoryProvider).signOut();
    } catch (_) {}
    if (!mounted) {
      return;
    }
    context.go(RoutePaths.login);
  }

  /// Validates only the current step's fields (reusing the same field-error
  /// surfacing the full-form submit already uses) and advances if valid.
  void _goNext() {
    _syncForm();
    final bool valid = ref
        .read(riderRegistrationSubmitProvider.notifier)
        .validateStepOnly(_currentStep);
    if (!valid) {
      setState(() {});
      return;
    }
    if (_currentStep >= _stepCount - 1) {
      return;
    }
    setState(() => _currentStep += 1);
    _pageController.animateToPage(
      _currentStep,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
  }

  /// Steps 1-2 step back without losing data; step 0 exits to login.
  void _goBack() {
    if (_currentStep == 0) {
      _goToLogin();
      return;
    }
    setState(() => _currentStep -= 1);
    _pageController.animateToPage(
      _currentStep,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
  }

  String? _fieldError(String key) {
    final RiderAuthIssueCode? code = ref
        .read(riderRegistrationSubmitProvider)
        .fieldErrors[key];
    return code == null ? null : context.l10n.authIssueCode(code);
  }

  String _formatDate(DateTime? date) {
    if (date == null) {
      return context.l10n.selectExpiryDate;
    }
    return DateFormat('dd MMM yyyy').format(date);
  }

  Future<void> _pickExpiryDate({
    required DateTime? current,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final DateTime now = DateTime.now();
    final DateTime initial = current ?? now;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: now,
      lastDate: DateTime(now.year + 15),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.brandPrimary,
              onPrimary: AppColors.onBrand,
              surface: Colors.white,
              onSurface: _ink,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      onPicked(picked);
    }
  }

  Widget _gap([double h = 12]) => SizedBox(height: h);

  Widget _sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            color: _ink,
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: GoogleFonts.plusJakartaSans(
            color: _muted,
            fontSize: 13,
            height: 1.35,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String label) {
    return Text(
      label,
      style: GoogleFonts.plusJakartaSans(
        color: _ink,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _dateField({
    required String label,
    required DateTime? value,
    required String? errorText,
    required VoidCallback onTap,
  }) {
    final bool hasError = errorText != null && errorText.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _fieldLabel(label),
        const SizedBox(height: 8),
        Material(
          color: _field,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: hasError ? AppColors.errorRed : _border,
                ),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.event_rounded,
                    size: 20,
                    color: _muted.withValues(alpha: 0.85),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _formatDate(value),
                      style: GoogleFonts.plusJakartaSans(
                        color: value == null
                            ? AppColors.textMuted.withValues(alpha: 0.7)
                            : _ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: _muted.withValues(alpha: 0.6),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (hasError) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            errorText,
            style: GoogleFonts.plusJakartaSans(
              color: AppColors.errorRed,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPersonalSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _sectionTitle(
          context.l10n.personalDetails,
          context.l10n.namePhoneNicCity,
        ),
        const SizedBox(height: 16),
        _fieldLabel(context.l10n.fullNameLabel),
        const SizedBox(height: 8),
        TextFormField(
          controller: _name,
          textInputAction: TextInputAction.next,
          style: _fieldTextStyle(),
          cursorColor: _accent,
          decoration: _fieldDecoration(
            hint: context.l10n.yourFullName,
            errorText: _fieldError('fullName'),
          ),
        ),
        _gap(16),
        _fieldLabel(context.l10n.phoneNumberLabel),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _field,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _border),
              ),
              child: Text(
                '+94',
                style: GoogleFonts.plusJakartaSans(
                  color: _ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                style: _fieldTextStyle(letterSpacing: 0.4),
                cursorColor: _accent,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                decoration: _fieldDecoration(
                  hint: '7X XXX XXXX',
                  errorText: _fieldError('phone'),
                ),
              ),
            ),
          ],
        ),
        _gap(16),
        _fieldLabel(context.l10n.nicNumberLabel),
        const SizedBox(height: 8),
        TextFormField(
          controller: _nic,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.characters,
          style: _fieldTextStyle(),
          cursorColor: _accent,
          decoration: _fieldDecoration(
            hint: context.l10n.nicNumberLabel,
            errorText: _fieldError('nicNumber'),
          ),
        ),
        _gap(16),
        _fieldLabel(context.l10n.cityLabel),
        const SizedBox(height: 8),
        TextFormField(
          controller: _city,
          textInputAction: TextInputAction.next,
          style: _fieldTextStyle(),
          cursorColor: _accent,
          decoration: _fieldDecoration(
            hint: context.l10n.cityLabel,
            errorText: _fieldError('city'),
          ),
        ),
        _gap(16),
        _fieldLabel(context.l10n.whatWorkQuestion),
        if (_fieldError('serviceTypes') != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            _fieldError('serviceTypes')!,
            style: GoogleFonts.plusJakartaSans(
              color: AppColors.errorRed,
              fontSize: 12,
            ),
          ),
        ],
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 2.6,
          children: RiderServiceType.values.map((RiderServiceType type) {
            final bool selected = _serviceTypes.contains(type);
            return Material(
              color: selected ? _accent : _field,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                onTap: () => setState(() {
                  if (selected) {
                    _serviceTypes.remove(type);
                  } else {
                    _serviceTypes.add(type);
                  }
                }),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: selected ? _accent : _border),
                  ),
                  child: Text(
                    type.label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      color: _ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 4),
        Text(
          context.l10n.selectBothHint,
          style: GoogleFonts.plusJakartaSans(
            color: _muted,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _sectionTitle(
          context.l10n.documentsTitle,
          context.l10n.clearPhotosHelp,
        ),
        const SizedBox(height: 16),
        RiderPhotoPickerTile(
          label: context.l10n.profilePhotoLabel,
          hint: context.l10n.clearFacePhoto,
          bytes: _profilePhotoBytes,
          errorText: _fieldError('profilePhoto'),
          icon: Icons.person_outline,
          onPicked: (Uint8List data) =>
              setState(() => _profilePhotoBytes = data),
        ),
        _gap(14),
        RiderPhotoPickerTile(
          label: context.l10n.licenseFront,
          hint: context.l10n.frontOfLicense,
          bytes: _licensePhotoFrontBytes,
          errorText: _fieldError('licensePhotoFront'),
          icon: Icons.badge_outlined,
          onPicked: (Uint8List data) =>
              setState(() => _licensePhotoFrontBytes = data),
        ),
        _gap(14),
        RiderPhotoPickerTile(
          label: context.l10n.licenseBack,
          hint: context.l10n.backOfLicense,
          bytes: _licensePhotoBackBytes,
          errorText: _fieldError('licensePhotoBack'),
          icon: Icons.badge_outlined,
          onPicked: (Uint8List data) =>
              setState(() => _licensePhotoBackBytes = data),
        ),
      ],
    );
  }

  Widget _buildVehicleSection(bool busy) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _sectionTitle(
          context.l10n.vehicleAndLicenses,
          context.l10n.vehicleInsuranceRevenue,
        ),
        const SizedBox(height: 16),
        _fieldLabel(context.l10n.vehicleTypeLabel),
        if (_fieldError('vehicleType') != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            _fieldError('vehicleType')!,
            style: GoogleFonts.plusJakartaSans(
              color: AppColors.errorRed,
              fontSize: 12,
            ),
          ),
        ],
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 2.6,
          children: RiderVehicleType.values.map((RiderVehicleType type) {
            final bool selected = _vehicleType == type;
            return Material(
              color: selected ? _accent : _field,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                onTap: busy ? null : () => setState(() => _vehicleType = type),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: selected ? _accent : _border),
                  ),
                  child: Text(
                    type.label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      color: _ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        _gap(16),
        _fieldLabel(context.l10n.vehicleNumberLabel),
        const SizedBox(height: 8),
        TextFormField(
          controller: _vehicleNumber,
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.characters,
          style: _fieldTextStyle(),
          cursorColor: _accent,
          decoration: _fieldDecoration(
            hint: context.l10n.vehicleNumberLabel,
            errorText: _fieldError('vehicleNumber'),
          ),
        ),
        _gap(14),
        _fieldLabel(context.l10n.vehiclePhotos),
        const SizedBox(height: 4),
        Text(
          context.l10n.uploadFourViews,
          style: GoogleFonts.plusJakartaSans(
            color: _muted,
            fontSize: 13,
            height: 1.35,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 12),
        ...RiderVehiclePhotoSide.values.expand((RiderVehiclePhotoSide side) {
          return <Widget>[
            RiderPhotoPickerTile(
              label: context.l10n.vehicleSidePhoto(
                context.l10n.vehicleSideLabel(side),
              ),
              hint: context.l10n.vehicleSideHint(side),
              bytes: _vehiclePhotos[side],
              errorText: _fieldError(side.fieldErrorKey),
              icon: Icons.two_wheeler_rounded,
              onPicked: (Uint8List data) => setState(() {
                _vehiclePhotos[side] = data;
              }),
            ),
            _gap(14),
          ];
        }),
        _dateField(
          label: context.l10n.licenseExpiryDate,
          value: _licenseExpiresAt,
          errorText: _fieldError('licenseExpiresAt'),
          onTap: busy
              ? () {}
              : () => _pickExpiryDate(
                  current: _licenseExpiresAt,
                  onPicked: (DateTime d) =>
                      setState(() => _licenseExpiresAt = d),
                ),
        ),
        _gap(14),
        RiderPhotoPickerTile(
          label: context.l10n.insurancePhoto,
          hint: context.l10n.insuranceCertHint,
          bytes: _insurancePhotoBytes,
          errorText: _fieldError('insurancePhoto'),
          icon: Icons.health_and_safety_outlined,
          onPicked: (Uint8List data) =>
              setState(() => _insurancePhotoBytes = data),
        ),
        _gap(14),
        _dateField(
          label: context.l10n.insuranceExpiryDate,
          value: _insuranceExpiresAt,
          errorText: _fieldError('insuranceExpiresAt'),
          onTap: busy
              ? () {}
              : () => _pickExpiryDate(
                  current: _insuranceExpiresAt,
                  onPicked: (DateTime d) =>
                      setState(() => _insuranceExpiresAt = d),
                ),
        ),
        _gap(14),
        RiderPhotoPickerTile(
          label: context.l10n.revenueLicensePhoto,
          hint: context.l10n.revenueLicenseDocHint,
          bytes: _revenueLicensePhotoBytes,
          errorText: _fieldError('revenueLicensePhoto'),
          icon: Icons.description_outlined,
          onPicked: (Uint8List data) =>
              setState(() => _revenueLicensePhotoBytes = data),
        ),
        _gap(14),
        _dateField(
          label: context.l10n.revenueLicenseExpiryDate,
          value: _revenueLicenseExpiresAt,
          errorText: _fieldError('revenueLicenseExpiresAt'),
          onTap: busy
              ? () {}
              : () => _pickExpiryDate(
                  current: _revenueLicenseExpiresAt,
                  onPicked: (DateTime d) =>
                      setState(() => _revenueLicenseExpiresAt = d),
                ),
        ),
      ],
    );
  }

  Widget _buildTermsCheckbox(bool busy) {
    final TextStyle linkStyle = GoogleFonts.plusJakartaSans(
      fontSize: 13,
      height: 1.45,
      fontWeight: FontWeight.w700,
      color: _accent,
      decoration: TextDecoration.underline,
      decorationColor: _accent,
    );
    final TextStyle bodyStyle = GoogleFonts.plusJakartaSans(
      fontSize: 13,
      height: 1.45,
      fontWeight: FontWeight.w500,
      color: _muted,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          height: 24,
          width: 24,
          child: Checkbox(
            value: _termsAccepted,
            onChanged: busy
                ? null
                : (bool? value) =>
                      setState(() => _termsAccepted = value ?? false),
            activeColor: _accent,
            side: BorderSide(color: _muted.withValues(alpha: 0.5)),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(context.l10n.iAgreeToThe, style: bodyStyle),
              GestureDetector(
                onTap: busy
                    ? null
                    : () => showRiderLegalPolicyDialog(
                        context,
                        type: RiderLegalPolicyType.terms,
                      ),
                child: Text(context.l10n.termsOfService, style: linkStyle),
              ),
              Text(context.l10n.andConnector, style: bodyStyle),
              GestureDetector(
                onTap: busy
                    ? null
                    : () => showRiderLegalPolicyDialog(
                        context,
                        type: RiderLegalPolicyType.privacy,
                      ),
                child: Text(context.l10n.privacyPolicy, style: linkStyle),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final RiderRegistrationSubmitState submit = ref.watch(
      riderRegistrationSubmitProvider,
    );
    final bool busy = submit.isLoading || _sendingOtp;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: _bg,
        resizeToAvoidBottomInset: true,
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            const RiderAuthLightBackground(),
            SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, AppSpacing.lg, 0),
                    child: Row(
                      children: <Widget>[
                        IconButton(
                          onPressed: busy ? null : _goBack,
                          icon: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 18,
                            color: _ink.withValues(alpha: busy ? 0.35 : 0.9),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                _stepTitle(context, _currentStep),
                                style: GoogleFonts.plusJakartaSans(
                                  color: _ink,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0,
                                ),
                              ),
                              Text(
                                context.l10n.stepOfTotal(
                                  '${_currentStep + 1}',
                                  '$_stepCount',
                                ),
                                style: GoogleFonts.plusJakartaSans(
                                  color: _muted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      12,
                      AppSpacing.lg,
                      0,
                    ),
                    child: RiderRegistrationProgressBar(
                      currentStep: _currentStep,
                      stepCount: _stepCount,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: Container(
                      padding: EdgeInsets.only(
                        top: 16,
                        bottom: MediaQuery.paddingOf(context).bottom,
                      ),
                      decoration: riderAuthSheetDecoration(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Expanded(
                            child: PageView(
                              controller: _pageController,
                              physics: const NeverScrollableScrollPhysics(),
                              children: <Widget>[
                                _buildStepScroll(_buildPersonalSection()),
                                _buildStepScroll(_buildDocumentsSection()),
                                _buildStepScroll(
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: <Widget>[
                                      _buildVehicleSection(busy),
                                      if (submit.error != null) ...<Widget>[
                                        const SizedBox(height: AppSpacing.md),
                                        Text(
                                          context.l10n.authIssue(submit.error!),
                                          style: GoogleFonts.plusJakartaSans(
                                            color: AppColors.errorRed,
                                            fontSize: 13,
                                            height: 1.35,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 28),
                                      _buildTermsCheckbox(busy),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.lg,
                              12,
                              AppSpacing.lg,
                              16,
                            ),
                            child: _currentStep < _stepCount - 1
                                ? SizedBox(
                                    height: AppSpacing.ctaHeight,
                                    width: double.infinity,
                                    child: FilledButton(
                                      onPressed: busy ? null : _goNext,
                                      style: riderAuthButtonStyle(),
                                      child: Text(
                                        context.l10n.nextButton,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                  )
                                : SizedBox(
                                    height: AppSpacing.ctaHeight,
                                    width: double.infinity,
                                    child: FilledButton(
                                      onPressed: _canSubmit(busy)
                                          ? _submit
                                          : null,
                                      style: riderAuthButtonStyle(),
                                      child: busy
                                          ? const SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.2,
                                                color: _ink,
                                              ),
                                            )
                                          : Text(
                                              context
                                                  .l10n
                                                  .verifyPhoneAndRegister,
                                              style:
                                                  GoogleFonts.plusJakartaSans(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 16,
                                                  ),
                                            ),
                                    ),
                                  ),
                          ),
                          if (_currentStep == 0)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: TextButton(
                                onPressed: busy ? null : _goToLogin,
                                style: TextButton.styleFrom(
                                  foregroundColor: _accent,
                                  disabledForegroundColor: _muted.withValues(
                                    alpha: 0.4,
                                  ),
                                ),
                                child: Text.rich(
                                  TextSpan(
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: _muted,
                                    ),
                                    children: <InlineSpan>[
                                      TextSpan(
                                        text: context.l10n.alreadyRegistered,
                                      ),
                                      TextSpan(
                                        text: context.l10n.signInLink,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w700,
                                          color: _accent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepScroll(Widget child) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 8, AppSpacing.lg, 24),
      child: child,
    );
  }
}

OutlineInputBorder _fieldBorder({Color? color}) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(18),
  borderSide: BorderSide(color: color ?? AppColors.borderLight),
);

InputDecoration _fieldDecoration({required String hint, String? errorText}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.plusJakartaSans(
      color: AppColors.textMuted.withValues(alpha: 0.7),
      fontWeight: FontWeight.w400,
      fontSize: 15,
    ),
    errorText: errorText,
    filled: true,
    fillColor: AppColors.canvas,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: _fieldBorder(),
    enabledBorder: _fieldBorder(),
    focusedBorder: _fieldBorder(color: AppColors.brandPrimary),
    errorBorder: _fieldBorder(color: AppColors.errorRed),
    focusedErrorBorder: _fieldBorder(color: AppColors.errorRed),
    errorStyle: GoogleFonts.plusJakartaSans(
      color: AppColors.errorRed,
      fontSize: 12,
    ),
  );
}

TextStyle _fieldTextStyle({double letterSpacing = 0}) =>
    GoogleFonts.plusJakartaSans(
      color: AppColors.textCharcoal,
      fontSize: 15,
      fontWeight: FontWeight.w600,
      letterSpacing: letterSpacing,
    );
