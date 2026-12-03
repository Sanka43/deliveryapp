import 'package:flutter/material.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/features/jobs/domain/entities/job_listing.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/job_card.dart';

/// Horizontal section for Urgent hiring and Latest jobs matching the prototype.
class JobsHorizontalSection extends StatelessWidget {
  const JobsHorizontalSection({
    required this.title,
    required this.jobs,
    this.actionLabel,
    this.onActionTap,
    super.key,
  });

  final String title;
  final List<JobListing> jobs;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  bool get _isUrgent => title.toLowerCase().contains('urgent');

  @override
  Widget build(BuildContext context) {
    if (jobs.isEmpty) {
      return const SizedBox.shrink();
    }

    final String effectiveAction =
        actionLabel ?? (_isUrgent ? 'See ${jobs.length}' : 'See all');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // ── Section Header ──
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Row(
                children: <Widget>[
                  if (_isUrgent)
                    const Icon(
                      Icons.local_fire_department_rounded,
                      color: Color(0xFFBA1A1A),
                      size: 20,
                    )
                  else
                    const Icon(
                      Icons.new_releases_rounded,
                      color: Color(0xFF2E0A00),
                      size: 20,
                    ),
                  const SizedBox(width: 6),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Color(0xFF2E0A00),
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: onActionTap,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Row(
                    children: <Widget>[
                      Text(
                        effectiveAction,
                        style: const TextStyle(
                          color: Color(0xFF2E0A00),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF2E0A00),
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // ── Horizontal Cards Carousel ──
        SizedBox(
          height: (_isUrgent ? 175 : 156) +
              (jobs.any((JobListing j) => (j.imageUrl ?? '').trim().isNotEmpty)
                  ? kJobCardPhotoHeight + 8
                  : 0),
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            scrollDirection: Axis.horizontal,
            itemCount: jobs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (BuildContext context, int index) {
              return JobCard(
                job: jobs[index],
                compact: true,
                isUrgentStyle: _isUrgent,
              );
            },
          ),
        ),
      ],
    );
  }
}
