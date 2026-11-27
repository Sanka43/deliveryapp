import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/constants/app_routes.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/core/widgets/home/home_section_entrance.dart';
import 'package:mnd_delivery_app/core/widgets/home/mnd_pressable.dart';
import 'package:mnd_delivery_app/core/widgets/home/mnd_section_header.dart';
import 'package:mnd_delivery_app/features/jobs/domain/entities/job_listing.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/providers/jobs_providers.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/job_card.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/jobs_horizontal_section.dart';
import 'package:mnd_delivery_app/l10n/generated/app_localizations.dart';

/// Recent jobs horizontal rail for Customer Home.
class HomeJobsSection extends ConsumerWidget {
  const HomeJobsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<JobListing>> jobsAsync =
        ref.watch(activeJobsStreamProvider);
    final AppLocalizations l10n = AppLocalizations.of(context);

    return jobsAsync.when(
      loading: () => HomeSectionEntrance(
        delay: const Duration(milliseconds: 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            MndSectionHeader(
              title: l10n.homeRecentJobsTitle,
              actionLabel: l10n.actionSeeAll,
              onActionTap: () => context.push(AppRoutes.customerJobs),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: JobCard.compactHeight,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 2,
                separatorBuilder: (_, __) =>
                    const SizedBox(width: AppSpacing.sm),
                itemBuilder: (_, __) => Container(
                  width: JobCard.compactWidth,
                  decoration: BoxDecoration(
                    color: AppColors.homeMutedFill,
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      error: (_, __) => _FallbackJobsBanner(l10n: l10n),
      data: (List<JobListing> jobs) {
        if (jobs.isEmpty) {
          return _FallbackJobsBanner(l10n: l10n);
        }

        return HomeSectionEntrance(
          delay: const Duration(milliseconds: 120),
          child: JobsHorizontalSection(
            title: l10n.homeRecentJobsTitle,
            jobs: jobs.take(8).toList(),
            actionLabel: l10n.actionSeeAll,
            onActionTap: () => context.push(AppRoutes.customerJobs),
          ),
        );
      },
    );
  }
}

class _FallbackJobsBanner extends StatelessWidget {
  const _FallbackJobsBanner({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return HomeSectionEntrance(
      delay: const Duration(milliseconds: 120),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.serviceJobs,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: AppColors.accentPurple.withValues(alpha: 0.15),
          ),
        ),
        child: Row(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: AppColors.accentPurple.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.work_outline_rounded,
                size: 26,
                color: AppColors.accentPurple,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.categoryJobs,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.settingsJobsSubtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            MndPressable(
              onTap: () => context.push(AppRoutes.customerJobs),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.accentPurple,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  l10n.actionSeeAll,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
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
