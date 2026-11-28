import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:mnd_delivery_app/app/providers/firebase_providers.dart';
import 'package:mnd_delivery_app/core/constants/app_routes.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/core/utils/user_facing_error.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_snackbar.dart';
import 'package:mnd_delivery_app/core/widgets/sign_in_required_prompt.dart';
import 'package:mnd_delivery_app/features/auth/presentation/providers/guest_browsing_provider.dart';
import 'package:mnd_delivery_app/features/customer/presentation/providers/customer_profile_provider.dart';
import 'package:mnd_delivery_app/features/jobs/domain/entities/job_listing.dart';
import 'package:mnd_delivery_app/features/jobs/domain/job_constants.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/providers/jobs_providers.dart';

class PostJobPage extends ConsumerStatefulWidget {
  const PostJobPage({this.jobToEdit, super.key});

  final JobListing? jobToEdit;

  @override
  ConsumerState<PostJobPage> createState() => _PostJobPageState();
}

class _PostJobPageState extends ConsumerState<PostJobPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _companyName = TextEditingController();
  final TextEditingController _title = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _salary = TextEditingController();
  final TextEditingController _location = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _whatsapp = TextEditingController();

  static const List<String> _types = <String>[
    'Full Time',
    'Part Time',
    'Contract',
    'Casual / Daily',
    'Remote',
    'Internship',
  ];

  late String _type;
  int _laborCount = 1;
  File? _imageFile;
  File? _logoFile;
  DateTime? _startDate;
  DateTime? _endDate;
  DateTime? _applyDeadline;

  bool _submitting = false;
  bool _profilePrefilled = false;

  @override
  void initState() {
    super.initState();
    if (widget.jobToEdit != null) {
      final JobListing j = widget.jobToEdit!;
      _companyName.text = j.companyName;
      _title.text = j.title;
      _description.text = j.description;
      _salary.text = j.salary;
      _location.text = j.location;
      _phone.text = j.contactPhone;
      _whatsapp.text = j.whatsapp ?? '';
      _type = _types.contains(j.type) ? j.type : _types.first;
      _laborCount = j.availableLaborCount;
      _startDate = j.startDate;
      _endDate = j.endDate;
      _applyDeadline = j.effectiveDeadline;
      _profilePrefilled = true;
    } else {
      _type = _types.first;
    }
  }

  @override
  void dispose() {
    _companyName.dispose();
    _title.dispose();
    _description.dispose();
    _salary.dispose();
    _location.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    super.dispose();
  }

  void _prefillFromProfile() {
    if (_profilePrefilled) {
      return;
    }
    final profile = ref.read(customerProfileStreamProvider).valueOrNull;
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (profile != null || user != null) {
      // 1. Phone
      final String defaultPhone = (profile?.employerPhone?.isNotEmpty ?? false)
          ? profile!.employerPhone!
          : (profile?.phone ?? '');
      if (defaultPhone.isNotEmpty && _phone.text.isEmpty) {
        _phone.text = defaultPhone;
      }
      // 2. WhatsApp
      if ((profile?.employerWhatsapp?.isNotEmpty ?? false) &&
          _whatsapp.text.isEmpty) {
        _whatsapp.text = profile!.employerWhatsapp!;
      }
      // 3. Location
      if ((profile?.employerLocation?.isNotEmpty ?? false) &&
          _location.text.isEmpty) {
        _location.text = profile!.employerLocation!;
      }
      // 4. Business / Employer Name
      if (_companyName.text.isEmpty) {
        final String name = (profile?.employerBusinessName?.isNotEmpty ?? false)
            ? profile!.employerBusinessName!
            : ((profile?.name.trim().isNotEmpty ?? false)
                ? profile!.name.trim()
                : (user?.displayName?.trim() ?? ''));
        if (name.isNotEmpty) {
          _companyName.text = name;
        }
      }
      _profilePrefilled = true;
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
                leading: const Icon(Icons.photo_library_outlined,
                    color: Color(0xFF2E0A00)),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickLogo(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined,
                    color: Color(0xFF2E0A00)),
                title: const Text('Take Photo with Camera'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickLogo(ImageSource.camera);
                },
              ),
              if (_logoFile != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded,
                      color: Color(0xFFBA1A1A)),
                  title: const Text('Remove Custom Logo',
                      style: TextStyle(color: Color(0xFFBA1A1A))),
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

  Future<void> _pickImage(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    final XFile? file = await picker.pickImage(
      source: source,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (file != null) {
      setState(() => _imageFile = File(file.path));
    }
  }

  Future<void> _pickDate({
    required BuildContext context,
    required DateTime initialDate,
    required ValueChanged<DateTime> onSelected,
  }) async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate.isBefore(now) ? now : initialDate,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
      builder: (BuildContext ctx, Widget? child) {
        return Theme(
          data: Theme.of(ctx).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF2E0A00),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Color(0xFF2E0A00),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      onSelected(picked);
    }
  }

  Future<void> _pickDeadlineDateTime() async {
    final DateTime now = DateTime.now();
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _applyDeadline ?? now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      builder: (BuildContext ctx, Widget? child) {
        return Theme(
          data: Theme.of(ctx).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF2E0A00),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Color(0xFF2E0A00),
            ),
          ),
          child: child!,
        );
      },
    );
    if (pickedDate == null || !mounted) {
      return;
    }

    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: _applyDeadline != null
          ? TimeOfDay(
              hour: _applyDeadline!.hour,
              minute: _applyDeadline!.minute,
            )
          : const TimeOfDay(hour: 17, minute: 0),
      builder: (BuildContext ctx, Widget? child) {
        return Theme(
          data: Theme.of(ctx).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF2E0A00),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Color(0xFF2E0A00),
            ),
          ),
          child: child!,
        );
      },
    );

    final TimeOfDay finalTime =
        pickedTime ?? const TimeOfDay(hour: 23, minute: 59);
    setState(() {
      _applyDeadline = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        finalTime.hour,
        finalTime.minute,
      );
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user == null) {
      showMndSnackBar(
        context,
        'Please sign in to post a job.',
        variant: MndSnackBarVariant.error,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final profile = ref.read(customerProfileStreamProvider).valueOrNull;
      final String employerName = _companyName.text.trim().isNotEmpty
          ? _companyName.text.trim()
          : (user.displayName?.trim().isNotEmpty ?? false
              ? user.displayName!.trim()
              : (profile?.name ?? 'Employer'));

      final String? defaultLogo =
          (profile?.employerLogoUrl?.isNotEmpty ?? false)
              ? profile!.employerLogoUrl
              : (profile?.photoUrl?.isNotEmpty ?? false)
                  ? profile!.photoUrl
                  : null;

      if (widget.jobToEdit != null) {
        final JobListing updated = widget.jobToEdit!.copyWith(
          title: _title.text.trim(),
          description: _description.text.trim(),
          type: _type,
          category: _type,
          availableLaborCount: _laborCount,
          salary: _salary.text.trim(),
          location: _location.text.trim(),
          companyName: employerName,
          contactPhone: _phone.text.trim(),
          whatsapp: _whatsapp.text.trim(),
          startDate: _startDate,
          endDate: _endDate,
          applyDeadline: _applyDeadline,
          deadline: _applyDeadline,
          logoUrl: (widget.jobToEdit!.logoUrl?.isNotEmpty ?? false)
              ? widget.jobToEdit!.logoUrl
              : defaultLogo,
        );

        await ref.read(jobsRepositoryProvider).updateJob(
              job: updated,
              imageFile: _imageFile,
              logoFile: _logoFile,
            );

        ref.invalidate(myPostedJobsStreamProvider);
        ref.invalidate(activeJobsStreamProvider);
        ref.invalidate(jobDetailStreamProvider(widget.jobToEdit!.id));

        if (mounted) {
          showMndSnackBar(
            context,
            'Job post updated successfully!',
            variant: MndSnackBarVariant.success,
          );
          context.pop();
        }
        return;
      }

      final JobListing draft = JobListing(
        id: '',
        title: _title.text.trim(),
        description: _description.text.trim(),
        type: _type,
        category: _type,
        availableLaborCount: _laborCount,
        salary: _salary.text.trim(),
        location: _location.text.trim(),
        companyName: employerName,
        contactPhone: _phone.text.trim(),
        whatsapp: _whatsapp.text.trim(),
        startDate: _startDate,
        endDate: _endDate,
        applyDeadline: _applyDeadline,
        deadline: _applyDeadline,
        posterType: 'user',
        status: JobConstants.statusPending,
        userId: user.uid,
        createdAt: DateTime.now(),
        logoUrl: defaultLogo,
      );

      bool imageFailed = false;
      await ref.read(jobsRepositoryProvider).submitJob(
            draft: draft,
            imageFile: _imageFile,
            logoFile: _logoFile,
            onImageUploadFailed: () => imageFailed = true,
          );

      if (mounted) {
        showMndSnackBar(
          context,
          imageFailed
              ? 'Job submitted, but the photo could not be uploaded. Open the post and tap Edit to add it again.'
              : 'Job submitted for approval! An admin will review it soon.',
          variant: imageFailed
              ? MndSnackBarVariant.warning
              : MndSnackBarVariant.success,
        );
        context.pushReplacement(AppRoutes.customerMyJobPosts);
      }
    } catch (e) {
      if (mounted) {
        showMndSnackBar(
          context,
          userFacingError(e, fallback: 'Could not post job. Please try again.'),
          variant: MndSnackBarVariant.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  String _formatDate(DateTime dt) {
    return DateFormat('dd MMM yyyy').format(dt);
  }

  String _formatDateTime(DateTime dt) {
    return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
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
        border: Border.all(color: const Color(0xFFEADFC8), width: 0.8),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x062E0A00),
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
                  color: const Color(0xFFFFF6D6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 18, color: const Color(0xFF2E0A00)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2E0A00),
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

  Widget _buildStepperButton({
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    final bool disabled = onTap == null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: disabled ? const Color(0xFFEADFC8) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: disabled
              ? null
              : const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x10000000),
                    blurRadius: 3,
                    offset: Offset(0, 1),
                  ),
                ],
        ),
        child: Icon(
          icon,
          size: 18,
          color: disabled ? const Color(0xFFA89A93) : const Color(0xFF2E0A00),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool guest = ref.watch(guestBrowsingProvider);
    final bool signedOut = ref.watch(firebaseAuthProvider).currentUser == null;
    final bool authLocked = guest || signedOut;

    _prefillFromProfile();

    final double bottomClearance =
        MediaQuery.paddingOf(context).bottom + AppSpacing.xl;

    final profile = ref.watch(customerProfileStreamProvider).valueOrNull;

    return Scaffold(
      backgroundColor: const Color(0xFFFFFBF0),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text(
          widget.jobToEdit != null ? 'Edit Job' : 'Post a Job',
          style: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2E0A00),
            letterSpacing: -0.3,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: const Color(0xFFEADFC8),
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
                      'Sign in to post a job vacancy. Listings require admin approval.',
                  redirectTo: AppRoutes.customerPostJob,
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
                  // 1. Employer & Business Identity
                  _buildCard(
                    title: 'Employer & Business Identity',
                    icon: Icons.business_rounded,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          // Logo / Avatar Picker
                          Stack(
                            clipBehavior: Clip.none,
                            children: <Widget>[
                              InkWell(
                                onTap: _showLogoPickerSheet,
                                borderRadius: BorderRadius.circular(35),
                                child: Container(
                                  width: 66,
                                  height: 66,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF6D6),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFFFFF6D6),
                                      width: 1.5,
                                    ),
                                  ),
                                  child: ClipOval(
                                    child: _logoFile != null
                                        ? Image.file(
                                            _logoFile!,
                                            width: 66,
                                            height: 66,
                                            fit: BoxFit.cover,
                                          )
                                        : ((profile?.employerLogoUrl ??
                                                        profile?.photoUrl) !=
                                                    null &&
                                                (profile?.employerLogoUrl ??
                                                        profile?.photoUrl)!
                                                    .isNotEmpty
                                            ? Image.network(
                                                (profile?.employerLogoUrl ??
                                                    profile?.photoUrl)!,
                                                width: 66,
                                                height: 66,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) =>
                                                    const Icon(
                                                  Icons.business_rounded,
                                                  size: 28,
                                                  color: Color(0xFF2E0A00),
                                                ),
                                              )
                                            : const Icon(
                                                Icons.business_rounded,
                                                size: 28,
                                                color: Color(0xFF2E0A00),
                                              )),
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: -2,
                                right: -2,
                                child: InkWell(
                                  onTap: _showLogoPickerSheet,
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF2E0A00),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_rounded,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                const Text(
                                  'Business Logo / Profile Photo',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF2E0A00),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _logoFile != null
                                      ? 'Custom logo selected'
                                      : 'Tap icon to upload logo or company photo',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: Color(0xFF7A6A63),
                                  ),
                                ),
                                if (_logoFile != null)
                                  GestureDetector(
                                    onTap: () =>
                                        setState(() => _logoFile = null),
                                    child: const Padding(
                                      padding: EdgeInsets.only(top: 4),
                                      child: Text(
                                        'Reset to default avatar',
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
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Business / Employer Name *',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2E0A00),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _companyName,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          hintText:
                              'e.g. Royal Bakers, Swift Logistics, Kasun Perera',
                          prefixIcon: Icon(Icons.domain_rounded),
                        ),
                        validator: (String? v) {
                          if (v == null || v.trim().length < 2) {
                            return 'Enter your business or employer name';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // 2. Flyer / Photo Uploader
                  _buildCard(
                    title: 'Job Flyer / Photo',
                    icon: Icons.image_outlined,
                    trailing: const Text(
                      'Optional',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF7A6A63),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    children: <Widget>[
                      if (_imageFile != null)
                        Stack(
                          children: <Widget>[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                _imageFile!,
                                height: 180,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: InkWell(
                                onTap: () => setState(() => _imageFile = null),
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 8,
                              right: 8,
                              child: InkWell(
                                onTap: () => _pickImage(ImageSource.gallery),
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.7),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Icon(
                                        Icons.edit_rounded,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Change',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      else
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: InkWell(
                                onTap: () => _pickImage(ImageSource.gallery),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  height: 100,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFFBF0),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFFFF6D6),
                                      width: 1,
                                    ),
                                  ),
                                  child: const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: <Widget>[
                                      Icon(
                                        Icons.add_photo_alternate_rounded,
                                        size: 28,
                                        color: Color(0xFF2E0A00),
                                      ),
                                      SizedBox(height: 6),
                                      Text(
                                        'Browse Gallery',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF2E0A00),
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'JPG, PNG up to 5MB',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          color: Color(0xFF7A6A63),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            InkWell(
                              onTap: () => _pickImage(ImageSource.camera),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: 95,
                                height: 100,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFFBF0),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFFFF6D6),
                                    width: 1,
                                  ),
                                ),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: <Widget>[
                                    Icon(
                                      Icons.camera_alt_outlined,
                                      size: 26,
                                      color: Color(0xFF2E0A00),
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      'Take Photo',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF2E0A00),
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
                  const SizedBox(height: 14),

                  // 2. Job Overview Card (Title, Type, Vacancies)
                  _buildCard(
                    title: 'Job Overview',
                    icon: Icons.work_outline_rounded,
                    children: <Widget>[
                      // Job Title
                      const Text(
                        'Job Title *',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2E0A00),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _title,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          hintText:
                              'e.g. Delivery Rider, Cashier, Shop Assistant',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                        validator: (String? v) {
                          if (v == null || v.trim().length < 3) {
                            return 'Enter a descriptive title (at least 3 characters)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Job Arrangement / Type
                      const Text(
                        'Job Type *',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2E0A00),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _types.map((String t) {
                          final bool sel = _type == t;
                          return InkWell(
                            onTap: () => setState(() => _type = t),
                            borderRadius: BorderRadius.circular(10),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: sel
                                    ? const Color(0xFF2E0A00)
                                    : const Color(0xFFFFF6D6),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                t,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight:
                                      sel ? FontWeight.w700 : FontWeight.w600,
                                  color: sel
                                      ? Colors.white
                                      : const Color(0xFF4A3A33),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),

                      // Workers Needed (Labor Count)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF6D6),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Workers Needed *',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF2E0A00),
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Number of open vacancies',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: Color(0xFF7A6A63),
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: <Widget>[
                                _buildStepperButton(
                                  icon: Icons.remove,
                                  onTap: _laborCount > 1
                                      ? () => setState(() => _laborCount--)
                                      : null,
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                  child: Text(
                                    '$_laborCount',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF2E0A00),
                                    ),
                                  ),
                                ),
                                _buildStepperButton(
                                  icon: Icons.add,
                                  onTap: _laborCount < 99
                                      ? () => setState(() => _laborCount++)
                                      : null,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Description
                      const Text(
                        'Description *',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2E0A00),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _description,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          hintText:
                              'Describe duties, qualifications, working hours, and benefits…',
                          alignLabelWithHint: true,
                        ),
                        validator: (String? v) {
                          if (v == null || v.trim().length < 5) {
                            return 'Provide a brief description of the job';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // 3. Schedule & Deadlines
                  _buildCard(
                    title: 'Schedule & Deadlines',
                    icon: Icons.calendar_month_outlined,
                    trailing: const Text(
                      'Optional',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF7A6A63),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    children: <Widget>[
                      // Start Date Tile
                      _buildDateTile(
                        icon: Icons.event_available_outlined,
                        title: 'Start Date',
                        subtitle: _startDate != null
                            ? _formatDate(_startDate!)
                            : 'Not set (e.g. As soon as possible)',
                        isSelected: _startDate != null,
                        onClear: () => setState(() => _startDate = null),
                        onTap: () => _pickDate(
                          context: context,
                          initialDate: _startDate ?? DateTime.now(),
                          onSelected: (DateTime dt) =>
                              setState(() => _startDate = dt),
                        ),
                      ),
                      const Divider(height: 16, color: Color(0xFFFFF6D6)),

                      // End Date Tile
                      _buildDateTile(
                        icon: Icons.event_busy_outlined,
                        title: 'End Date',
                        subtitle: _endDate != null
                            ? _formatDate(_endDate!)
                            : 'Not set (for contract / seasonal jobs)',
                        isSelected: _endDate != null,
                        onClear: () => setState(() => _endDate = null),
                        onTap: () => _pickDate(
                          context: context,
                          initialDate: _endDate ??
                              (_startDate ?? DateTime.now())
                                  .add(const Duration(days: 30)),
                          onSelected: (DateTime dt) =>
                              setState(() => _endDate = dt),
                        ),
                      ),
                      const Divider(height: 16, color: Color(0xFFFFF6D6)),

                      // Apply Deadline Tile
                      _buildDateTile(
                        icon: Icons.timer_outlined,
                        title: 'Application Deadline',
                        subtitle: _applyDeadline != null
                            ? _formatDateTime(_applyDeadline!)
                            : 'Not set (cutoff date & time for applications)',
                        isSelected: _applyDeadline != null,
                        onClear: () => setState(() => _applyDeadline = null),
                        onTap: _pickDeadlineDateTime,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // 4. Compensation & Location
                  _buildCard(
                    title: 'Salary & Location',
                    icon: Icons.payments_outlined,
                    children: <Widget>[
                      TextFormField(
                        controller: _salary,
                        decoration: const InputDecoration(
                          labelText: 'Salary / Pay (Optional)',
                          hintText:
                              'e.g. Rs. 2,500 / day, or Rs. 65,000 / month',
                          prefixIcon: Icon(Icons.currency_exchange_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _location,
                        decoration: const InputDecoration(
                          labelText: 'Location / Work Area (Optional)',
                          hintText: 'e.g. Colombo 03, Kandy, Remote',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // 5. Contact Information
                  _buildCard(
                    title: 'Contact Details',
                    icon: Icons.contact_phone_outlined,
                    children: <Widget>[
                      TextFormField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Contact Phone Number',
                          hintText: 'e.g. 0771234567',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _whatsapp,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'WhatsApp Number (Optional)',
                          hintText: 'e.g. 0771234567',
                          prefixIcon: Icon(Icons.chat_outlined),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Submit CTA Button
                  ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2E0A00),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _submitting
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
                            children: <Widget>[
                              Text(
                                widget.jobToEdit != null
                                    ? 'Save Changes'
                                    : 'Submit Job for Approval',
                                style: const TextStyle(
                                  fontFamily: 'Plus Jakarta Sans',
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                widget.jobToEdit != null
                                    ? Icons.check_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 18,
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildDateTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onClear,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFFFFF6D6)
                    : const Color(0xFFF7F0DC),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 18,
                color: isSelected
                    ? const Color(0xFF2E0A00)
                    : const Color(0xFF7A6A63),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2E0A00),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isSelected
                          ? const Color(0xFF2E0A00)
                          : const Color(0xFF7A6A63),
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              IconButton(
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: Color(0xFF7A6A63),
                ),
                splashRadius: 18,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: onClear,
              )
            else
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: Color(0xFFA89A93),
              ),
          ],
        ),
      ),
    );
  }
}
