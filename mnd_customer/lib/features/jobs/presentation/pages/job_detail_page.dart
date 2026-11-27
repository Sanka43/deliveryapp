import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/constants/app_routes.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/core/utils/user_facing_error.dart';
import 'package:mnd_delivery_app/core/widgets/home/mnd_gradient_badge.dart';
import 'package:mnd_delivery_app/core/widgets/home/mnd_premium_card.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_network_image.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_page_app_bar.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_snackbar.dart';
import 'package:mnd_delivery_app/features/customer/presentation/providers/customer_profile_provider.dart';
import 'package:mnd_delivery_app/features/jobs/domain/entities/job_application.dart';
import 'package:mnd_delivery_app/features/jobs/domain/entities/job_listing.dart';
import 'package:mnd_delivery_app/features/jobs/domain/job_constants.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/providers/jobs_providers.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/job_owner_applicants_banner.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/job_quick_apply_sheet.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/jobs_flow_widgets.dart';
import 'package:url_launcher/url_launcher.dart';

class JobDetailPage extends ConsumerStatefulWidget {
  const JobDetailPage({required this.jobId, super.key});

  final String jobId;

  @override
  ConsumerState<JobDetailPage> createState() => _JobDetailPageState();
}

class _JobDetailPageState extends ConsumerState<JobDetailPage> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(Duration.zero, () async {
      try {
        await ref.read(jobsRepositoryProvider).incrementViewCount(widget.jobId);
      } catch (_) {
        // Best-effort; rules may deny client updates.
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<JobListing?> jobAsync =
        ref.watch(jobDetailStreamProvider(widget.jobId));

    return jobAsync.when(
      loading: () => Scaffold(
        backgroundColor: Colors.white,
        appBar: mndPageAppBar(title: 'Job'),
        body: const JobsLoadingState(message: 'Loading job…'),
      ),
      error: (Object e, _) => Scaffold(
        backgroundColor: Colors.white,
        appBar: mndPageAppBar(title: 'Job'),
        body: JobsErrorState(
          message: 'Could not load job',
          detail: userFacingError(
            e,
            fallback: 'Could not load this job. Please try again.',
          ),
        ),
      ),
      data: (JobListing? job) {
        if (job == null) {
          return Scaffold(
            backgroundColor: Colors.white,
            appBar: mndPageAppBar(title: 'Job'),
            body: const JobsEmptyState(
              message: 'Job not found',
              icon: Icons.work_off_outlined,
            ),
          );
        }
        final AsyncValue<Set<String>> saved = ref.watch(savedJobIdsProvider);
        final bool isSaved = saved.valueOrNull?.contains(job.id) ?? false;
        final bool isOwner = ref.watch(isJobOwnerProvider(job));
        return Scaffold(
          backgroundColor: Colors.white,
          appBar: mndPageAppBar(
            title: job.title,
            actions: <Widget>[
              if (isOwner) ...<Widget>[
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Edit job',
                  onPressed: () {
                    context.push(AppRoutes.customerPostJob, extra: job);
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFBA1A1A)),
                  tooltip: 'Delete job',
                  onPressed: () => _JobDetailBody.deleteJob(context, ref, job),
                ),
              ] else ...<Widget>[
                IconButton(
                  icon: Icon(
                    isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_outline_rounded,
                  ),
                  onPressed: () async {
                    try {
                      await ref
                          .read(jobsRepositoryProvider)
                          .toggleSaveJob(job.id);
                    } catch (e) {
                      if (context.mounted) {
                        showMndSnackBar(
                          context,
                          userFacingError(
                            e,
                            fallback: 'Could not update saved jobs.',
                          ),
                          variant: MndSnackBarVariant.error,
                        );
                      }
                    }
                  },
                ),
                PopupMenuButton<String>(
                  onSelected: (String v) async {
                    if (v == 'report') {
                      await _JobDetailBody.reportJob(context, ref, job.id);
                    }
                  },
                  itemBuilder: (_) => <PopupMenuEntry<String>>[
                    const PopupMenuItem<String>(
                      value: 'report',
                      child: Text('Report job'),
                    ),
                  ],
                ),
              ],
            ],
          ),
          bottomNavigationBar: JobDetailActionBar(job: job),
          body: _JobDetailBody(job: job),
        );
      },
    );
  }
}

