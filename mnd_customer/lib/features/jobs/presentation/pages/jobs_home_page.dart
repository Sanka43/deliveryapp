import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/constants/app_routes.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/features/customer/presentation/providers/customer_profile_provider.dart';
import 'package:mnd_delivery_app/features/jobs/domain/entities/job_listing.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/providers/jobs_providers.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/job_card.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/jobs_category_chips.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/jobs_flow_widgets.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/jobs_horizontal_section.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/jobs_search_header.dart';

class JobsHomePage extends ConsumerStatefulWidget {
  const JobsHomePage({super.key});

  @override
  ConsumerState<JobsHomePage> createState() => _JobsHomePageState();
}

class _JobsHomePageState extends ConsumerState<JobsHomePage> {
  Future<void> _refresh() async {
    ref.read(activeJobsLimitProvider.notifier).state = 80;
    ref.invalidate(activeJobsStreamProvider);
    ref.invalidate(savedJobIdsProvider);
    ref.invalidate(myJobApplicationsStreamProvider);
    await ref.read(activeJobsStreamProvider.future);
  }

  bool _isFiltered(JobsFilterState filter) {
    return filter.query.isNotEmpty ||
        filter.category != null ||
        filter.jobType != null ||
        filter.remoteOnly ||
        filter.locationLabel != 'Near you' ||
        (filter.minSalary != null && filter.minSalary! > 25000);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<JobListing>> jobsAsync =
        ref.watch(activeJobsStreamProvider);
    final List<JobListing> all = jobsAsync.valueOrNull ?? const <JobListing>[];
    final List<JobListing> filtered = ref.watch(filteredJobsProvider);
    final JobsFilterState filter = ref.watch(jobsFilterProvider);
    final bool filteredMode = _isFiltered(filter);
    final String resultsTitle = filteredMode ? 'Filtered Results' : 'Explore Openings';
    final double bottomPad =
        MediaQuery.paddingOf(context).bottom + AppSpacing.xl;
    final int savedCount =
        ref.watch(savedJobIdsProvider).valueOrNull?.length ?? 0;
    final profile = ref.watch(customerProfileStreamProvider).valueOrNull;
    final String? userPhoto = profile?.employerLogoUrl ?? profile?.photoUrl;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FF),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.95),
            border: const Border(
              bottom: BorderSide(color: Color(0xFFEFF4FF), width: 1),
            ),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x0A001D39),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: <Widget>[
                  // [M] Logo Box
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: const Color(0xFF001D39),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'M',
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Active Jobs',
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0B1C30),
                      letterSpacing: -0.3,
                    ),
                  ),
                  const Spacer(),
                  // Notifications button
                  IconButton(
                    icon: const Icon(Icons.notifications_none_rounded, size: 22),
                    color: const Color(0xFF43474D),
                    splashRadius: 20,
                    tooltip: 'Notifications',
                    onPressed: () {
                      context.push(AppRoutes.customerNotifications);
                    },
                  ),
                  // Employer Profile button
                  InkWell(
                    onTap: () =>
                        context.push(AppRoutes.customerEmployerProfile),
                    borderRadius: BorderRadius.circular(17),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF4FF),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFD3E4FE),
                          width: 1.2,
                        ),
                      ),
                      child: ClipOval(
                        child: userPhoto != null && userPhoto.isNotEmpty
                            ? Image.network(
                                userPhoto,
                                width: 34,
                                height: 34,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.business_rounded,
                                  color: Color(0xFF001D39),
                                  size: 18,
                                ),
                              )
                            : const Icon(
                                Icons.business_rounded,
                                color: Color(0xFF001D39),
                                size: 18,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: AppColors.brandPrimary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: <Widget>[
            // Sub-App Bar (Jobs [Colombo] | Post Job | Saved)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const Text(
                          'Jobs',
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF001D39),
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD3E4FE).withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            filter.locationLabel == 'Near you' ? 'Sri Lanka' : filter.locationLabel,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF215084),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: <Widget>[
                        // Post Job Button
                        InkWell(
                          onTap: () => context.push(AppRoutes.customerPostJob),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            height: 36,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF4FF),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFD3E4FE)),
                            ),
                            child: const Row(
                              children: <Widget>[
                                Icon(
                                  Icons.post_add_rounded,
                                  size: 18,
                                  color: Color(0xFF001D39),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Post Job',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF001D39),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // My Job Posts Button
                        Tooltip(
                          message: 'My Job Posts',
                          child: InkWell(
                            onTap: () =>
                                context.push(AppRoutes.customerMyJobPosts),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF4FF),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFD3E4FE),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.business_center_outlined,
                                size: 19,
                                color: Color(0xFF001D39),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Saved Jobs Button with Badge
                        InkWell(
                          onTap: () => context.push(AppRoutes.customerSavedJobs),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF4FF),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFD3E4FE)),
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              clipBehavior: Clip.none,
                              children: <Widget>[
                                const Icon(
                                  Icons.bookmark_outline_rounded,
                                  size: 20,
                                  color: Color(0xFF001D39),
                                ),
                                if (savedCount > 0)
                                  Positioned(
                                    top: -3,
                                    right: -3,
                                    child: Container(
                                      padding: const EdgeInsets.all(3),
                                      constraints: const BoxConstraints(
                                        minWidth: 16,
                                        minHeight: 16,
                                      ),
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFBA1A1A),
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        '$savedCount',
                                        style: const TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                          height: 1,
                                        ),
                                      ),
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
              ),
            ),

            if (jobsAsync.isLoading && all.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: JobsLoadingState(message: 'Loading active jobs…'),
              )
            else if (jobsAsync.hasError && all.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: JobsErrorState(
                  message: 'Could not load jobs',
                  detail: '${jobsAsync.error}',
                  onRetry: _refresh,
                ),
              )
            else ...<Widget>[
              // Search & Filter Row + Suggestions
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: JobsSearchHeader(),
                ),
              ),

              // Categories Horizontal Bar
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
                sliver: SliverToBoxAdapter(
                  child: JobsCategoryChips(),
                ),
              ),

              if (all.isEmpty)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPad),
                  sliver: const SliverToBoxAdapter(
                    child: JobsEmptyState(
                      message:
                          'No jobs live right now.\nPull down to refresh or check back soon.',
                      icon: Icons.work_off_rounded,
                    ),
                  ),
                )
              else if (filteredMode) ...<Widget>[
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  sliver: SliverToBoxAdapter(
                    child: _JobsCountHeader(
                      title: resultsTitle,
                      count: filtered.length,
                    ),
                  ),
                ),
                if (filtered.isEmpty)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPad),
                    sliver: SliverToBoxAdapter(
                      child: JobsEmptyState(
                        message:
                            'No jobs match your selected filters.\nTry broadening your criteria.',
                        actionLabel: 'Reset Filters',
                        onAction: () {
                          ref.read(jobsFilterProvider.notifier).state =
                              const JobsFilterState();
                        },
                      ),
                    ),
                  )
                else ...<Widget>[
                  _JobsListSliver(jobs: filtered, bottomPad: AppSpacing.sm),
                  _LoadMoreJobsSliver(
                    loadedCount: all.length,
                    isLoading: jobsAsync.isLoading,
                    bottomPad: bottomPad,
                  ),
                ],
              ] else ...<Widget>[
                // Urgent Hiring Carousel Section
                if (urgentJobs(all).isNotEmpty) ...<Widget>[
                  _SoftHorizontal(
                    child: JobsHorizontalSection(
                      title: 'Urgent hiring',
                      jobs: urgentJobs(all),
                    ),
                  ),
                  const _SoftGap(),
                ],

                // Latest Openings Carousel Section
                if (latestJobs(all).isNotEmpty) ...<Widget>[
                  _SoftHorizontal(
                    child: JobsHorizontalSection(
                      title: 'Latest',
                      jobs: latestJobs(all),
                    ),
                  ),
                  const _SoftGap(),
                ],

                // All Jobs / Explore Openings Section
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                  sliver: SliverToBoxAdapter(
                    child: _JobsCountHeader(
                      title: 'Explore Openings',
                      count: filtered.length,
                    ),
                  ),
                ),
                if (filtered.isEmpty)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPad),
                    sliver: const SliverToBoxAdapter(
                      child: JobsEmptyState(
                        message: 'No openings to show right now.',
                      ),
                    ),
                  )
                else ...<Widget>[
                  _JobsListSliver(jobs: filtered, bottomPad: AppSpacing.sm),
                  _LoadMoreJobsSliver(
                    loadedCount: all.length,
                    isLoading: jobsAsync.isLoading,
                    bottomPad: bottomPad,
                  ),
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _JobsCountHeader extends StatelessWidget {
  const _JobsCountHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0B1C30),
            letterSpacing: -0.2,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF4FF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFD3E4FE)),
          ),
          child: Text(
            '$count available',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.brandPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _JobsListSliver extends StatelessWidget {
  const _JobsListSliver({required this.jobs, required this.bottomPad});

  final List<JobListing> jobs;
  final double bottomPad;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPad),
      sliver: SliverList.builder(
        itemCount: jobs.length,
        itemBuilder: (BuildContext context, int index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: JobCard(job: jobs[index]),
          );
        },
      ),
    );
  }
}

class _LoadMoreJobsSliver extends ConsumerWidget {
  const _LoadMoreJobsSliver({
    required this.loadedCount,
    required this.isLoading,
    required this.bottomPad,
  });

  final int loadedCount;
  final bool isLoading;
  final double bottomPad;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final int limit = ref.watch(activeJobsLimitProvider);
    if (loadedCount < limit) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPad),
      sliver: SliverToBoxAdapter(
        child: Center(
          child: TextButton(
            onPressed: isLoading
                ? null
                : () => ref.read(activeJobsLimitProvider.notifier).state =
                    limit + 80,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.brandPrimary,
              textStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            child: isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.brandPrimary,
                    ),
                  )
                : const Text('Load more jobs'),
          ),
        ),
      ),
    );
  }
}

class _SoftHorizontal extends StatelessWidget {
  const _SoftHorizontal({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverToBoxAdapter(child: child),
    );
  }
}

class _SoftGap extends StatelessWidget {
  const _SoftGap();

  @override
  Widget build(BuildContext context) {
    return const SliverToBoxAdapter(child: SizedBox(height: 14));
  }
}
