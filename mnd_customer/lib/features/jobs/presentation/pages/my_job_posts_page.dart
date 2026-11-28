import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/constants/app_routes.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/core/utils/user_facing_error.dart';
import 'package:mnd_delivery_app/core/widgets/home/mnd_premium_card.dart';
import 'package:mnd_delivery_app/core/widgets/home/mnd_pressable.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_network_image.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_page_app_bar.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_snackbar.dart';
import 'package:mnd_delivery_app/features/jobs/domain/entities/job_listing.dart';
import 'package:mnd_delivery_app/features/jobs/domain/job_constants.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/providers/jobs_providers.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/jobs_flow_widgets.dart';

class MyJobPostsPage extends ConsumerStatefulWidget {
  const MyJobPostsPage({super.key});

  @override
  ConsumerState<MyJobPostsPage> createState() => _MyJobPostsPageState();
}

class _MyJobPostsPageState extends ConsumerState<MyJobPostsPage> {
  Future<void> _refresh() async {
    ref.invalidate(myPostedJobsStreamProvider);
    await ref.read(myPostedJobsStreamProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<JobListing>> posts =
        ref.watch(myPostedJobsStreamProvider);
    final double bottomPad =
        MediaQuery.paddingOf(context).bottom + AppSpacing.xl;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: mndPageAppBar(
        title: 'My job posts',
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.post_add_outlined),
            tooltip: 'Post a job',
            onPressed: () => context.push(AppRoutes.customerPostJob),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: AppColors.brandPrimary,
        child: JobsAsyncBody<List<JobListing>>(
          async: posts,
          onRetry: _refresh,
          errorMessage: 'Could not load your job posts',
          data: (List<JobListing> jobs) {
            if (jobs.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: <Widget>[
                  SizedBox(
                    height: MediaQuery.sizeOf(context).height * 0.45,
                    child: JobsEmptyState(
                      message:
                          'You have not posted any jobs yet.\nTap Post a job to create one.',
                      actionLabel: 'Post a job',
                      onAction: () => context.push(AppRoutes.customerPostJob),
                    ),
                  ),
                ],
              );
            }
            return ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                bottomPad,
              ),
              itemCount: jobs.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.sm),
              itemBuilder: (_, int i) => _MyJobPostTile(job: jobs[i]),
            );
          },
        ),
      ),
    );
  }
}

class _MyJobPostTile extends ConsumerWidget {
  const _MyJobPostTile({required this.job});

  final JobListing job;

  void _onTap(BuildContext context) {
    context.push('${AppRoutes.customerJobs}/${job.id}');
  }

  Future<void> _deleteJob(BuildContext context, WidgetRef ref) async {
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AsyncValue<int> countAsync =
        ref.watch(jobApplicationCountProvider(job.id));

    return MndPremiumCard(
      borderRadius: AppColors.cardRadiusMd,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          MndPressable(
            onTap: () => _onTap(context),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            _StatusBadge(status: job.status),
                            const SizedBox(width: 8),
                            Text(
                              job.type,
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          job.title,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          job.laborCountLabel,
                          style: textTheme.bodySmall?.copyWith(
                            color: job.isFilled
                                ? AppColors.warning
                                : AppColors.brandPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Posted ${job.postedAgo}',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if ((job.imageUrl ?? '').trim().isNotEmpty) ...<Widget>[
                    const SizedBox(width: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: MndNetworkImage(
                        imageUrl: job.imageUrl!.trim(),
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        showWatermarkOnError: false,
                      ),
                    ),
                  ],
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      countAsync.when(
                        data: (int n) => _ApplicantBadge(count: n),
                        loading: () => const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        error: (_, __) => const SizedBox.shrink(),
                      ),
                      const SizedBox(height: 8),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF7F0DC)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: <Widget>[
                // 1-Tap View Applicants Action Button
                TextButton.icon(
                  onPressed: () {
                    context.push(
                      '${AppRoutes.customerJobs}/${job.id}/applications',
                    );
                  },
                  icon: const Icon(Icons.people_alt_rounded, size: 16),
                  label: Text(
                    (countAsync.valueOrNull ?? 0) > 0
                        ? 'Applicants (${countAsync.valueOrNull})'
                        : 'Applicants',
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFFF8A00),
                    backgroundColor: const Color(0xFFFFF6D6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () {
                    context.push(AppRoutes.customerPostJob, extra: job);
                  },
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF2E0A00),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: () => _deleteJob(context, ref),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 16,
                    color: Color(0xFFBA1A1A),
                  ),
                  label: const Text(
                    'Delete',
                    style: TextStyle(color: Color(0xFFBA1A1A)),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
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

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String label;

    switch (status) {
      case JobConstants.statusActive:
        bg = AppColors.success.withValues(alpha: 0.12);
        fg = AppColors.success;
        label = 'Live';
        break;
      case JobConstants.statusPending:
        bg = AppColors.warning.withValues(alpha: 0.15);
        fg = AppColors.warning;
        label = 'Pending Approval';
        break;
      case JobConstants.statusRejected:
        bg = AppColors.error.withValues(alpha: 0.12);
        fg = AppColors.error;
        label = 'Rejected';
        break;
      case JobConstants.statusExpired:
      default:
        bg = AppColors.homeMutedFill;
        fg = AppColors.textSecondary;
        label = 'Expired';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ApplicantBadge extends StatelessWidget {
  const _ApplicantBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) {
      return const SizedBox.shrink();
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.brandPrimary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.people_outline_rounded,
            size: 14,
            color: AppColors.brandPrimary,
          ),
          const SizedBox(width: 4),
          Text(
            '$count',
            style: const TextStyle(
              color: AppColors.brandPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
