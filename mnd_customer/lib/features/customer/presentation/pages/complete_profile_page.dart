import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/constants/app_routes.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/core/services/analytics_service.dart';
import 'package:mnd_delivery_app/core/utils/profile_validation.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_snackbar.dart';
import 'package:mnd_delivery_app/features/auth/presentation/providers/guest_browsing_provider.dart';
import 'package:mnd_delivery_app/features/auth/presentation/providers/phone_auth_controller.dart';
import 'package:mnd_delivery_app/features/customer/domain/entities/customer_profile.dart';
import 'package:mnd_delivery_app/features/customer/domain/profile_update_result.dart';
import 'package:mnd_delivery_app/features/customer/presentation/providers/customer_profile_provider.dart';
import 'package:mnd_delivery_app/features/referral/data/referral_repository.dart';
import 'package:mnd_delivery_app/features/referral/presentation/providers/referral_repository_provider.dart';
import 'package:mnd_delivery_app/l10n/generated/app_localizations.dart';

/// Mandatory first-login step: name is required, email optional.
/// Redesigned to match the reference design mockup.
class CompleteProfilePage extends ConsumerStatefulWidget {
  const CompleteProfilePage({super.key});

  @override
  ConsumerState<CompleteProfilePage> createState() =>
      _CompleteProfilePageState();
}

