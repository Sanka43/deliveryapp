import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_delivery_app/core/utils/user_facing_error.dart';
import 'package:mnd_delivery_app/core/widgets/home/mnd_premium_card.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_page_app_bar.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_snackbar.dart';
import 'package:mnd_delivery_app/features/jobs/domain/entities/job_application.dart';
import 'package:mnd_delivery_app/features/jobs/domain/entities/job_listing.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/providers/jobs_providers.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/job_application_card.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/jobs_flow_widgets.dart';

class JobApplicationsPage extends ConsumerStatefulWidget {
  const JobApplicationsPage({required this.jobId, super.key});

  final String jobId;

  @override
  ConsumerState<JobApplicationsPage> createState() =>
      _JobApplicationsPageState();
}

class _JobApplicationsPageState extends ConsumerState<JobApplicationsPage> {
  int _selectedFilterIndex =
      0; // 0: All, 1: Selected, 2: Shortlisted, 3: Pending

  Future<void> _refresh() async {
    ref.invalidate(jobApplicationsStreamProvider(widget.jobId));
    ref.invalidate(jobDetailStreamProvider(widget.jobId));
    await ref.read(jobApplicationsStreamProvider(widget.jobId).future);
  }

  Future<void> _confirmAndSetStatus(
    BuildContext context,
    JobApplication applicant,
    String newStatus,
  ) async {
    if (newStatus == JobApplicationStatus.booked) {
      final bool? confirm = await showDialog<bool>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Select ${applicant.applicantName}?',
            style: const TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          content: Text(
            'Mark ${applicant.applicantName} as Selected for this job? They will receive an instant notification.',
            style: const TextStyle(fontSize: 14, color: Color(0xFF4A3A33)),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFF8A00),
                foregroundColor: const Color(0xFFFFCE04),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirm Selection'),
            ),
          ],
        ),
      );

      if (confirm != true) {
        return;
      }
    }

    try {
      await ref.read(jobsRepositoryProvider).updateApplicationStatus(
            applicationId: applicant.id,
            status: newStatus,
          );
      if (!mounted) return;
      final String msg = newStatus == JobApplicationStatus.booked
          ? '${applicant.applicantName} selected! Candidate has been notified.'
          : (newStatus == JobApplicationStatus.shortlisted
              ? 'Candidate shortlisted'
              : 'Application updated');
      showMndSnackBar(this.context, msg, variant: MndSnackBarVariant.success);
    } catch (e) {
      if (!mounted) return;
      showMndSnackBar(
        this.context,
        userFacingError(e, fallback: 'Could not update this application.'),
        variant: MndSnackBarVariant.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<JobListing?> jobAsync =
        ref.watch(jobDetailStreamProvider(widget.jobId));
    final AsyncValue<List<JobApplication>> appsAsync =
        ref.watch(jobApplicationsStreamProvider(widget.jobId));

    return Scaffold(
      backgroundColor: const Color(0xFFFFFBF0),
      appBar: mndPageAppBar(title: 'Applicants'),
      body: jobAsync.when(
        loading: () => const JobsLoadingState(),
        error: (_, __) => JobsErrorState(
          message: 'Could not load job',
          onRetry: _refresh,
        ),
        data: (JobListing? job) {
          if (job == null) {
            return const JobsEmptyState(
              message: 'Job not found',
              icon: Icons.work_off_outlined,
            );
          }
          final bool isOwner = ref.watch(isJobOwnerProvider(job));
          if (!isOwner) {
            return const JobsEmptyState(
              message: 'Only the job poster can view applicants.',
              icon: Icons.lock_outline_rounded,
            );
          }

          return appsAsync.when(
            loading: () => const JobsLoadingState(),
            error: (Object e, _) => JobsErrorState(
              message: 'Could not load applicants',
              detail: userFacingError(
                e,
                fallback: 'Could not load applicants. Please try again.',
              ),
              onRetry: _refresh,
            ),
            data: (List<JobApplication> apps) {
              final List<JobApplication> selectedApps =
                  apps.where((JobApplication a) => a.isBooked).toList();
              final List<JobApplication> shortlistedApps =
                  apps.where((JobApplication a) => a.isShortlisted).toList();
              final List<JobApplication> pendingApps = apps
                  .where((JobApplication a) =>
                      !a.isBooked && !a.isShortlisted && !a.isRejected)
                  .toList();

              final bool canBookMore =
                  job.hasBookingSlotsOpen(selectedApps.length);

              // Filtered list based on selected tab
              final List<JobApplication> displayApps =
                  switch (_selectedFilterIndex) {
                1 => selectedApps,
                2 => shortlistedApps,
                3 => pendingApps,
                _ => apps,
              };

              return RefreshIndicator(
                onRefresh: _refresh,
                color: const Color(0xFFFF8A00),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  children: <Widget>[
                    // ── Job Summary Card ──
                    MndPremiumCard(
                      borderRadius: 16,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      job.title,
                                      style: const TextStyle(
                                        fontFamily: 'Plus Jakarta Sans',
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF2E0A00),
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${job.companyName} • ${job.type}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: Color(0xFF7A6A63),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Slots Pill
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: canBookMore
                                      ? const Color(0xFFFFF6D6)
                                      : const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: canBookMore
                                        ? const Color(0xFFFFF6D6)
                                        : const Color(0xFF86EFAC),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      canBookMore
                                          ? Icons.people_outline_rounded
                                          : Icons.check_circle_rounded,
                                      size: 14,
                                      color: canBookMore
                                          ? const Color(0xFFFF8A00)
                                          : const Color(0xFF15803D),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${selectedApps.length}/${job.availableLaborCount} Selected',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: canBookMore
                                            ? const Color(0xFFFF8A00)
                                            : const Color(0xFF15803D),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          // Progress Bar
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: job.availableLaborCount > 0
                                  ? (selectedApps.length /
                                          job.availableLaborCount)
                                      .clamp(0.0, 1.0)
                                  : 0.0,
                              minHeight: 6,
                              backgroundColor: const Color(0xFFFFF6D6),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                canBookMore
                                    ? const Color(0xFFFF8A00)
                                    : const Color(0xFF16A34A),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            canBookMore
                                ? 'Select up to ${job.availableLaborCount - selectedApps.length} more candidate${(job.availableLaborCount - selectedApps.length) == 1 ? '' : 's'}.'
                                : 'All ${job.availableLaborCount} vacancy slots filled.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF7A6A63),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // ── Filter Chips Row ──
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: <Widget>[
                          _FilterTabChip(
                            label: 'All (${apps.length})',
                            isSelected: _selectedFilterIndex == 0,
                            onTap: () =>
                                setState(() => _selectedFilterIndex = 0),
                          ),
                          const SizedBox(width: 8),
                          _FilterTabChip(
                            label: 'Selected (${selectedApps.length})',
                            isSelected: _selectedFilterIndex == 1,
                            onTap: () =>
                                setState(() => _selectedFilterIndex = 1),
                          ),
                          const SizedBox(width: 8),
                          _FilterTabChip(
                            label: 'Shortlisted (${shortlistedApps.length})',
                            isSelected: _selectedFilterIndex == 2,
                            onTap: () =>
                                setState(() => _selectedFilterIndex = 2),
                          ),
                          const SizedBox(width: 8),
                          _FilterTabChip(
                            label: 'Pending (${pendingApps.length})',
                            isSelected: _selectedFilterIndex == 3,
                            onTap: () =>
                                setState(() => _selectedFilterIndex = 3),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // ── Candidate Cards List ──
                    if (displayApps.isEmpty) ...<Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        alignment: Alignment.center,
                        child: Column(
                          children: <Widget>[
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF6D6),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(
                                Icons.people_outline_rounded,
                                color: Color(0xFFFF8A00),
                                size: 28,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _selectedFilterIndex == 0
                                  ? 'No applications yet'
                                  : 'No candidates in this filter',
                              style: const TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: Color(0xFF2E0A00),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _selectedFilterIndex == 0
                                  ? 'Share your job post to attract qualified candidates.'
                                  : 'Switch tabs to see all applications.',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF7A6A63),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ] else ...<Widget>[
                      ...displayApps.map(
                        (JobApplication a) => JobApplicationCard(
                          application: a,
                          showEmployerActions: true,
                          canBook: canBookMore,
                          onBook: () => _confirmAndSetStatus(
                            context,
                            a,
                            JobApplicationStatus.booked,
                          ),
                          onShortlist: () => _confirmAndSetStatus(
                            context,
                            a,
                            JobApplicationStatus.shortlisted,
                          ),
                          onReject: () => _confirmAndSetStatus(
                            context,
                            a,
                            JobApplicationStatus.rejected,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _FilterTabChip extends StatelessWidget {
  const _FilterTabChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2E0A00) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color:
                isSelected ? const Color(0xFF2E0A00) : const Color(0xFFEADFC8),
            width: 1,
          ),
          boxShadow: isSelected
              ? const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x1A001D39),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF4A3A33),
          ),
        ),
      ),
    );
  }
}
