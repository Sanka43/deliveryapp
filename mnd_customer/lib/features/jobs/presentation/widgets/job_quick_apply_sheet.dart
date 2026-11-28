import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_delivery_app/app/providers/firebase_providers.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/constants/app_routes.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/core/utils/user_facing_error.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_network_image.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_snackbar.dart';
import 'package:mnd_delivery_app/core/widgets/sign_in_required_prompt.dart';
import 'package:mnd_delivery_app/features/auth/presentation/providers/guest_browsing_provider.dart';
import 'package:mnd_delivery_app/features/customer/presentation/providers/customer_profile_provider.dart';
import 'package:mnd_delivery_app/features/jobs/domain/entities/job_application.dart';
import 'package:mnd_delivery_app/features/jobs/domain/entities/job_listing.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/providers/jobs_providers.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/job_booked_badge.dart';

void showJobQuickApplySheet(
  BuildContext context,
  WidgetRef ref,
  JobListing job,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext ctx) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(ctx).bottom,
      ),
      child: _QuickApplyForm(job: job),
    ),
  );
}

class _QuickApplyForm extends ConsumerStatefulWidget {
  const _QuickApplyForm({required this.job});

  final JobListing job;

  @override
  ConsumerState<_QuickApplyForm> createState() => _QuickApplyFormState();
}

