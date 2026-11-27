import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/constants/app_routes.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/core/widgets/home/mnd_premium_card.dart';
import 'package:mnd_delivery_app/core/widgets/home/mnd_pressable.dart';
import 'package:mnd_delivery_app/core/widgets/home/mnd_section_header.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_page_app_bar.dart';

/// Job-related shortcuts from Profile (kept out of Settings).
class CustomerJobsMenuPage extends ConsumerWidget {
  const CustomerJobsMenuPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final double bottomClearance =
        MediaQuery.paddingOf(context).bottom + AppSpacing.xl;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: mndPageAppBar(title: 'Jobs'),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          bottomClearance,
        ),
        children: <Widget>[
          Text(
            'Find work or hire people for your business.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const MndSectionHeader(title: 'Find work'),
          const SizedBox(height: AppSpacing.sm),
          MndPremiumCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: <Widget>[
                _JobsMenuRow(
                  icon: Icons.work_outline_rounded,
                  title: 'Browse jobs',
                  subtitle: 'Search listings and apply for work',
                  onTap: () => context.push(AppRoutes.customerJobs),
                ),
                const _JobsMenuDivider(),
                _JobsMenuRow(
                  icon: Icons.bookmark_outline_rounded,
                  title: 'Saved jobs',
                  onTap: () => context.push(AppRoutes.customerSavedJobs),
                ),
                const _JobsMenuDivider(),
                _JobsMenuRow(
                  icon: Icons.assignment_outlined,
                  title: 'My applications',
                  subtitle: 'Track applied jobs',
                  onTap: () =>
                      context.push(AppRoutes.customerMyJobApplications),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const MndSectionHeader(title: 'Hire workers'),
          const SizedBox(height: 4),
          Text(
            'Post vacancies and manage applicants.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          MndPremiumCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: <Widget>[
                _JobsMenuRow(
                  icon: Icons.post_add_outlined,
                  title: 'Post a job',
                  subtitle: 'Create a vacancy · Admin approval required',
                  onTap: () => context.push(AppRoutes.customerPostJob),
                ),
                const _JobsMenuDivider(),
                _JobsMenuRow(
                  icon: Icons.business_center_outlined,
                  title: 'My job posts',
                  subtitle: 'Manage posted jobs and update worker count',
                  onTap: () => context.push(AppRoutes.customerMyJobPosts),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _JobsMenuRow extends StatelessWidget {
  const _JobsMenuRow({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return MndPressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 12,
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.homeMutedFill,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppColors.brandPrimary, size: 22),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _JobsMenuDivider extends StatelessWidget {
  const _JobsMenuDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, indent: 56, endIndent: AppSpacing.md);
  }
}
