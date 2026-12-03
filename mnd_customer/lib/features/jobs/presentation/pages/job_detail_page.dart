import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/constants/app_routes.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/core/utils/user_facing_error.dart';
import 'package:mnd_delivery_app/core/widgets/home/mnd_premium_card.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_network_image.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_page_app_bar.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_snackbar.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_theme.dart';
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
        backgroundColor: _kPageBg,
        appBar: mndPageAppBar(title: 'Job'),
        body: const JobsLoadingState(message: 'Loading job…'),
      ),
      error: (Object e, _) => Scaffold(
        backgroundColor: _kPageBg,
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
            backgroundColor: _kPageBg,
            appBar: mndPageAppBar(title: 'Job'),
            body: const JobsEmptyState(
              message: 'Job not found',
              icon: Icons.work_off_outlined,
            ),
          );
        }
        final bool isOwner = ref.watch(isJobOwnerProvider(job));

        final List<Widget> actions = <Widget>[
          if (isOwner) ...<Widget>[
            _CircleAction(
              icon: Icons.edit_outlined,
              tooltip: 'Edit job',
              onTap: () => context.push(AppRoutes.customerPostJob, extra: job),
            ),
            _CircleAction(
              icon: Icons.delete_outline_rounded,
              color: const Color(0xFFFF8A80),
              tooltip: 'Delete job',
              onTap: () => _JobDetailBody.deleteJob(context, ref, job),
            ),
          ] else ...<Widget>[
            _SaveAction(jobId: job.id),
            PopupMenuButton<String>(
              tooltip: 'More',
              onSelected: (String v) async {
                if (v == 'report') {
                  await _JobDetailBody.reportJob(context, ref, job.id);
                }
              },
              itemBuilder: (_) => const <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'report',
                  child: Text('Report job'),
                ),
              ],
              child: const _CircleShell(
                child: Icon(
                  Icons.more_horiz_rounded,
                  size: 20,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ];

        return Scaffold(
          backgroundColor: Colors.white,
          bottomNavigationBar: JobDetailActionBar(job: job),
          body: _JobDetailBody(job: job, actions: actions),
        );
      },
    );
  }
}

const Color _kPageBg = Color(0xFFFFFBF0);
const Color _kInk = Color(0xFF2E0A00);
const Color _kMuted = Color(0xFF7A6A63);
const Color _kLine = Color(0xFFEADFC8);

class _CircleShell extends StatelessWidget {
  const _CircleShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}

/// Bookmark button — watches only "is this job saved", so toggling it
/// rebuilds this button instead of the whole page.
class _SaveAction extends ConsumerWidget {
  const _SaveAction({required this.jobId});

  final String jobId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isSaved = ref.watch(
      savedJobIdsProvider.select(
        (AsyncValue<Set<String>> v) => v.valueOrNull?.contains(jobId) ?? false,
      ),
    );
    return _CircleAction(
      icon: isSaved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
      color: isSaved ? AppColors.brandPrimary : null,
      tooltip: isSaved ? 'Remove bookmark' : 'Bookmark job',
      onTap: () async {
        try {
          await ref.read(jobsRepositoryProvider).toggleSaveJob(jobId);
        } catch (e) {
          if (context.mounted) {
            showMndSnackBar(
              context,
              userFacingError(e, fallback: 'Could not update saved jobs.'),
              variant: MndSnackBarVariant.error,
            );
          }
        }
      },
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.color,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: _CircleShell(
          child: Icon(icon, size: 20, color: color ?? Colors.white),
        ),
      ),
    );
  }
}

class _JobDetailBody extends ConsumerWidget {
  const _JobDetailBody({required this.job, required this.actions});

  final JobListing job;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final double bottomClearance = MediaQuery.paddingOf(context).bottom + 24;
    final bool isOwner = ref.watch(isJobOwnerProvider(job));
    // Only the owner needs their own logo as a fallback; select the single
    // string so unrelated profile updates don't rebuild the page.
    final String? userPhoto = isOwner
        ? ref.watch(
            customerProfileStreamProvider.select((v) {
              final p = v.valueOrNull;
              return p?.employerLogoUrl ?? p?.photoUrl;
            }),
          )
        : null;
    final String? banner = (job.imageUrl != null && job.imageUrl!.isNotEmpty)
        ? job.imageUrl
        : null;
    final String? displayLogo =
        (job.logoUrl != null && job.logoUrl!.trim().isNotEmpty)
            ? job.logoUrl!.trim()
            : (banner ?? userPhoto);
    final String salary = job.salary.isNotEmpty ? job.salary : 'Negotiable';
    final String where =
        job.location.isEmpty ? (job.remote ? 'Remote' : '—') : job.location;