class _CompleteProfilePageState extends ConsumerState<CompleteProfilePage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _referralController = TextEditingController();
  String? _referralError;
  bool _saving = false;
  bool _loggingOut = false;
  bool _prefilled = false;

  bool get _busy => _saving || _loggingOut;

  @override
  void initState() {
    super.initState();
    // Prefill outside build: the profile stream may emit after first frame.
    ref.listenManual<AsyncValue<CustomerProfile?>>(
      customerProfileStreamProvider,
      (_, AsyncValue<CustomerProfile?> next) => _prefillOnce(next.valueOrNull),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _referralController.dispose();
    super.dispose();
  }

  /// Keep an email saved earlier (e.g. before a name was set). Only fills
  /// fields the user hasn't typed into, since the profile can load late.
  void _prefillOnce(CustomerProfile? profile) {
    if (_prefilled || profile == null) {
      return;
    }
    _prefilled = true;
    if (profile.hasRealName && _nameController.text.trim().isEmpty) {
      _nameController.text = profile.name;
    }
    final String? email = profile.email;
    if (email != null && _emailController.text.trim().isEmpty) {
      _emailController.text = email;
    }
  }

  String? _validateName(String? v, AppLocalizations l10n) {
    switch (validateProfileName(v)) {
      case ProfileNameError.empty:
        return l10n.completeProfileNameRequired;
      case ProfileNameError.tooShort:
        return l10n.completeProfileNameTooShort;
      case ProfileNameError.tooLong:
        return l10n.completeProfileNameTooLong;
      case ProfileNameError.placeholder:
        return l10n.completeProfileNameInvalid;
      case null:
        return null;
    }
  }

  String? _validateEmail(String? v, AppLocalizations l10n) {
    return isValidOptionalEmail(v) ? null : l10n.completeProfileEmailInvalid;
  }

  Future<void> _onContinue() async {
    if (_busy) {
      return;
    }
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _saving = true;
      _referralError = null;
    });

    final String referralCode = _referralController.text.trim();
    if (referralCode.isNotEmpty) {
      final ReferralRedemptionResult refResult =
          await ref.read(referralRepositoryProvider).redeem(referralCode);
      if (!mounted) {
        return;
      }
      if (!refResult.isSuccess) {
        setState(() {
          _saving = false;
          _referralError = refResult.errorMessage ?? 'Invalid referral code';
        });
        return;
      }
      unawaited(AnalyticsService.logReferralCodeRedeemed());
    }

    final ProfileUpdateResult result =
        await ref.read(customerProfileRepositoryProvider).updateProfile(
              displayName: _nameController.text,
              email: _emailController.text,
            );
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    if (!result.success) {
      showMndSnackBar(
        context,
        AppLocalizations.of(context).completeProfileSaveFailed,
        variant: MndSnackBarVariant.error,
      );
      return;
    }
    final String? pending = ref.read(postAuthRedirectProvider);
    ref.read(postAuthRedirectProvider.notifier).state = null;
    context.go(
      pending != null && pending.isNotEmpty ? pending : AppRoutes.customer,
    );
  }

  Future<void> _onLogout() async {
    if (_busy) {
      return;
    }
    setState(() => _loggingOut = true);
    ref.read(postAuthRedirectProvider.notifier).state = null;
    await ref.read(phoneAuthControllerProvider.notifier).signOut();
    if (!mounted) {
      return;
    }
    setState(() => _loggingOut = false);
    context.go(AppRoutes.login);
  }

  String _formatPhoneNumber(String raw) {
    if (raw.isEmpty) {
      return '—';
    }
    String digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('94')) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    if (digits.length >= 9) {
      return '${digits.substring(0, 2)} ${digits.substring(2, 5)} ${digits.substring(5)}';
    }
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final CustomerProfile? profile =
        ref.watch(customerProfileStreamProvider).valueOrNull;
    final String phone = profile?.phone ?? '';
    final String formattedPhone = _formatPhoneNumber(phone);
    final bool alreadyReferred = profile?.referredBy != null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop && !_busy) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFFFFBF0),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xl,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Form(
                  key: _formKey,
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        // ── Title & Hand Wave Icon ──
                        Row(
                          children: <Widget>[
                            Text(
                              l10n.completeProfileTitle,
                              style: const TextStyle(
                                color: Color(0xFF2E0A00),
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.all(5),
                              decoration: const BoxDecoration(
                                color: Color(0xFFFFF6D6),
                                shape: BoxShape.circle,
                              ),
                              child: const Text(
                                '👋',
                                style: TextStyle(fontSize: 16),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Just a few quick details to set up your deliveries and personalized island concierge.',
                          style: TextStyle(
                            color: Color(0xFF7A6A63),
                            fontSize: 13.5,
                            height: 1.4,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        // ── Full Name Field ──
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: const <Widget>[
                            Text(
                              'Full Name',
                              style: TextStyle(
                                color: Color(0xFF2E0A00),
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            Text(
                              'Required',
                              style: TextStyle(
                                color: Color(0xFF7A6A63),
                                fontWeight: FontWeight.w500,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          autofillHints: const <String>[AutofillHints.name],
                          enabled: !_busy,
                          style: const TextStyle(
                            color: Color(0xFF2E0A00),
                            fontWeight: FontWeight.w500,
                            fontSize: 14.5,
                          ),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 15,
                            ),
                            prefixIcon: const Icon(
                              Icons.person_outline_rounded,
                              color: Color(0xFF7A6A63),
                              size: 20,
                            ),
                            hintText: 'e.g. Kasun Perera',
                            hintStyle: const TextStyle(
                              color: Color(0xFFA89A93),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w400,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide:
                                  const BorderSide(color: Color(0xFFEADFC8)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide:
                                  const BorderSide(color: Color(0xFFEADFC8)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.brandPrimary,
                                width: 1.6,
                              ),
                            ),
                            errorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.error,
                                width: 1.2,
                              ),
                            ),
                            focusedErrorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.error,
                                width: 1.6,
                              ),
                            ),
                          ),
                          validator: (String? v) => _validateName(v, l10n),
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // ── Email Address Field ──
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: const <Widget>[
                            Text(
                              'Email Address',
                              style: TextStyle(
                                color: Color(0xFF2E0A00),
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            Text(
                              'For digital receipts',
                              style: TextStyle(
                                color: Color(0xFF7A6A63),
                                fontWeight: FontWeight.w500,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const <String>[AutofillHints.email],
                          enabled: !_busy,
                          style: const TextStyle(
                            color: Color(0xFF2E0A00),
                            fontWeight: FontWeight.w500,
                            fontSize: 14.5,
                          ),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 15,
                            ),
                            prefixIcon: const Icon(
                              Icons.mail_outline_rounded,
                              color: Color(0xFF7A6A63),
                              size: 20,
                            ),
                            hintText: 'example@gmail.com',
                            hintStyle: const TextStyle(
                              color: Color(0xFFA89A93),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w400,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide:
                                  const BorderSide(color: Color(0xFFEADFC8)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide:
                                  const BorderSide(color: Color(0xFFEADFC8)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.brandPrimary,
                                width: 1.6,
                              ),
                            ),
                            errorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.error,
                                width: 1.2,
                              ),
                            ),
                            focusedErrorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.error,
                                width: 1.6,
                              ),
                            ),
                          ),
                          validator: (String? v) => _validateEmail(v, l10n),
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // ── Phone Number Field (Verified & Locked) ──
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            const Text(
                              'Phone Number',
                              style: TextStyle(
                                color: Color(0xFF2E0A00),
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF6D6),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: const <Widget>[
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 13,
                                    color: Color(0xFFFF8A00),
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Verified',
                                    style: TextStyle(
                                      color: Color(0xFFFF8A00),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 52,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFEADFC8)),
                            boxShadow: const <BoxShadow>[
                              BoxShadow(
                                color: Color(0x06000000),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: <Widget>[
                              const Text(
                                '🇱🇰',
                                style: TextStyle(fontSize: 18),
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                '+94',
                                style: TextStyle(
                                  color: Color(0xFF7A6A63),
                                  fontWeight: FontWeight.w500,
                                  fontSize: 13.5,
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 20,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                color: const Color(0xFFEADFC8),
                              ),
                              Expanded(
                                child: Text(
                                  formattedPhone,
                                  style: const TextStyle(
                                    color: Color(0xFF2E0A00),
                                    fontWeight: FontWeight.w500,
                                    fontSize: 14.5,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.lock_outline_rounded,
                                size: 18,
                                color: Color(0xFFFF8A00),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // ── Referral Code Field (Optional) ──
                        if (!alreadyReferred) ...<Widget>[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: const <Widget>[
                              Text(
                                'Referral Code',
                                style: TextStyle(
                                  color: Color(0xFF2E0A00),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              Text(
                                'Optional',
                                style: TextStyle(
                                  color: Color(0xFF7A6A63),
                                  fontWeight: FontWeight.w500,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _referralController,
                            textCapitalization: TextCapitalization.characters,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[a-zA-Z0-9_-]'),
                              ),
                            ],
                            enabled: !_busy,
                            style: const TextStyle(
                              color: Color(0xFF2E0A00),
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                              letterSpacing: 1.0,
                            ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 15,
                              ),
                              prefixIcon: const Icon(
                                Icons.card_giftcard_rounded,
                                color: Color(0xFF7A6A63),
                                size: 20,
                              ),
                              hintText: 'e.g. BRUM12345',
                              hintStyle: const TextStyle(
                                color: Color(0xFFA89A93),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w400,
                                letterSpacing: 0,
                              ),
                              errorText: _referralError,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide:
                                    const BorderSide(color: Color(0xFFEADFC8)),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide:
                                    const BorderSide(color: Color(0xFFEADFC8)),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: AppColors.brandPrimary,
                                  width: 1.6,
                                ),
                              ),
                              errorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: AppColors.error,
                                  width: 1.2,
                                ),
                              ),
                              focusedErrorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: AppColors.error,
                                  width: 1.6,
                                ),
                              ),
                            ),
                            onChanged: (_) {
                              if (_referralError != null) {
                                setState(() => _referralError = null);
                              }
                            },
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _onContinue(),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],

                        // ── Security & Privacy Info Card ──
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF5FF),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFFFF6D6)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF6D6),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.gpp_good_outlined,
                                  size: 20,
                                  color: Color(0xFFFF8A00),
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'Private & Secure Logistics',
                                      style: TextStyle(
                                        color: Color(0xFF2E0A00),
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Your data is only shared with active delivery dispatchers.',
                                      style: TextStyle(
                                        color: Color(0xFF7A6A63),
                                        fontSize: 11.5,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        // ── Continue Button (Option B: Brand Primary Blue) ──
                        SizedBox(
                          height: 54,
                          child: FilledButton(
                            onPressed: _busy ? null : _onContinue,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.brandPrimary,
                              disabledBackgroundColor:
                                  AppColors.brandPrimary.withValues(alpha: 0.45),
                              foregroundColor: AppColors.onBrand,
                              elevation: 0,
                              shadowColor:
                                  AppColors.brandPrimary.withValues(alpha: 0.35),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: _saving
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: const <Widget>[
                                      Text(
                                        'Continue',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                      SizedBox(width: 8),
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 18,
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // ── Not your number? Log out ──
                        Center(
                          child: TextButton(
                            onPressed: _busy ? null : _onLogout,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                            ),
                            child: _loggingOut
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: const <Widget>[
                                      Text(
                                        'Not your number? ',
                                        style: TextStyle(
                                          color: Color(0xFF7A6A63),
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                      Text(
                                        'Log out',
                                        style: TextStyle(
                                          color: AppColors.brandPrimary,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
