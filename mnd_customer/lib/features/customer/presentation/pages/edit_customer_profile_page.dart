import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/core/utils/profile_validation.dart';
import 'package:mnd_delivery_app/core/utils/user_facing_error.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_snackbar.dart';
import 'package:mnd_delivery_app/features/customer/domain/entities/customer_profile.dart';
import 'package:mnd_delivery_app/features/customer/domain/profile_update_result.dart';
import 'package:mnd_delivery_app/features/customer/presentation/providers/customer_profile_provider.dart';
import 'package:mnd_delivery_app/features/customer/presentation/widgets/customer_profile_avatar.dart';

class EditCustomerProfilePage extends ConsumerWidget {
  const EditCustomerProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<CustomerProfile?> async =
        ref.watch(customerProfileStreamProvider);

    return async.when(
      data: (CustomerProfile? profile) {
        if (profile == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted && context.canPop()) {
              context.pop();
            }
          });
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return _EditProfileFormScaffold(profile: profile);
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (Object e, StackTrace _) => Scaffold(
        appBar: AppBar(
          title: const Text('Edit Profile'),
          backgroundColor: AppColors.backgroundCanvas,
          elevation: 0,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              userFacingError(
                e,
                fallback: 'Could not load profile. Please try again.',
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

class _EditProfileFormScaffold extends ConsumerStatefulWidget {
  const _EditProfileFormScaffold({required this.profile});

  final CustomerProfile profile;

  @override
  ConsumerState<_EditProfileFormScaffold> createState() =>
      _EditProfileFormScaffoldState();
}

class _EditProfileFormScaffoldState
    extends ConsumerState<_EditProfileFormScaffold> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _bioController;
  bool _saving = false;
  bool _photoBusy = false;
  File? _localPreview;

  CustomerProfile get _profile =>
      ref.watch(customerProfileStreamProvider).valueOrNull ?? widget.profile;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.profile.hasRealName ? widget.profile.name : '',
    );
    _emailController = TextEditingController(text: widget.profile.email ?? '');
    _bioController = TextEditingController(text: widget.profile.bio ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  String? _validateName(String? v) {
    switch (validateProfileName(v)) {
      case ProfileNameError.empty:
        return 'Please enter your name';
      case ProfileNameError.tooShort:
        return 'Name must be at least 2 characters';
      case ProfileNameError.tooLong:
        return 'Name is too long';
      case ProfileNameError.placeholder:
        return 'Please enter your real name';
      case null:
        return null;
    }
  }

  String? _validateEmail(String? v) {
    return isValidOptionalEmail(v) ? null : 'Enter a valid email address';
  }

  String _formatPhoneBody(String phone) {
    String clean = phone.trim();
    if (clean.startsWith('+94')) {
      clean = clean.substring(3).trim();
    } else if (clean.startsWith('0')) {
      clean = clean.substring(1).trim();
    }
    if (clean.length == 9) {
      return '${clean.substring(0, 2)} ${clean.substring(2, 5)} ${clean.substring(5)}';
    }
    return clean;
  }

  Future<void> _onSave() async {
    if (_saving || _photoBusy) {
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() => _saving = true);
    final ProfileUpdateResult result =
        await ref.read(customerProfileRepositoryProvider).updateProfile(
              displayName: _nameController.text,
              email: _emailController.text,
              bio: _bioController.text,
            );
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    if (result.success) {
      showMndSnackBar(
        context,
        'Profile updated successfully',
        variant: MndSnackBarVariant.success,
      );
      context.pop();
    } else {
      showMndSnackBar(
        context,
        result.errorMessage ?? 'Could not update profile',
        variant: MndSnackBarVariant.error,
      );
    }
  }

  Future<void> _showPhotoSheet() async {
    if (_saving || _photoBusy) {
      return;
    }
    final CustomerProfile p = _profile;
    final bool hasPhoto =
        (_localPreview != null) || (p.photoUrl != null && p.photoUrl!.isNotEmpty);

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'Profile photo',
                  style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('Take photo'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _pickAndUpload(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Choose from gallery'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _pickAndUpload(ImageSource.gallery);
                  },
                ),
                if (hasPhoto)
                  ListTile(
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.error,
                    ),
                    title: const Text(
                      'Remove photo',
                      style: TextStyle(color: AppColors.error),
                    ),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _removePhoto();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickAndUpload(ImageSource source) async {
    final XFile? picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (picked == null || !mounted) {
      return;
    }

    final File file = File(picked.path);
    setState(() {
      _localPreview = file;
      _photoBusy = true;
    });

    final ProfileUpdateResult result = await ref
        .read(customerProfileRepositoryProvider)
        .uploadProfilePhoto(file);

    if (!mounted) {
      return;
    }
    setState(() => _photoBusy = false);

    if (result.success) {
      setState(() => _localPreview = null);
      showMndSnackBar(
        context,
        'Profile photo updated',
        variant: MndSnackBarVariant.success,
      );
    } else {
      showMndSnackBar(
        context,
        result.errorMessage ?? 'Could not upload photo',
        variant: MndSnackBarVariant.error,
      );
    }
  }

  Future<void> _removePhoto() async {
    setState(() => _photoBusy = true);
    final ProfileUpdateResult result =
        await ref.read(customerProfileRepositoryProvider).removeProfilePhoto();
    if (!mounted) {
      return;
    }
    setState(() {
      _photoBusy = false;
      if (result.success) {
        _localPreview = null;
      }
    });
    showMndSnackBar(
      context,
      result.success
          ? 'Profile photo removed'
          : (result.errorMessage ?? 'Could not remove photo'),
      variant:
          result.success ? MndSnackBarVariant.success : MndSnackBarVariant.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final CustomerProfile p = _profile;
    final bool busy = _saving || _photoBusy;

    return Scaffold(
      backgroundColor: AppColors.backgroundCanvas,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: Color(0xFF2E0A00),
            size: 24,
          ),
          onPressed: busy ? null : () => context.pop(),
        ),
        title: const Text(
          'Edit Profile',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2E0A00),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: <Widget>[
            // Avatar with camera badge
            Center(
              child: Column(
                children: <Widget>[
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFF2E0A00),
                            width: 2.2,
                          ),
                        ),
                        child: CustomerProfileAvatar(
                          profile: p,
                          size: 104,
                          localFile: _localPreview,
                          isLoading: _photoBusy,
                          onTap: _showPhotoSheet,
                        ),
                      ),
                      Positioned(
                        right: 4,
                        bottom: 4,
                        child: GestureDetector(
                          onTap: busy ? null : _showPhotoSheet,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF8A00),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.18),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.camera_alt_outlined,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: busy ? null : _showPhotoSheet,
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.photo_library_outlined,
                            size: 16,
                            color: Color(0xFFFF8A00),
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Change Photo',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFFF8A00),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Take photo or choose from gallery',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF7A6A63),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Section: Personal Information
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const <Widget>[
                Text(
                  'PERSONAL INFORMATION',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: Color(0xFF4A3A33),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.shield_outlined,
                      size: 14,
                      color: Color(0xFFFF8A00),
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Encrypted & Safe',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFFF8A00),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Field: Full Name
            const Text(
              'Full Name',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2E0A00),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFEADFC8)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.person_outline_rounded,
                    size: 20,
                    color: Color(0xFF7A6A63),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2E0A00),
                      ),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        filled: false,
                        fillColor: Colors.transparent,
                        hintText: 'Enter your name',
                        hintStyle: TextStyle(
                          fontSize: 14,
                          color: Color(0xFFA89A93),
                          fontWeight: FontWeight.w400,
                        ),
                        contentPadding: EdgeInsets.symmetric(vertical: 14),
                      ),
                      validator: _validateName,
                      textInputAction: TextInputAction.next,
                      enabled: !busy,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Field: Phone Number
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                const Text(
                  'Phone Number',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2E0A00),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF6D6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.check_circle_outline_rounded,
                        size: 13,
                        color: Color(0xFFFF8A00),
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Verified',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFFF8A00),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF7F0DC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFEADFC8)),
              ),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: <Widget>[
                  const Text(
                    'LK +94',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2E0A00),
                    ),
                  ),
                  Container(
                    height: 18,
                    width: 1,
                    color: const Color(0xFFEADFC8),
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  Expanded(
                    child: Text(
                      p.phone.isNotEmpty
                          ? _formatPhoneBody(p.phone)
                          : 'Not added',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2E0A00),
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.history_rounded,
                    size: 18,
                    color: Color(0xFF7A6A63),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Field: Email Address
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                const Text(
                  'Email Address',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2E0A00),
                  ),
                ),
                if (p.email != null && p.email!.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF6D6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 13,
                          color: Color(0xFFFF8A00),
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Verified',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFFF8A00),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFEADFC8)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.mail_outline_rounded,
                    size: 20,
                    color: Color(0xFF7A6A63),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const <String>[AutofillHints.email],
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2E0A00),
                      ),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        filled: false,
                        fillColor: Colors.transparent,
                        hintText: 'name@example.com',
                        hintStyle: TextStyle(
                          fontSize: 14,
                          color: Color(0xFFA89A93),
                          fontWeight: FontWeight.w400,
                        ),
                        contentPadding: EdgeInsets.symmetric(vertical: 14),
                      ),
                      validator: _validateEmail,
                      textInputAction: TextInputAction.next,
                      enabled: !busy,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Used for trip receipts, delivery confirmation, and order summaries.',
              style: TextStyle(
                fontSize: 11.5,
                color: Color(0xFF7A6A63),
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 22),

            // Section: About You
            const Text(
              'ABOUT YOU',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: Color(0xFF4A3A33),
              ),
            ),
            const SizedBox(height: 12),

            // Field: Short Bio
            const Text(
              'Short Bio',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2E0A00),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFEADFC8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                    child: TextFormField(
                      controller: _bioController,
                      maxLines: 3,
                      maxLength: 150,
                      buildCounter: (
                        _, {
                        required int currentLength,
                        required bool isFocused,
                        int? maxLength,
                      }) =>
                          null,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF2E0A00),
                      ),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        filled: false,
                        fillColor: Colors.transparent,
                        isDense: true,
                        hintText:
                            'Tell drivers & couriers about delivery preferences or instructions...',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: Color(0xFFA89A93),
                          fontWeight: FontWeight.w400,
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),
                      enabled: !busy,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: Color(0xFFF7F0DC),
                  ),
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        const Text(
                          'Courier & delivery driver preview note',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFFA89A93),
                          ),
                        ),
                        Text(
                          '${_bioController.text.length} / 150',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFA89A93),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Save Changes CTA
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: busy ? null : _onSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E0A00),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  disabledBackgroundColor:
                      const Color(0xFF2E0A00).withValues(alpha: 0.6),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Save Changes',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 12),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  Icons.cloud_outlined,
                  size: 14,
                  color: Color(0xFF7A6A63),
                ),
                SizedBox(width: 6),
                Text(
                  'All changes are saved to your BRUM cloud account.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF7A6A63),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
