import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_delivery_app/core/constants/app_routes.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_page_app_bar.dart';
import 'package:mnd_delivery_app/features/jobs/domain/entities/job_application.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/providers/jobs_providers.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/job_application_card.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/jobs_flow_widgets.dart';

class MyJobApplicationsPage extends ConsumerStatefulWidget {
  const MyJobApplicationsPage({super.key});

  @override
  ConsumerState<MyJobApplicationsPage> createState() =>
      _MyJobApplicationsPageState();
}

class _MyJobApplicationsPageState extends ConsumerState<MyJobApplicationsPage> {
  Future<void> _refresh() async {
    ref.invalidate(myJobApplicationsStreamProvider);
    await ref.read(myJobApplicationsStreamProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<JobApplication>> apps =
        ref.watch(myJobApplicationsStreamProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFFFFBF0),
      appBar: mndPageAppBar(title: 'My applications'),
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: const Color(0xFFFF8A00),
        child: JobsAsyncBody<List<JobApplication>>(
          async: apps,
          onRetry: _refresh,
          errorMessage: 'Could not load applications',
          data: (List<JobApplication> list) {
            if (list.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: <Widget>[
                  SizedBox(
                    height: MediaQuery.sizeOf(context).height * 0.45,
                    child: JobsEmptyState(
                      message:
                          'You have not applied to any jobs yet.\nBrowse openings to find work.',
                      actionLabel: 'Browse jobs',
                      onAction: () => context.go(AppRoutes.customerJobs),
                    ),
                  ),
                ],
              );
            }

            final int selectedCount =
                list.where((JobApplication a) => a.isBooked).length;

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: <Widget>[
                // ── Celebratory Selected Banner ──
                if (selectedCount > 0) ...<Widget>[
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF86EFAC),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: const Color(0xFF16A34A),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.celebration_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text(
                                'You\'ve been Selected!',
                                style: TextStyle(
                                  fontFamily: 'Plus Jakarta Sans',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF14532D),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'You have been selected for $selectedCount position${selectedCount == 1 ? '' : 's'}. Tap below to view job details.',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF166534),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // ── Applications List ──
                ...list.map((JobApplication app) {
                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => context.push(
                        '${AppRoutes.customerJobs}/${app.jobId}',
                      ),
                      child: JobApplicationCard(
                        application: app,
                        showEmployerActions: false,
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ),
    );
  }
}