class _JobDetailBody extends ConsumerWidget {
  const _JobDetailBody({required this.job});

  final JobListing job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final double bottomClearance =
        MediaQuery.paddingOf(context).bottom + 88;
    final bool isOwner = ref.watch(isJobOwnerProvider(job));
    final String? userPhoto = isOwner
        ? (ref.watch(customerProfileStreamProvider).valueOrNull?.employerLogoUrl ??
            ref.watch(customerProfileStreamProvider).valueOrNull?.photoUrl)
        : null;
    final String? displayLogo = (job.logoUrl != null && job.logoUrl!.trim().isNotEmpty)
        ? job.logoUrl!.trim()
        : (job.imageUrl != null && job.imageUrl!.trim().isNotEmpty)
            ? job.imageUrl!.trim()
            : userPhoto;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        bottomClearance,
      ),
      children: <Widget>[
        // Status notice for owner
        if (isOwner && job.isPending) ...<Widget>[
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppColors.cardRadiusMd),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.hourglass_top_rounded,
                  color: AppColors.warning,
                  size: 22,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Pending Admin Approval — this job is not yet visible to other users.',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        if (isOwner) ...<Widget>[
          JobOwnerApplicantsBanner(job: job),
          const SizedBox(height: AppSpacing.sm),
          _OwnerLaborCountCard(job: job),
          const SizedBox(height: AppSpacing.md),
        ],

        if (job.imageUrl != null && job.imageUrl!.isNotEmpty) ...<Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(AppColors.cardRadiusLg),
            child: SizedBox(
              height: 200,
              width: double.infinity,
              child: MndNetworkImage(
                imageUrl: job.imageUrl!,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        MndPremiumCard(
          borderRadius: AppColors.cardRadiusLg,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      job.title,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (job.verified) ...<Widget>[
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.verified_rounded,
                      color: AppColors.brandPrimary,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF4FF),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFD3E4FE),
                        width: 1,
                      ),
                    ),
                    child: ClipOval(
                      child: displayLogo != null && displayLogo.isNotEmpty
                          ? MndNetworkImage(
                              imageUrl: displayLogo,
                              fit: BoxFit.cover,
                            )
                          : Center(
                              child: Text(
                                _companyInitials(job.companyName),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF215084),
                                ),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          job.companyName,
                          style: textTheme.bodyLarge?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          job.posterType.toLowerCase() == 'shop'
                              ? 'Verified Shop Employer'
                              : 'Employer',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                job.salary.isNotEmpty ? job.salary : 'Salary negotiable',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.brandPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  MndGradientBadge(label: job.type),
                  MndGradientBadge(
                    label: job.laborCountLabel,
                    style: job.isFilled
                        ? MndBadgeStyle.neutral
                        : MndBadgeStyle.brand,
                  ),
                  if (job.urgent)
                    const MndGradientBadge(
                      label: 'Urgent',
                      style: MndBadgeStyle.offer,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        _DetailSection(title: 'Description', body: job.description),

        if (job.startDate != null)
          _DetailSection(
            title: 'Start date',
            body: _formatDate(job.startDate!),
          ),

        if (job.endDate != null)
          _DetailSection(
            title: 'End date',
            body: _formatDate(job.endDate!),
          ),

        if (job.effectiveDeadline != null)
          _DetailSection(
            title: 'Application deadline',
            body: _formatDateTime(job.effectiveDeadline!),
          ),

        if (job.location.isNotEmpty)
          _DetailSection(
            title: 'Location',
            body: job.remote ? 'Remote · ${job.location}' : job.location,
          ),

        if (job.contactPhone.isNotEmpty)
          _DetailSection(title: 'Contact Phone', body: job.contactPhone),

        if (job.whatsapp != null && job.whatsapp!.isNotEmpty)
          _DetailSection(title: 'WhatsApp', body: job.whatsapp!),

        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: Text(
            'Posted ${job.postedAgo}',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  static String _companyInitials(String name) {
    final List<String> parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) {
      return 'M';
    }
    if (parts.length == 1) {
      return parts.first.characters.take(2).toString().toUpperCase();
    }
    final String first = parts.first.characters.take(1).toString();
    final String second = parts.last.characters.take(1).toString();
    return (first + second).toUpperCase();
  }

  static String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  static String _formatDateTime(DateTime d) {
    final String time =
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return '${_formatDate(d)} at $time';
  }

  static Future<void> deleteJob(
    BuildContext context,
    WidgetRef ref,
    JobListing job,
  ) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          'Delete Job Post?',
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        content: Text(
          'Are you sure you want to permanently delete "${job.title}"? This cannot be undone.',
          style: const TextStyle(fontSize: 14, color: Color(0xFF43474D)),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFBA1A1A),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) {
      return;
    }

    try {
      await ref.read(jobsRepositoryProvider).deleteJob(job.id);
      ref.invalidate(myPostedJobsStreamProvider);
      ref.invalidate(activeJobsStreamProvider);
      if (context.mounted) {
        showMndSnackBar(
          context,
          'Job post deleted.',
          variant: MndSnackBarVariant.success,
        );
        context.pop();
      }
    } catch (e) {
      if (context.mounted) {
        showMndSnackBar(
          context,
          userFacingError(e, fallback: 'Could not delete job.'),
          variant: MndSnackBarVariant.error,
        );
      }
    }
  }

  static Future<void> reportJob(
    BuildContext context,
    WidgetRef ref,
    String jobId,
  ) async {
    final String? reason = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) {
        String value = 'Suspicious or scam';
        return AlertDialog(
          title: const Text('Report job'),
          content: DropdownButtonFormField<String>(
            initialValue: value,
            items: <String>[
              'Suspicious or scam',
              'Duplicate listing',
              'Misleading salary',
              'Other',
            ]
                .map(
                  (String e) =>
                      DropdownMenuItem<String>(value: e, child: Text(e)),
                )
                .toList(),
            onChanged: (String? v) => value = v ?? value,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, value),
              child: const Text('Report'),
            ),
          ],
        );
      },
    );
    if (reason == null) {
      return;
    }
    try {
      await ref.read(jobsRepositoryProvider).reportJob(
            jobId: jobId,
            reason: reason,
          );
      if (context.mounted) {
        showMndSnackBar(
          context,
          'Report submitted. Thank you.',
          variant: MndSnackBarVariant.success,
        );
      }
    } catch (e) {
      if (context.mounted) {
        showMndSnackBar(
          context,
          userFacingError(e, fallback: 'Could not submit your report.'),
          variant: MndSnackBarVariant.error,
        );
      }
    }
  }
}

