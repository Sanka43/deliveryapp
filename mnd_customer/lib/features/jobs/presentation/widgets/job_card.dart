import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_delivery_app/app/providers/firebase_providers.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/constants/app_routes.dart';
import 'package:mnd_delivery_app/core/utils/user_facing_error.dart';
import 'package:mnd_delivery_app/core/widgets/home/mnd_pressable.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_network_image.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_snackbar.dart';
import 'package:mnd_delivery_app/core/widgets/sign_in_required_prompt.dart';
import 'package:mnd_delivery_app/features/auth/presentation/providers/guest_browsing_provider.dart';
import 'package:mnd_delivery_app/features/customer/domain/entities/customer_profile.dart';
import 'package:mnd_delivery_app/features/customer/presentation/providers/customer_profile_provider.dart';
import 'package:mnd_delivery_app/features/jobs/domain/entities/job_listing.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/providers/jobs_providers.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/job_quick_apply_sheet.dart';

Future<void> _toggleJobSave(
  BuildContext context,
  WidgetRef ref,
  String jobId,
) async {
  final bool guest = ref.read(guestBrowsingProvider);
  if (guest || ref.read(firebaseAuthProvider).currentUser == null) {
    if (context.mounted) {
      showMndSnackBar(
        context,
        'Sign in to save jobs',
        variant: MndSnackBarVariant.warning,
      );
      navigateToSignIn(ref, context, redirectTo: AppRoutes.customerJobs);
    }
    return;
  }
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
}

/// Job listing card — upgraded to match the design prototype.
class JobCard extends ConsumerWidget {
  const JobCard({
    required this.job,
    this.compact = false,
    this.isUrgentStyle = false,
    super.key,
  });

  static const double compactWidth = 270;
  static const double compactHeight = 176;

  final JobListing job;
  final bool compact;
  final bool isUrgentStyle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Select only this card's saved flag so toggling one job doesn't rebuild
    // every visible card.
    final bool saved = ref.watch(
      savedJobIdsProvider.select(
        (AsyncValue<Set<String>> v) => v.valueOrNull?.contains(job.id) ?? false,
      ),
    );
    final bool isBooked = ref.watch(isJobBookedForMeProvider(job.id));
    final bool hasApplied = ref.watch(hasAppliedToJobLiveProvider(job.id));

    return MndPressable(
      onTap: () => context.push('${AppRoutes.customerJobDetail}/${job.id}'),
      scale: 0.98,
      child: compact
          ? (isUrgentStyle
              ? _UrgentCarouselCard(
                  job: job,
                  saved: saved,
                  isBooked: isBooked,
                  hasApplied: hasApplied,
                )
              : _LatestCarouselCard(
                  job: job,
                  saved: saved,
                  isBooked: isBooked,
                  hasApplied: hasApplied,
                ))
          : _FullJobCard(
              job: job,
              saved: saved,
              isBooked: isBooked,
              hasApplied: hasApplied,
            ),
    );
  }
}

/// ── Urgent Carousel Card (280px) ──
class _UrgentCarouselCard extends ConsumerWidget {
  const _UrgentCarouselCard({
    required this.job,
    required this.saved,
    required this.isBooked,
    required this.hasApplied,
  });

