import 'package:mnd_rider/features/auth/presentation/rider_auth_issue_text.dart';
import 'package:mnd_rider/features/auth/domain/rider_auth_issue.dart';
import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/constants/route_paths.dart';
import 'package:mnd_rider/core/widgets/rider_snackbar.dart';
import 'package:mnd_rider/features/auth/data/rider_registration_validator.dart';
import 'package:mnd_rider/features/auth/presentation/providers/rider_phone_auth_provider.dart';
import 'package:mnd_rider/features/auth/presentation/providers/rider_registration_provider.dart';
import 'package:mnd_rider/features/auth/presentation/widgets/rider_auth_chrome.dart';
import 'package:mnd_rider/features/auth/presentation/widgets/rider_auth_light_background.dart';

/// Login — floating brand logo on a warm wash, form in a bottom sheet card.
class RiderPhoneLoginPage extends ConsumerStatefulWidget {
  const RiderPhoneLoginPage({super.key});

  @override
  ConsumerState<RiderPhoneLoginPage> createState() =>
      _RiderPhoneLoginPageState();
}

class _RiderPhoneLoginPageState extends ConsumerState<RiderPhoneLoginPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _phone = TextEditingController();
  final FocusNode _phoneFocus = FocusNode();

  static const Color _ink = AppColors.textCharcoal;
  static const Color _bg = AppColors.canvas;
  static const Color _muted = AppColors.textMuted;
  static const Color _accent = AppColors.brandPrimary;

  @override
  void dispose() {
    _phone.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  void _showSnack(String message) {
    showRiderSnackBar(context, message);
  }

  Future<void> _continueWithOtp() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final String? verificationId = await ref
        .read(riderPhoneAuthProvider.notifier)
        .sendOtp(_phone.text.trim());
    if (!mounted) {
      return;
    }
    final RiderAuthIssue? error = ref.read(riderPhoneAuthProvider).error;
    if (error != null) {
      if (error.isNotRegistered) {
        _showSnack(context.l10n.numberNotRegistered);
      } else {
        _showSnack(context.l10n.authIssue(error));
      }
      return;
    }
    if (verificationId == null || verificationId.isEmpty) {
      return;
    }

    context.push(RoutePaths.otp);
  }

  void _navigateToRegister() {
    final String enteredPhone = _phone.text.trim();
    if (enteredPhone.isNotEmpty) {
      final currentDraft = ref.read(riderRegistrationFormProvider);
      ref
          .read(riderRegistrationFormProvider.notifier)
          .update(currentDraft.copyWith(phone: enteredPhone));
    }
    context.push(RoutePaths.register);
  }

  String? _validatePhone(BuildContext context, String? value) {
    final RiderAuthIssueCode? code = const RiderRegistrationValidator()
        .validatePhoneLogin(value ?? '');
    return code == null ? null : context.l10n.authIssueCode(code);
  }

  @override
  Widget build(BuildContext context) {
    final RiderPhoneAuthState auth = ref.watch(riderPhoneAuthProvider);
    final bool busy = auth.isLoading;
    final bool notRegistered = auth.error?.isNotRegistered ?? false;
    final bool keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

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
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            _LoginHeader(keyboardOpen: keyboardOpen),
                            _LoginCard(
                              children: <Widget>[
                                Text(
                                  context.l10n.welcomeBack,
                                  style: GoogleFonts.plusJakartaSans(
                                    color: _ink,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  context.l10n.enterPhoneForCode,
                                  style: GoogleFonts.plusJakartaSans(
                                    color: _muted,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                TextFormField(
                                  controller: _phone,
                                  focusNode: _phoneFocus,
                                  keyboardType: TextInputType.phone,
                                  textInputAction: TextInputAction.done,
                                  style: _fieldTextStyle(letterSpacing: 0.8),
                                  cursorColor: _accent,
                                  inputFormatters: <TextInputFormatter>[
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(10),
                                  ],
                                  onFieldSubmitted: (_) {
                                    if (!busy) {
                                      _continueWithOtp();
                                    }
                                  },
                                  decoration: _fieldDecoration(
                                    hint: '7X XXX XXXX',
                                    prefixIcon: const _CountryCodePrefix(),
                                  ),
                                  validator: (String? value) =>
                                      _validatePhone(context, value),
                                ),
                                if (auth.error != null) ...<Widget>[
                                  const SizedBox(height: AppSpacing.md),
                                  Text(
                                    context.l10n.authIssue(auth.error!),
                                    style: GoogleFonts.plusJakartaSans(
                                      color: AppColors.errorRed,
                                      fontSize: 13,
                                      height: 1.35,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (notRegistered) ...<Widget>[
                                    const SizedBox(height: 6),
                                    Text(
                                      context.l10n.createAccountWithRegister,
                                      style: GoogleFonts.plusJakartaSans(
                                        color: _muted,
                                        fontSize: 13,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ],
                                const SizedBox(height: 20),
                                SizedBox(
                                  height: AppSpacing.ctaHeight,
                                  width: double.infinity,
                                  child: FilledButton(
                                    onPressed: busy ? null : _continueWithOtp,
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
                                        : Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              Text(
                                                context.l10n.continueButton,
                                                style:
                                                    GoogleFonts.plusJakartaSans(
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      fontSize: 16,
                                                    ),
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.sm,
                                              ),
                                              const Icon(
                                                Icons.arrow_forward_rounded,
                                                size: 20,
                                              ),
                                            ],
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextButton(
                                  onPressed: busy ? null : _navigateToRegister,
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
                                        fontWeight: notRegistered
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        color: _muted,
                                      ),
                                      children: <InlineSpan>[
                                        TextSpan(
                                          text: notRegistered
                                              ? context.l10n.stillNotRegistered
                                              : context.l10n.newRider,
                                        ),
                                        TextSpan(
                                          text: context.l10n.registerLink,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontWeight: FontWeight.w700,
                                            color: _accent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rounded sheet that holds the form at the bottom of the screen.
class _LoginCard extends StatelessWidget {
  const _LoginCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        28,
        AppSpacing.lg,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: riderAuthSheetDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _CountryCodePrefix extends StatelessWidget {
  const _CountryCodePrefix();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text('+94', style: _fieldTextStyle()),
          const SizedBox(width: 12),
          const SizedBox(
            height: 24,
            child: VerticalDivider(width: 1, color: AppColors.borderLight),
          ),
        ],
      ),
    );
  }
}

OutlineInputBorder _fieldBorder({Color? color}) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(18),
  borderSide: BorderSide(
    color: color ?? AppColors.borderLight,
    width: color == null ? 1 : 1.6,
  ),
);

InputDecoration _fieldDecoration({required String hint, Widget? prefixIcon}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.plusJakartaSans(
      color: AppColors.textMuted.withValues(alpha: 0.7),
      fontWeight: FontWeight.w400,
      fontSize: 15,
    ),
    prefixIcon: prefixIcon,
    filled: true,
    fillColor: AppColors.canvas,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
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

class _LoginHeader extends StatelessWidget {
  const _LoginHeader({required this.keyboardOpen});

  final bool keyboardOpen;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: 24,
      ),
      child: Column(
        children: <Widget>[
          RiderAuthLogo(height: keyboardOpen ? 96 : 190),
          const SizedBox(height: 16),
          Text(
            'BRUM Driver',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              color: AppColors.textCharcoal,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            context.l10n.signInToStartEarning,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              color: AppColors.textMuted,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