class _OwnerLaborCountCard extends ConsumerStatefulWidget {
  const _OwnerLaborCountCard({required this.job});

  final JobListing job;

  @override
  ConsumerState<_OwnerLaborCountCard> createState() =>
      _OwnerLaborCountCardState();
}

class _OwnerLaborCountCardState extends ConsumerState<_OwnerLaborCountCard> {
  bool _updating = false;

  Future<void> _setCount(int count) async {
    if (count < 0 || count > JobConstants.maxLaborCount || _updating) {
      return;
    }
    setState(() => _updating = true);
    try {
      await ref.read(jobsRepositoryProvider).updateLaborCount(
            jobId: widget.job.id,
            newCount: count,
          );
      if (mounted) {
        showMndSnackBar(
          context,
          count == 0
              ? 'Positions marked as filled!'
              : 'Vacancies updated to $count',
          variant: MndSnackBarVariant.success,
        );
      }
    } catch (e) {
      if (mounted) {
        showMndSnackBar(
          context,
          userFacingError(e, fallback: 'Could not update vacancies.'),
          variant: MndSnackBarVariant.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _updating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int count = widget.job.availableLaborCount;

    return MndPremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.people_alt_outlined,
                color: AppColors.brandPrimary,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Manage Vacancies',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (count == 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Filled',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Found an employee? Tap "-" to reduce openings. When 0, the job is marked filled.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.3,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.homeMutedFill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  count == 0 ? '0 (Positions filled)' : '$count needed',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: count == 0
                        ? AppColors.textSecondary
                        : AppColors.brandPrimary,
                  ),
                ),
                Row(
                  children: <Widget>[
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      color: count > 0 ? AppColors.textPrimary : Colors.grey,
                      onPressed: count > 0 && !_updating
                          ? () => _setCount(count - 1)
                          : null,
                      tooltip: 'Decrease openings',
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      color: AppColors.brandPrimary,
                      onPressed: count < JobConstants.maxLaborCount && !_updating
                          ? () => _setCount(count + 1)
                          : null,
                      tooltip: 'Increase openings',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: MndPremiumCard(
        borderRadius: AppColors.cardRadiusMd,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.15,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: textTheme.bodyMedium?.copyWith(
                height: 1.45,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom action bar for job detail — use in scaffold bottomNavigationBar.
class JobDetailActionBar extends ConsumerWidget {
  const JobDetailActionBar({required this.job, super.key});

  final JobListing job;

  Future<void> _launchUri(Uri uri) async {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw StateError('Could not open link');
    }
  }

  Widget _barShell({required Widget child}) {
    return Material(
      color: Colors.white,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool isOwner = ref.watch(isJobOwnerProvider(job));
    final String? myStatus =
        ref.watch(myApplicationStatusForJobProvider(job.id));
    final bool alreadyApplied = myStatus != null;
    final profile = ref.watch(customerProfileStreamProvider).valueOrNull;
    final bool profileReady = profile?.isProfileComplete ?? false;

    if (!job.isActive || job.isExpired) {
      return _barShell(
        child: Text(
          job.isPending
              ? 'This job is awaiting admin approval'
              : (job.isExpired
                  ? 'This listing has expired'
                  : 'This job is not accepting applications'),
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      );
    }

    if (isOwner) {
      return _barShell(
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => context.push(
              '${AppRoutes.customerJobs}/${job.id}/applications',
            ),
            icon: const Icon(Icons.people_outline_rounded),
            label: const Text('View applicants'),
          ),
        ),
      );
    }

    if (job.isFilled) {
      return _barShell(
        child: Text(
          'All vacancies for this job have been filled',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
      );
    }

    if (!profileReady) {
      return _barShell(
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => context.push(AppRoutes.customerEditProfile),
            icon: const Icon(Icons.person_outline_rounded),
            label: const Text('Complete profile to apply'),
          ),
        ),
      );
    }

    return _barShell(
      child: Row(
        children: <Widget>[
          Expanded(
            child: FilledButton(
              onPressed: alreadyApplied
                  ? null
                  : () => showJobQuickApplySheet(context, ref, job),
              child: Text(
                alreadyApplied
                    ? JobApplicationStatus.label(myStatus)
                    : 'Apply now',
              ),
            ),
          ),
          if (job.whatsapp != null && job.whatsapp!.isNotEmpty) ...<Widget>[
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'WhatsApp',
              onPressed: () {
                final String digits =
                    job.whatsapp!.replaceAll(RegExp(r'\D'), '');
                _launchUri(Uri.parse('https://wa.me/$digits'));
              },
              icon: const Icon(Icons.chat_rounded),
            ),
          ],
          if (job.contactPhone.isNotEmpty) ...<Widget>[
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'Call',
              onPressed: () =>
                  _launchUri(Uri.parse('tel:${job.contactPhone}')),
              icon: const Icon(Icons.phone_rounded),
            ),
          ],
        ],
      ),
    );
  }
}