  final JobListing job;
  final bool saved;
  final bool isBooked;
  final bool hasApplied;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      width: 280,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEADFC8), width: 0.8),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: _WithPhoto(
        job: job,
        width: 280 - 28,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            // Top Row: Vacancies Badge + Bookmark
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFDAD6),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Color(0xFFBA1A1A),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        job.availableLaborCount > 1
                            ? '${job.availableLaborCount} Vacancies'
                            : 'Urgent Hiring',
                        style: const TextStyle(
                          color: Color(0xFFBA1A1A),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
                _SaveIconButton(
                  saved: saved,
                  onTap: () => _toggleJobSave(context, ref, job.id),
                ),
              ],
            ),

            // Middle: Title, Company & Distance
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  job.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF2E0A00),
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${job.companyName} • ${job.location}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF7A6A63),
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  job.type,
                  style: const TextStyle(
                    color: Color(0xFF2E0A00),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),

            // Bottom: Monthly Salary & Apply Action
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Monthly Salary',
                      style: TextStyle(
                        color: Color(0xFF7A6A63),
                        fontSize: 10.5,
                      ),
                    ),
                    Text(
                      job.salary.isEmpty ? 'Negotiable' : job.salary,
                      style: const TextStyle(
                        color: Color(0xFF2E0A00),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  height: 34,
                  child: FilledButton(
                    onPressed: (hasApplied || isBooked)
                        ? null
                        : () => showJobQuickApplySheet(context, ref, job),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brandPrimary,
                      disabledBackgroundColor: const Color(0xFFFFF6D6),
                      disabledForegroundColor: const Color(0xFF7A6A63),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      hasApplied ? 'Applied' : (isBooked ? 'Booked' : 'Apply'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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

/// ── Latest Carousel Card (home rail) ──
class _LatestCarouselCard extends ConsumerWidget {
  const _LatestCarouselCard({
    required this.job,
    required this.saved,
    required this.isBooked,
    required this.hasApplied,
  });

  final JobListing job;
  final bool saved;
  final bool isBooked;
  final bool hasApplied;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool hasLocation = job.location.trim().isNotEmpty;
    final bool done = hasApplied || isBooked;

    return Container(
      width: 284,
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEADFC8), width: 0.8),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x0F2E0A00),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: _WithPhoto(
        job: job,
        width: 284 - 22,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            // Header: logo · title + company · bookmark.
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                _CompanyAvatar(job: job, size: 42),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        job.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF2E0A00),
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        job.companyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF7A6A63),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                _SaveIconButton(
                  saved: saved,
                  onTap: () => _toggleJobSave(context, ref, job.id),
                ),
              ],
            ),

            // Meta chips: posted · location · type.
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Row(
                children: <Widget>[
                  _MetaChip(
                    icon: Icons.schedule_rounded,
                    label: job.postedAgo,
                  ),
                  if (hasLocation) ...<Widget>[
                    const SizedBox(width: 6),
                    Flexible(
                      child: _MetaChip(
                        icon: Icons.location_on_rounded,
                        label: job.location,
                      ),
                    ),
                  ],
                  const SizedBox(width: 6),
                  _MetaChip(
                    label: job.type,
                    bg: const Color(0xFFFFF6D6),
                    fg: const Color(0xFF2E0A00),
                  ),
                ],
              ),
            ),

            // Footer: salary · apply.
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Text(
                          'Salary',
                          style: TextStyle(
                            color: Color(0xFF7A6A63),
                            fontSize: 10.5,
                          ),
                        ),
                        Text(
                          job.salary.isEmpty ? 'Negotiable' : job.salary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.brandPrimaryDark,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 34,
                    child: FilledButton(
                      onPressed: done
                          ? null
                          : () => showJobQuickApplySheet(context, ref, job),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.brandPrimary,
                        disabledBackgroundColor: const Color(0xFFD1FAE5),
                        disabledForegroundColor: const Color(0xFF065F46),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        hasApplied
                            ? 'Applied'
                            : (isBooked ? 'Booked' : 'Apply'),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Height of the photo strip shown on carousel cards that have a job photo.
const double kJobCardPhotoHeight = 78;

/// Prepends the job's uploaded photo (if any) to a compact carousel card.
class _WithPhoto extends StatelessWidget {
  const _WithPhoto({
    required this.job,
    required this.width,
    required this.child,
  });

  final JobListing job;
  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final String photo = (job.imageUrl ?? '').trim();
    if (photo.isEmpty) {
      return child;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        RepaintBoundary(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: MndNetworkImage(
              imageUrl: photo,
              width: width,
              height: kJobCardPhotoHeight,
              fit: BoxFit.cover,
              showWatermarkOnError: false,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(child: child),
      ],
    );
  }
}

/// Small rounded info chip used on the home job card.
class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.label,
    this.icon,
    this.bg = const Color(0xFFF7F0DC),
    this.fg = const Color(0xFF4A3A33),
  });

  final String label;
  final IconData? icon;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// ── Full Stacked Card (Feed View) ──
class _FullJobCard extends ConsumerWidget {
  const _FullJobCard({
    required this.job,
    required this.saved,
    required this.isBooked,
    required this.hasApplied,
  });