class _QuickApplyFormState extends ConsumerState<_QuickApplyForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _bio = TextEditingController();
  File? _cvFile;
  String? _cvFileName;
  int? _cvFileSize;
  bool _submitting = false;
  bool _prefilled = false;

  @override
  void initState() {
    super.initState();
    _bio.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefillFromProfile());
  }

  void _prefillFromProfile() {
    if (_prefilled) {
      return;
    }
    final profile = ref.read(customerProfileStreamProvider).valueOrNull;
    if (profile != null) {
      if (_name.text.isEmpty && profile.name.trim().isNotEmpty) {
        _name.text = profile.name.trim();
      }
      if (_phone.text.isEmpty && profile.phone.trim().isNotEmpty) {
        String rawPhone = profile.phone.trim();
        if (rawPhone.startsWith('+94')) {
          rawPhone = rawPhone.substring(3).trim();
        } else if (rawPhone.startsWith('94')) {
          rawPhone = rawPhone.substring(2).trim();
        } else if (rawPhone.startsWith('0')) {
          rawPhone = rawPhone.substring(1).trim();
        }
        _phone.text = rawPhone;
      }
    }
    _prefilled = true;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _bio.dispose();
    super.dispose();
  }

  String _companyInitials(String name) {
    final List<String> parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String p) => p.isNotEmpty)
        .take(2)
        .toList();
    if (parts.isEmpty) {
      return '?';
    }
    return parts.map((String p) => p[0].toUpperCase()).join();
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _pickCv() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['pdf', 'doc', 'docx'],
    );
    if (result != null && result.files.single.path != null) {
      setState(() {
        _cvFile = File(result.files.single.path!);
        _cvFileName = result.files.single.name;
        _cvFileSize = result.files.single.size;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _submitting = true);

    String fullPhone = _phone.text.trim();
    if (!fullPhone.startsWith('+')) {
      if (fullPhone.startsWith('0')) {
        fullPhone = '+94${fullPhone.substring(1)}';
      } else {
        fullPhone = '+94$fullPhone';
      }
    }

    try {
      await ref.read(jobsRepositoryProvider).applyToJob(
            jobId: widget.job.id,
            applicantName: _name.text.trim(),
            applicantPhone: fullPhone,
            bio: _bio.text.trim(),
            cvFile: _cvFile,
          );
      if (mounted) {
        Navigator.pop(context);
        showMndSnackBar(
          context,
          'Application submitted successfully! The employer will contact you soon.',
          variant: MndSnackBarVariant.success,
        );
      }
    } catch (e) {
      if (mounted) {
        showMndSnackBar(
          context,
          userFacingError(e, fallback: 'Could not send your application.'),
          variant: MndSnackBarVariant.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Widget _sheetPad({required Widget child}) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool guest = ref.watch(guestBrowsingProvider);
    if (guest || ref.watch(firebaseAuthProvider).currentUser == null) {
      return _sheetPad(
        child: SignInRequiredBanner(
          message: 'Sign in to apply for "${widget.job.title}".',
          redirectTo: '${AppRoutes.customerJobs}/${widget.job.id}',
        ),
      );
    }

    if (!widget.job.isActive || widget.job.isExpired) {
      return _sheetPad(
        child: Text(
          'This job is no longer accepting applications.',
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      );
    }

    final String? status =
        ref.watch(myApplicationStatusForJobProvider(widget.job.id));
    final profile = ref.watch(customerProfileStreamProvider).valueOrNull;
    if (profile != null && !profile.isProfileComplete) {
      return _sheetPad(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Complete your profile',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add: ${profile.missingProfileFields.join(', ')}.',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                context.push(AppRoutes.customerEditProfile);
              },
              child: const Text('Edit profile'),
            ),
          ],
        ),
      );
    }

    if (status != null) {
      final bool booked = status == JobApplicationStatus.booked;
      return _sheetPad(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (booked) const JobBookedBadge(),
            if (booked) const SizedBox(height: 12),
            Text(
              booked
                  ? 'You are booked for this job.'
                  : 'You already applied (${JobApplicationStatus.label(status)}).',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }

    final String? companyLogo = (widget.job.logoUrl?.trim().isNotEmpty ?? false)
        ? widget.job.logoUrl!.trim()
        : (widget.job.imageUrl?.trim().isNotEmpty ?? false)
            ? widget.job.imageUrl!.trim()
            : null;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.paddingOf(context).bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // ── Drag Handle ──
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFD0D7E2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // ── Top Header Row with Close Icon ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Padding(
                  padding: EdgeInsets.only(top: 2, right: 8),
                  child: Icon(
                    Icons.business_center_outlined,
                    size: 20,
                    color: Color(0xFF2E0A00),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const <Widget>[
                      Text(
                        'Apply for this Job',
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2E0A00),
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Complete the details below to submit your application.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF7A6A63),
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF7F0DC),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: Color(0xFF7A6A63),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Mini Job Summary Card ──
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF6D6),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFFF6D6)),
              ),
              child: Row(
                children: <Widget>[
                  // Company Avatar / Initials Box
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E0A00),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: companyLogo != null
                        ? MndNetworkImage(
                            imageUrl: companyLogo, fit: BoxFit.cover)
                        : Center(
                            child: Text(
                              _companyInitials(widget.job.companyName),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(width: 10),
                  // Title & Company
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                widget.job.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Plus Jakarta Sans',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF2E0A00),
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            if (widget.job.urgent) ...<Widget>[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFDAD6),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'Urgent',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFBA1A1A),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.job.companyName} • ${widget.job.location}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF7A6A63),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Salary Column
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      const Text(
                        'Salary',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: Color(0xFF7A6A63),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        widget.job.salary.isNotEmpty
                            ? widget.job.salary
                            : 'Negotiable',
                        style: const TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF2E0A00),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // ── Full Name Field ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const <Widget>[
                Text.rich(
                  TextSpan(
                    text: 'Full Name ',
                    style: TextStyle(
                      color: Color(0xFF2E0A00),
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                    children: <InlineSpan>[
                      TextSpan(
                        text: '*',
                        style: TextStyle(color: Color(0xFFBA1A1A)),
                      ),
                    ],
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
              controller: _name,
              textCapitalization: TextCapitalization.words,
              style: const TextStyle(
                color: Color(0xFF2E0A00),
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                prefixIcon: const Icon(
                  Icons.person_outline_rounded,
                  color: Color(0xFF7A6A63),
                  size: 20,
                ),
                hintText: 'Kasun Perera',
                hintStyle: const TextStyle(
                  color: Color(0xFFA89A93),
                  fontSize: 13.5,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFEADFC8)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFEADFC8)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                      color: AppColors.brandPrimary, width: 1.5),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: AppColors.error, width: 1.2),
                ),
              ),
              validator: (String? v) =>
                  (v == null || v.trim().length < 2) ? 'Enter your name' : null,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),

            // ── Phone Number Field ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const <Widget>[
                Text.rich(
                  TextSpan(
                    text: 'Phone Number ',
                    style: TextStyle(
                      color: Color(0xFF2E0A00),
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                    children: <InlineSpan>[
                      TextSpan(
                        text: '*',
                        style: TextStyle(color: Color(0xFFBA1A1A)),
                      ),
                    ],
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
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFEADFC8)),
              ),
              child: Row(
                children: <Widget>[
                  // LK +94 prefix tag
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 14),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFF6D6),
                      borderRadius:
                          BorderRadius.horizontal(left: Radius.circular(11)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          'LK +94 ▾',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2E0A00),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 24,
                    color: const Color(0xFFEADFC8),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.phone_outlined,
                    size: 18,
                    color: Color(0xFF7A6A63),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      style: const TextStyle(
                        color: Color(0xFF2E0A00),
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                        letterSpacing: 0.3,
                      ),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        hintText: '77 452 8910',
                        hintStyle: TextStyle(
                          color: Color(0xFFA89A93),
                          fontSize: 13.5,
                        ),
                        contentPadding: EdgeInsets.symmetric(vertical: 14),
                      ),
                      validator: (String? v) =>
                          (v == null || v.trim().length < 8)
                              ? 'Enter a valid phone number'
                              : null,
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Short Bio Field ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                const Text.rich(
                  TextSpan(
                    text: 'Short Bio ',
                    style: TextStyle(
                      color: Color(0xFF2E0A00),
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                    children: <InlineSpan>[
                      TextSpan(
                        text: '(Optional)',
                        style: TextStyle(
                          color: Color(0xFF7A6A63),
                          fontWeight: FontWeight.w400,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${_bio.text.length} / 250',
                  style: const TextStyle(
                    color: Color(0xFF7A6A63),
                    fontWeight: FontWeight.w500,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _bio,
              maxLines: 3,
              maxLength: 250,
              buildCounter: (_,
                      {required currentLength,
                      required isFocused,
                      maxLength}) =>
                  null, // Custom counter above
              style: const TextStyle(
                color: Color(0xFF2E0A00),
                fontWeight: FontWeight.w400,
                fontSize: 13.5,
                height: 1.4,
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.all(12),
                hintText:
                    'Over 3 years of courier experience in Colombo and suburbs. Valid bike license.',
                hintStyle: const TextStyle(
                  color: Color(0xFFA89A93),
                  fontSize: 13,
                  height: 1.35,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFEADFC8)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFEADFC8)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                      color: AppColors.brandPrimary, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ── Attach CV Field ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const <Widget>[
                Text.rich(
                  TextSpan(
                    text: 'Attach CV ',
                    style: TextStyle(
                      color: Color(0xFF2E0A00),
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                    children: <InlineSpan>[
                      TextSpan(
                        text: '(Optional)',
                        style: TextStyle(
                          color: Color(0xFF7A6A63),
                          fontWeight: FontWeight.w400,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  'PDF or DOCX (Max 5MB)',
                  style: TextStyle(
                    color: Color(0xFFFF8A00),
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Upload Card / Selected Card
            if (_cvFile == null)
              InkWell(
                onTap: _pickCv,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F0DC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFFFF6D6),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF6D6),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.upload_file_outlined,
                          size: 22,
                          color: Color(0xFFFF8A00),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Click to upload your CV / Resume',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF2E0A00),
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Supports PDF, DOC, DOCX up to 5MB',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF7A6A63),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.add_circle_outline_rounded,
                        color: Color(0xFFFF8A00),
                        size: 20,
                      ),
                    ],
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF6D6),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFFF6D6)),
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF6D6),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.description_outlined,
                        size: 22,
                        color: Color(0xFFFF8A00),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  _cvFileName ?? 'CV_Document.pdf',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF2E0A00),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 5),
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 14,
                                color: Color(0xFF10B981),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_cvFileSize != null ? _formatFileSize(_cvFileSize!) : "1.2 MB"} • Uploaded',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF7A6A63),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Replace Button
                    InkWell(
                      onTap: _pickCv,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFFFF6D6)),
                        ),
                        child: const Text(
                          'Replace',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFFF8A00),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Remove Button
                    InkWell(
                      onTap: () {
                        setState(() {
                          _cvFile = null;
                          _cvFileName = null;
                          _cvFileSize = null;
                        });
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(
                          Icons.delete_outline_rounded,
                          size: 19,
                          color: Color(0xFF7A6A63),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),

            // ── Privacy & Guarantee Notice ──
            const Row(
              children: <Widget>[
                Icon(
                  Icons.gpp_good_outlined,
                  size: 16,
                  color: Color(0xFF7A6A63),
                ),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'BRUM guarantees profile privacy & direct employer dispatch',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF7A6A63),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // ── Submit Application Button (Navy) ──
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E0A00),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _submitting
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            Icons.send_rounded,
                            size: 17,
                            color: Colors.white,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Submit Application',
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
            ),
            const SizedBox(height: 10),

            // ── Cancel and return to jobs ──
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Cancel and return to jobs',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF7A6A63),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