    final double top = MediaQuery.paddingOf(context).top;
    final DateTime? deadline = job.effectiveDeadline;
    final int? daysLeft = deadline?.difference(DateTime.now()).inDays;
    final bool closingSoon = daysLeft != null && daysLeft <= 3;
    final String deadlineText = deadline == null
        ? 'Open until filled'
        : (daysLeft != null && daysLeft <= 0
            ? 'Closes today'
            : _formatDate(deadline));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: CustomScrollView(
        physics: const ClampingScrollPhysics(),
        slivers: <Widget>[
          // ── Hero header ──
          SliverToBoxAdapter(
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[Color(0xFF2E0A00), _kHeaderEnd],
                ),
              ),
              child: Stack(
                children: <Widget>[
                  // Soft decorative glows.
                  Positioned(
                    right: -60,
                    top: -40,
                    child: Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.brandPrimary.withValues(alpha: 0.22),
                      ),
                    ),
                  ),
                  Positioned(
                    left: -40,
                    bottom: -70,
                    child: Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.05),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      top + 10,
                      AppSpacing.md,
                      26,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            RidesRoundButton(
                              icon: Icons.arrow_back_rounded,
                              tooltip: 'Back',
                              onTap: () => context.canPop()
                                  ? context.pop()
                                  : context.go(AppRoutes.customerJobs),
                            ),
                            const Spacer(),
                            ...actions,
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: <Widget>[
                            Container(
                              width: 64,
                              height: 64,
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                gradient: AppColors.brandGradient,
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: displayLogo != null &&
                                        displayLogo.isNotEmpty
                                    ? MndNetworkImage(
                                        imageUrl: displayLogo,
                                        width: 60,
                                        height: 60,
                                        fit: BoxFit.cover,
                                      )
                                    : Center(
                                        child: Text(
                                          _companyInitials(job.companyName),
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                            color: _kInk,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'HIRING',
                                    style: TextStyle(
                                      color: AppColors.brandPrimary
                                          .withValues(alpha: 0.95),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: <Widget>[
                                      Flexible(
                                        child: Text(
                                          job.companyName,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style:
                                              textTheme.titleMedium?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      if (job.verified) ...<Widget>[
                                        const SizedBox(width: 6),
                                        const Icon(
                                          Icons.verified_rounded,
                                          size: 18,
                                          color: Color(0xFF4FC3F7),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    job.title,
                                    style: textTheme.headlineSmall?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.6,
                                      height: 1.12,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: <Widget>[
                                      _Pill(
                                        label: job.type,
                                        bg: Colors.white
                                            .withValues(alpha: 0.16),
                                        fg: Colors.white,
                                      ),
                                      if (job.urgent)
                                        const _Pill(
                                          label: 'Urgent hiring',
                                          icon: Icons.bolt_rounded,
                                          bg: Color(0xFFFFDAD6),
                                          fg: Color(0xFFBA1A1A),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (banner != null) ...<Widget>[
                              const SizedBox(width: 14),
                              _JobPhotoCard(imageUrl: banner, title: job.title),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── White sheet (rounded top over the header colour) ──
          SliverToBoxAdapter(
            child: ColoredBox(
              color: _kHeaderEnd,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  bottomClearance,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (isOwner && job.isPending) ...<Widget>[
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(16),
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

                    // Salary hero card.
                    _SalaryCard(
                      salary: salary,
                      vacancies: job.laborCountLabel,
                      filled: job.isFilled,
                    ),
                    const SizedBox(height: 12),

                    // Quick facts.
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: _InfoTile(
                            icon: Icons.schedule_rounded,
                            tint: const Color(0xFF2563EB),
                            label: 'Posted',
                            value: job.postedAgo,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _InfoTile(
                            icon: Icons.event_available_rounded,
                            tint: closingSoon
                                ? const Color(0xFFBA1A1A)
                                : const Color(0xFF16A34A),
                            label:
                                closingSoon ? 'Closing soon' : 'Apply before',
                            value: deadlineText,
                            emphasize: closingSoon,
                          ),
                        ),
                      ],
                    ),
                    if (job.location.isNotEmpty || job.remote) ...<Widget>[
                      const SizedBox(height: 10),
                      _InfoTile(
                        icon: Icons.location_on_rounded,
                        tint: const Color(0xFFEA580C),
                        label: 'Location',
                        value: where,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),

                    _Heading('About this job'),
                    Text(
                      job.description.isEmpty
                          ? 'No description provided.'
                          : job.description,
                      style: textTheme.bodyMedium?.copyWith(
                        height: 1.55,
                        color: const Color(0xFF4A3A33),
                      ),
                    ),

                    if (job.startDate != null ||
                        job.endDate != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.lg),
                      _Heading('Schedule'),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (job.startDate != null)
                            Expanded(
                              child: _InfoTile(
                                icon: Icons.play_circle_rounded,
                                tint: const Color(0xFF16A34A),
                                label: 'Starts',
                                value: _formatDate(job.startDate!),
                              ),
                            ),
                          if (job.startDate != null && job.endDate != null)
                            const SizedBox(width: 10),
                          if (job.endDate != null)
                            Expanded(
                              child: _InfoTile(
                                icon: Icons.flag_rounded,
                                tint: const Color(0xFF7C3AED),
                                label: 'Ends',
                                value: _formatDate(job.endDate!),
                              ),
                            ),
                        ],
                      ),
                    ],

                    if (job.contactPhone.isNotEmpty ||
                        (job.whatsapp != null &&
                            job.whatsapp!.isNotEmpty)) ...<Widget>[
                      const SizedBox(height: AppSpacing.lg),
                      _Heading('Contact the employer'),
                      if (job.contactPhone.isNotEmpty)
                        _ContactTile(
                          icon: Icons.call_rounded,
                          tint: AppColors.brandPrimaryDark,
                          label: 'Call',
                          value: job.contactPhone,
                          onTap: () =>
                              _openUri(Uri.parse('tel:${job.contactPhone}')),
                        ),
                      if (job.whatsapp != null &&
                          job.whatsapp!.isNotEmpty) ...<Widget>[
                        if (job.contactPhone.isNotEmpty)
                          const SizedBox(height: 8),
                        _ContactTile(
                          icon: Icons.chat_rounded,
                          tint: const Color(0xFF128C7E),
                          label: 'WhatsApp',
                          value: job.whatsapp!,
                          onTap: () => _openUri(
                            Uri.parse(
                                'https://wa.me/${_waDigits(job.whatsapp!)}'),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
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
          style: const TextStyle(fontSize: 14, color: Color(0xFF4A3A33)),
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
                      onPressed:
                          count < JobConstants.maxLaborCount && !_updating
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

/// Large, tappable job photo shown at the top of the detail sheet.
class _JobPhotoCard extends StatelessWidget {
  const _JobPhotoCard({required this.imageUrl, required this.title});

  final String imageUrl;
  final String title;

  void _openViewer(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (BuildContext ctx) => Dialog.fullscreen(
        backgroundColor: Colors.transparent,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: GestureDetector(
                onTap: () => Navigator.pop(ctx),
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: Center(
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.broken_image_outlined,
                        color: Colors.white54,
                        size: 48,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: MediaQuery.paddingOf(ctx).top + 8,
              right: 12,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                tooltip: 'Close',
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const double _size = 112;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Job photo for $title. Tap to enlarge.',
      child: GestureDetector(
        onTap: () => _openViewer(context),
        child: RepaintBoundary(
          child: Container(
            width: _size,
            height: _size,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: AppColors.brandGradient,
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  MndNetworkImage(
                    imageUrl: imageUrl,
                    width: _size,
                    height: _size,
                    fit: BoxFit.cover,
                    showWatermarkOnError: false,
                  ),
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.fullscreen_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: _kInk,
            ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.bg,
    required this.fg,
    this.icon,
  });

  final String label;
  final Color bg;
  final Color fg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

const Color _kHeaderEnd = Color(0xFF5A1E00);

Future<void> _openUri(Uri uri) async {
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    // Nothing to handle: no app can open this link.
  }
}

/// wa.me needs a country code; local Sri Lankan numbers are normalised to 94.
String _waDigits(String raw) {
  final String d = raw.replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('0')) {
    return '94${d.substring(1)}';
  }
  if (d.length == 9) {
    return '94$d';
  }
  return d;
}

class _SalaryCard extends StatelessWidget {
  const _SalaryCard({
    required this.salary,
    required this.vacancies,
    required this.filled,
  });

  final String salary;
  final String vacancies;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.brandPrimary.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Salary',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  salary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.groups_rounded,
                  size: 16,
                  color: filled ? _kMuted : AppColors.brandPrimaryDark,
                ),
                const SizedBox(width: 5),
                Text(
                  vacancies,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: filled ? _kMuted : _kInk,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.tint,
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final IconData icon;
  final Color tint;
  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: emphasize ? 0.1 : 0.06),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 19, color: tint),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: const TextStyle(fontSize: 11, color: _kMuted),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    color: emphasize ? tint : _kInk,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({
    required this.icon,
    required this.tint,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final Color tint;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kLine),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: tint),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      label,
                      style: const TextStyle(fontSize: 11, color: _kMuted),
                    ),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _kInk,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _kMuted),
            ],
          ),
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
      elevation: 12,
      shadowColor: Colors.black.withValues(alpha: 0.12),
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
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                backgroundColor: AppColors.brandPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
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
            IconButton.outlined(
              style: IconButton.styleFrom(
                minimumSize: const Size(50, 50),
                foregroundColor: const Color(0xFF128C7E),
                side: const BorderSide(color: _kLine),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              tooltip: 'WhatsApp',
              onPressed: () {
                _launchUri(
                    Uri.parse('https://wa.me/${_waDigits(job.whatsapp!)}'));
              },
              icon: const Icon(Icons.chat_rounded),
            ),
          ],
          if (job.contactPhone.isNotEmpty) ...<Widget>[
            const SizedBox(width: 8),
            IconButton.outlined(
              style: IconButton.styleFrom(
                minimumSize: const Size(50, 50),
                foregroundColor: AppColors.brandPrimaryDark,
                side: const BorderSide(color: _kLine),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              tooltip: 'Call',
              onPressed: () => _launchUri(Uri.parse('tel:${job.contactPhone}')),
              icon: const Icon(Icons.phone_rounded),
            ),
          ],
        ],
      ),
    );
  }
}