  final JobListing job;
  final bool saved;
  final bool isBooked;
  final bool hasApplied;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String banner = (job.imageUrl ?? '').trim();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEADFC8), width: 0.8),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Job photo uploaded with the post.
          if (banner.isNotEmpty) ...<Widget>[
            RepaintBoundary(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: MndNetworkImage(
                  imageUrl: banner,
                  width: MediaQuery.sizeOf(context).width - 64,
                  height: 140,
                  fit: BoxFit.cover,
                  showWatermarkOnError: false,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          // Top Row: Avatar + Title + Company + Bookmark
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _CompanyAvatar(job: job, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      job.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF2E0A00),
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      job.companyName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF7A6A63),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              _SaveIconButton(
                saved: saved,
                onTap: () => _toggleJobSave(context, ref, job.id),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Location Row
          Row(
            children: <Widget>[
              const Icon(
                Icons.location_on_rounded,
                size: 14,
                color: Color(0xFF2E0A00),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  job.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF7A6A63),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Badges Wrap
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              _BadgeChip(
                label: job.type,
                backgroundColor: const Color(0xFFFFF6D6),
                textColor: const Color(0xFF2E0A00),
              ),
              if (job.urgent)
                const _BadgeChip(
                  label: 'Urgent hiring',
                  backgroundColor: Color(0xFFFFDAD6),
                  textColor: Color(0xFFBA1A1A),
                ),
              if (job.availableLaborCount > 0)
                _BadgeChip(
                  label: '${job.availableLaborCount} positions',
                  backgroundColor: const Color(0xFFD3E3FF),
                  textColor: const Color(0xFF2E0A00),
                ),
              if (hasApplied)
                const _BadgeChip(
                  label: 'Applied',
                  icon: Icons.check_rounded,
                  backgroundColor: Color(0xFFD1FAE5),
                  textColor: Color(0xFF065F46),
                ),
              if (isBooked)
                const _BadgeChip(
                  label: 'Interview Booked',
                  icon: Icons.event_available_rounded,
                  backgroundColor: Color(0xFFE0E7FF),
                  textColor: Color(0xFF4A1A0A),
                ),
            ],
          ),
          const SizedBox(height: 14),

          // Bottom: Compensation & Apply Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Compensation',
                    style: TextStyle(
                      color: Color(0xFF7A6A63),
                      fontSize: 11,
                    ),
                  ),
                  Text(
                    job.salary.isEmpty ? 'Negotiable' : job.salary,
                    style: const TextStyle(
                      color: Color(0xFF2E0A00),
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              SizedBox(
                height: 38,
                child: FilledButton(
                  onPressed: (hasApplied || isBooked)
                      ? null
                      : () => showJobQuickApplySheet(context, ref, job),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brandPrimary,
                    disabledBackgroundColor: const Color(0xFFFFF6D6),
                    disabledForegroundColor: const Color(0xFF7A6A63),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    hasApplied ? 'Applied' : (isBooked ? 'View Slip' : 'Apply'),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// ── Badge Chip Helper ──
class _BadgeChip extends StatelessWidget {
  const _BadgeChip({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.icon,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 13, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// ── Save Bookmark Icon Button ──
class _SaveIconButton extends StatelessWidget {
  const _SaveIconButton({required this.saved, required this.onTap});

  final bool saved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(
        saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
        size: 22,
        color: saved ? AppColors.brandPrimary : const Color(0xFF7A6A63),
      ),
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      tooltip: saved ? 'Remove bookmark' : 'Bookmark job',
    );
  }
}

/// ── Company Avatar Box ──
class _CompanyAvatar extends ConsumerWidget {
  const _CompanyAvatar({required this.job, required this.size});

  final JobListing job;
  final double size;

  String get _initials {
    final List<String> parts = job.companyName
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String? logo = job.logoUrl?.trim();
    if (logo == null || logo.isEmpty) {
      logo = job.imageUrl?.trim();
    }

    // Fallback: If not stored on job document yet, check if the current user is the poster
    if (logo == null || logo.isEmpty) {
      final User? user = ref.watch(firebaseAuthProvider).currentUser;
      if (user != null && user.uid == job.userId) {
        final CustomerProfile? profile =
            ref.watch(customerProfileStreamProvider).valueOrNull;
        final String? posterPhoto =
            profile?.employerLogoUrl ?? profile?.photoUrl;
        if (posterPhoto != null && posterPhoto.trim().isNotEmpty) {
          logo = posterPhoto.trim();
        }
      }
    }

    final bool hasLogo = logo != null && logo.isNotEmpty;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF2E0A00),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasLogo
          ? MndNetworkImage(imageUrl: logo, fit: BoxFit.cover)
          : Center(
              child: Text(
                _initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  letterSpacing: -0.5,
                ),
              ),
            ),
    );
  }
}
