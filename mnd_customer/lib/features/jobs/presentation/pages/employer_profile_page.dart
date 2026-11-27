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
                  color: Color(0xFF001D39),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: Color(0xFF215084),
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
                  color: Color(0xFF215084),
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

  Widget _buildCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 0.8),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x06001D39),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF4FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 18, color: const Color(0xFF001D39)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF001D39),
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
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
    final double bottomClearance =
        MediaQuery.paddingOf(context).bottom + AppSpacing.xl;

    final String? currentLogoUrl =
        profile?.employerLogoUrl ?? profile?.photoUrl;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Employer Profile',
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF001D39),
            letterSpacing: -0.3,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: const Color(0xFFE2E8F0),
            height: 0.8,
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
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  bottomClearance,
                ),
                children: <Widget>[
                  // 1. Branding & Business Identity
                  _buildCard(
                    title: 'Business & Hiring Identity',
                    icon: Icons.business_rounded,
                    children: <Widget>[
                      // Circular Avatar Picker (Centered)
                      Center(
                        child: Column(
                          children: <Widget>[
                            Stack(
                              clipBehavior: Clip.none,
                              children: <Widget>[
                                InkWell(
                                  onTap: _showLogoPickerSheet,
                                  borderRadius: BorderRadius.circular(42),
                                  child: Container(
                                    width: 84,
                                    height: 84,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEFF4FF),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFFD3E4FE),
                                        width: 2,
                                      ),
                                    ),
                                    child: ClipOval(
                                      child: _logoFile != null
                                          ? Image.file(
                                              _logoFile!,
                                              width: 84,
                                              height: 84,
                                              fit: BoxFit.cover,
                                            )
                                          : (currentLogoUrl != null &&
                                                  currentLogoUrl.isNotEmpty
                                              ? Image.network(
                                                  currentLogoUrl,
                                                  width: 84,
                                                  height: 84,
                                                  fit: BoxFit.cover,
                                                  errorBuilder:
                                                      (_, __, ___) =>
                                                          const Icon(
                                                    Icons.business_rounded,
                                                    size: 38,
                                                    color: Color(0xFF215084),
                                                  ),
                                                )
                                              : const Icon(
                                                  Icons.business_rounded,
                                                  size: 38,
                                                  color: Color(0xFF215084),
                                                )),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: InkWell(
                                    onTap: _showLogoPickerSheet,
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF001D39),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.camera_alt_rounded,
                                        size: 15,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Business Logo / Avatar',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF001D39),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _logoFile != null
                                  ? 'New logo selected (tap Save below)'
                                  : 'Tap to upload company logo or photo',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            if (_logoFile != null)
                              GestureDetector(
                                onTap: () => setState(() => _logoFile = null),
                                child: const Padding(
                                  padding: EdgeInsets.only(top: 4),
                                  child: Text(
                                    'Cancel logo change',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFFBA1A1A),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Business / Employer Name
                      const Text(
                        'Business / Employer Name *',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF001D39),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _businessName,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          hintText:
                              'e.g. Royal Bakers, Swift Logistics, Kasun Perera',
                          prefixIcon: Icon(Icons.domain_rounded),
                        ),
                        validator: (String? v) {
                          if (v == null || v.trim().length < 2) {
                            return 'Enter your company or employer name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Contact Phone
                      const Text(
                        'Default Contact Phone *',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF001D39),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          hintText: 'e.g. 0771234567',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        validator: (String? v) {
                          if (v == null || v.trim().length < 7) {
                            return 'Enter a valid phone number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // WhatsApp
                      const Text(
                        'WhatsApp Number (Optional)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF001D39),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _whatsapp,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          hintText: 'e.g. 0771234567',
                          prefixIcon: Icon(Icons.chat_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Default Location
                      const Text(
                        'Default Work / Store Location (Optional)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF001D39),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _location,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Colombo 03, Kandy, Galle',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Save Profile CTA Button
                  ElevatedButton(
                    onPressed: _saving ? null : _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF001D39),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size.fromHeight(52),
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
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Icon(Icons.check_circle_outline_rounded,
                                  size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Save Employer Profile',
                                style: TextStyle(
                                  fontFamily: 'Plus Jakarta Sans',
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 20),

                  // 2. Quick Action Shortcuts
                  _buildCard(
                    title: 'Hiring Actions',
                    icon: Icons.rocket_launch_outlined,
                    children: <Widget>[
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF4FF),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.post_add_rounded,
                            color: Color(0xFF215084),
                            size: 20,
                          ),
                        ),
                        title: const Text(
                          'Post a New Job',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF001D39),
                          ),
                        ),
                        subtitle: const Text(
                          'Publish a new vacancy with your employer profile',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: Color(0xFF94A3B8),
                        ),
                        onTap: () => context.push(AppRoutes.customerPostJob),
                      ),
                      const Divider(height: 16, color: Color(0xFFEFF4FF)),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF4FF),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.assignment_outlined,
                            color: Color(0xFF215084),
                            size: 20,
                          ),
                        ),
                        title: const Text(
                          'My Job Posts',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF001D39),
                          ),
                        ),
                        subtitle: const Text(
                          'Manage live, pending, or filled vacancies',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: Color(0xFF94A3B8),
                        ),
                        onTap: () =>
                            context.push(AppRoutes.customerMyJobPosts),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}
