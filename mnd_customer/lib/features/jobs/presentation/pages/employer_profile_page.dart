import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mnd_delivery_app/app/providers/firebase_providers.dart';
import 'package:mnd_delivery_app/core/constants/app_routes.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/core/utils/user_facing_error.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_snackbar.dart';
import 'package:mnd_delivery_app/core/widgets/sign_in_required_prompt.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_theme.dart';
import 'package:mnd_delivery_app/features/auth/presentation/providers/guest_browsing_provider.dart';
import 'package:mnd_delivery_app/features/customer/presentation/providers/customer_profile_provider.dart';

class EmployerProfilePage extends ConsumerStatefulWidget {
  const EmployerProfilePage({super.key});

  @override
  ConsumerState<EmployerProfilePage> createState() =>
      _EmployerProfilePageState();
}

class _EmployerProfilePageState extends ConsumerState<EmployerProfilePage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _businessName = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _whatsapp = TextEditingController();
  final TextEditingController _location = TextEditingController();

  File? _logoFile;
  bool _saving = false;
  bool _initialized = false;

  @override
  void dispose() {
    _businessName.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    _location.dispose();
    super.dispose();
  }

  void _initFields() {
    if (_initialized) return;
    final profile = ref.read(customerProfileStreamProvider).valueOrNull;
    final user = ref.read(firebaseAuthProvider).currentUser;

    if (profile != null || user != null) {
      final String name = (profile?.employerBusinessName?.isNotEmpty ?? false)
          ? profile!.employerBusinessName!
          : ((profile?.name.trim().isNotEmpty ?? false)
              ? profile!.name.trim()
              : (user?.displayName?.trim() ?? ''));
      _businessName.text = name;

      final String phone = (profile?.employerPhone?.isNotEmpty ?? false)
          ? profile!.employerPhone!
          : (profile?.phone ?? '');
      _phone.text = phone;

      _whatsapp.text = profile?.employerWhatsapp ?? '';
      _location.text = profile?.employerLocation ?? '';

      _initialized = true;
    }
  }

  Future<void> _pickLogo(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    final XFile? file = await picker.pickImage(
      source: source,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (file != null) {
      setState(() => _logoFile = File(file.path));
    }
  }

  void _showLogoPickerSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Text(
                'Business Logo / Profile Photo',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2E0A00),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: Color(0xFF2E0A00),
                ),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickLogo(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: Color(0xFF2E0A00),
                ),
                title: const Text('Take Photo with Camera'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickLogo(ImageSource.camera);
                },
              ),
              if (_logoFile != null)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFBA1A1A),
                  ),
                  title: const Text(
                    'Remove Custom Logo',
                    style: TextStyle(color: Color(0xFFBA1A1A)),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() => _logoFile = null);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(customerProfileRepositoryProvider).updateEmployerProfile(
            businessName: _businessName.text.trim(),
            logoFile: _logoFile,
            phone: _phone.text.trim(),
            whatsapp: _whatsapp.text.trim(),
            location: _location.text.trim(),
          );

      if (mounted) {
        showMndSnackBar(
          context,
          'Employer profile updated! Future job posts will prefill with these details.',
          variant: MndSnackBarVariant.success,
        );
      }
    } catch (e) {
      if (mounted) {
        showMndSnackBar(
          context,
          userFacingError(
            e,
            fallback: 'Could not update employer profile. Please try again.',
          ),
          variant: MndSnackBarVariant.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  static const Color _ink = Color(0xFF2E0A00);
  static const Color _muted = Color(0xFF7A6A63);
  static const Color _line = Color(0xFFEADFC8);
  static const Color _orange = Color(0xFFFF8A00);

  InputDecoration _field(String label, IconData icon, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 20),
      filled: true,
      fillColor: const Color(0xFFFFFBF0),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _orange, width: 1.5),
      ),
    );
  }

  /// Big primary call-to-action (gradient, icon, subtitle, arrow).
  Widget _primaryAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[Color(0xFFFFA726), Color(0xFFFF8A00)],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: _orange.withValues(alpha: 0.32),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 24, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  size: 20,
                  color: _orange,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Secondary shortcut: soft icon chip + label + chevron.
  Widget _secondaryAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 12, 6, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _line),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _orange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: const Color(0xFFE06F00)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                      color: _ink,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: _muted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool guest = ref.watch(guestBrowsingProvider);
    final bool signedOut = ref.watch(firebaseAuthProvider).currentUser == null;
    final bool authLocked = guest || signedOut;

    _initFields();

    final profile = ref.watch(customerProfileStreamProvider).valueOrNull;
    final double bottomInset = MediaQuery.paddingOf(context).bottom;
    final String? currentLogoUrl =
        profile?.employerLogoUrl ?? profile?.photoUrl;
    final String displayName = _businessName.text.trim().isEmpty
        ? 'Your business'
        : _businessName.text.trim();

    final Widget avatarFallback = const Icon(
      Icons.business_rounded,
      size: 42,
      color: _ink,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFFFFBF0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFFBF0),
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        automaticallyImplyLeading: false,
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: RidesRoundButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Back',
              onTap: () => context.canPop()
                  ? context.pop()
                  : context.go(AppRoutes.customerJobs),
            ),
          ),
        ),
        titleSpacing: 8,
        title: const Text(
          'Employer profile',
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: _ink,
            letterSpacing: -0.3,
          ),
        ),
      ),
      bottomNavigationBar: authLocked
          ? null
          : Container(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                10,
                AppSpacing.md,
                10 + bottomInset,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _saving ? null : _saveProfile,
                  style: FilledButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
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
                      : const Text(
                          'Save changes',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
            ),
      body: authLocked
          ? ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: const <Widget>[
                SignInRequiredBanner(
                  message:
                      'Sign in to customize your employer profile and post vacancies.',
                  redirectTo: AppRoutes.customerEmployerProfile,
                ),
              ],
            )
          : Form(
              key: _formKey,
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.md,
                  AppSpacing.xl,
                ),
                children: <Widget>[
                  // ── Identity ──
                  Center(
                    child: Column(
                      children: <Widget>[
                        Stack(
                          clipBehavior: Clip.none,
                          children: <Widget>[
                            InkWell(
                              onTap: _showLogoPickerSheet,
                              customBorder: const CircleBorder(),
                              child: Container(
                                width: 96,
                                height: 96,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF6D6),
                                  shape: BoxShape.circle,
                                  boxShadow: <BoxShadow>[
                                    BoxShadow(
                                      color: _ink.withValues(alpha: 0.12),
                                      blurRadius: 16,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: ClipOval(
                                  child: _logoFile != null
                                      ? Image.file(
                                          _logoFile!,
                                          width: 96,
                                          height: 96,
                                          fit: BoxFit.cover,
                                        )
                                      : (currentLogoUrl != null &&
                                              currentLogoUrl.isNotEmpty
                                          ? Image.network(
                                              currentLogoUrl,
                                              width: 96,
                                              height: 96,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) =>
                                                  avatarFallback,
                                            )
                                          : avatarFallback),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: -2,
                              right: -2,
                              child: InkWell(
                                onTap: _showLogoPickerSheet,
                                customBorder: const CircleBorder(),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: _orange,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFFFFFBF0),
                                      width: 2.5,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _logoFile != null
                              ? 'New photo selected — tap Save changes'
                              : 'Employer account',
                          style: const TextStyle(fontSize: 12.5, color: _muted),
                        ),
                        if (_logoFile != null)
                          GestureDetector(
                            onTap: () => setState(() => _logoFile = null),
                            child: const Padding(
                              padding: EdgeInsets.only(top: 4),
                              child: Text(
                                'Cancel photo change',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFBA1A1A),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // ── Hiring shortcuts ──
                  _primaryAction(
                    icon: Icons.post_add_rounded,
                    title: 'Post a new job',
                    subtitle: 'Publish a vacancy with your employer details',
                    onTap: () => context.push(AppRoutes.customerPostJob),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      _secondaryAction(
                        icon: Icons.assignment_outlined,
                        label: 'My job posts',
                        onTap: () => context.push(AppRoutes.customerMyJobPosts),
                      ),
                      const SizedBox(width: 10),
                      _secondaryAction(
                        icon: Icons.send_outlined,
                        label: 'My applications',
                        onTap: () =>
                            context.push(AppRoutes.customerMyJobApplications),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // ── Details form ──
                  const Padding(
                    padding: EdgeInsets.only(left: 2, bottom: 10),
                    child: Text(
                      'Business details',
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _line, width: 0.8),
                    ),
                    child: Column(
                      children: <Widget>[
                        TextFormField(
                          controller: _businessName,
                          textCapitalization: TextCapitalization.words,
                          onChanged: (_) => setState(() {}),
                          decoration: _field(
                            'Business / employer name *',
                            Icons.domain_rounded,
                          ),
                          validator: (String? v) {
                            if (v == null || v.trim().length < 2) {
                              return 'Enter your company or employer name';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          decoration: _field(
                            'Contact phone *',
                            Icons.phone_outlined,
                            hint: 'e.g. 0771234567',
                          ),
                          validator: (String? v) {
                            if (v == null || v.trim().length < 7) {
                              return 'Enter a valid phone number';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _whatsapp,
                          keyboardType: TextInputType.phone,
                          decoration: _field(
                            'WhatsApp number (optional)',
                            Icons.chat_outlined,
                            hint: 'e.g. 0771234567',
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _location,
                          decoration: _field(
                            'Work / store location (optional)',
                            Icons.location_on_outlined,
                            hint: 'e.g. Colombo 03, Kandy, Galle',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      'These details prefill every new job post you create.',
                      style: TextStyle(fontSize: 12, color: _muted),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
