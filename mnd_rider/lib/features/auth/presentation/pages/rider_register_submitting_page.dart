import 'package:mnd_rider/features/auth/presentation/rider_auth_issue_text.dart';
import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/route_paths.dart';
import 'package:mnd_rider/core/widgets/rider_snackbar.dart';
import 'package:mnd_rider/features/auth/presentation/providers/rider_phone_auth_provider.dart';
import 'package:mnd_rider/features/auth/presentation/providers/rider_registration_provider.dart';
import 'package:mnd_rider/features/auth/presentation/widgets/rider_auth_light_background.dart';

/// Full-screen loading while registration photos/profile are uploaded after OTP.
class RiderRegisterSubmittingPage extends ConsumerStatefulWidget {
  const RiderRegisterSubmittingPage({super.key});

  @override
  ConsumerState<RiderRegisterSubmittingPage> createState() =>
      _RiderRegisterSubmittingPageState();
}

class _RiderRegisterSubmittingPageState
    extends ConsumerState<RiderRegisterSubmittingPage> {
  static const Color _ink = AppColors.textCharcoal;
  static const Color _bg = AppColors.canvas;
  static const Color _muted = AppColors.textMuted;

  bool _started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _started) {
        return;
      }
      _started = true;
      _submit();
    });
  }

  Future<void> _submit() async {
    final bool ok = await ref
        .read(riderRegistrationSubmitProvider.notifier)
        .submit();
    if (!mounted) {
      return;
    }

    if (!ok) {
      final RiderRegistrationSubmitState state = ref.read(
        riderRegistrationSubmitProvider,
      );
      final String message = state.error != null
          ? context.l10n.authIssue(state.error!)
          : context.l10n.couldNotFinishRegistration;
      showRiderSnackBar(context, message);
      context.go(RoutePaths.register);
      return;
    }

    showRiderSnackBar(
      context,
      context.l10n.registrationSubmitted,
      duration: const Duration(seconds: 5),
    );
    ref.read(riderPhoneAuthProvider.notifier).clearSession();
    context.go(RoutePaths.shell);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: PopScope(
        canPop: false,
        child: Scaffold(
          backgroundColor: _bg,
          body: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              const RiderAuthLightBackground(),
              SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const SizedBox(
                          width: 40,
                          height: 40,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.8,
                            color: AppColors.brandPrimary,
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          context.l10n.submittingRegistration,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            color: _ink,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          context.l10n.uploadingPhotosWait,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            color: _muted,
                            fontSize: 14,
                            height: 1.45,
                            fontWeight: FontWeight.w500,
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
    );
  }
}
