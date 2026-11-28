import 'package:flutter/material.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/core/widgets/home/mnd_premium_card.dart';
import 'package:mnd_delivery_app/features/jobs/domain/entities/job_application.dart';
import 'package:url_launcher/url_launcher.dart';

class JobApplicationCard extends StatelessWidget {
  const JobApplicationCard({
    required this.application,
    required this.showEmployerActions,
    this.onShortlist,
    this.onBook,
    this.onReject,
    this.canBook = true,
    super.key,
  });

  final JobApplication application;
  final bool showEmployerActions;
  final VoidCallback? onShortlist;
  final VoidCallback? onBook;
  final VoidCallback? onReject;
  final bool canBook;

  @override
  Widget build(BuildContext context) {
    final bool isSelected = application.isSelected;
    final bool isShortlisted = application.isShortlisted;
    final bool isRejected = application.isRejected;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: MndPremiumCard(
        borderRadius: 16,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // ── Top Row: Avatar + Name/Phone + Status Chip ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF6D6),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFFFF6D6),
                      width: 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _initials(application.applicantName),
                    style: const TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: Color(0xFFFF8A00),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        application.applicantName,
                        style: const TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: Color(0xFF2E0A00),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        application.applicantPhone,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF7A6A63),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                _StatusChip(status: application.status),
              ],
            ),

            // ── Job Title (when shown to applicant) ──
            if (!showEmployerActions &&
                (application.jobTitle.isNotEmpty ||
                    application.companyName.isNotEmpty)) ...<Widget>[
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBF0),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFFF6D6)),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.work_outline_rounded,
                      size: 15,
                      color: Color(0xFF7A6A63),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        application.jobTitle.isNotEmpty
                            ? (application.companyName.isNotEmpty
                                ? '${application.jobTitle} • ${application.companyName}'
                                : application.jobTitle)
                            : application.companyName,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2E0A00),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // ── Bio / Cover Note ──
            if (application.bio != null &&
                application.bio!.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F0DC),
                  borderRadius: BorderRadius.circular(10),
                  border:
                      Border.all(color: const Color(0xFFEADFC8), width: 0.8),
                ),
                child: Text(
                  application.bio!.trim(),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF4A3A33),
                    height: 1.4,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12),

            // ── Contact & Attachments Shortcuts ──
            Row(
              children: <Widget>[
                // Call
                InkWell(
                  onTap: () => _launchTel(application.applicantPhone),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF6D6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.phone_rounded,
                          size: 15,
                          color: Color(0xFFFF8A00),
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Call',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFFF8A00),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // WhatsApp
                InkWell(
                  onTap: () => _launchWhatsApp(application.applicantPhone),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 15,
                          color: Color(0xFF16A34A),
                        ),
                        SizedBox(width: 4),
                        Text(
                          'WhatsApp',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF16A34A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                // View CV
                if (application.cvUrl != null &&
                    application.cvUrl!.trim().isNotEmpty) ...<Widget>[
                  InkWell(
                    onTap: () => _launchUrl(application.cvUrl!),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7F0DC),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.description_outlined,
                            size: 15,
                            color: Color(0xFF4A3A33),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'View CV',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF4A3A33),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),

            // ── Employer Action Buttons (Select / Shortlist / Reject) ──
            if (showEmployerActions) ...<Widget>[
              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFFF7F0DC)),
              const SizedBox(height: 10),
              if (isSelected) ...<Widget>[
                // Already Selected confirmation banner
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFF86EFAC),
                      width: 0.8,
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(
                        Icons.check_circle_rounded,
                        color: Color(0xFF15803D),
                        size: 17,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Selected for this role',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF15803D),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...<Widget>[
                Row(
                  children: <Widget>[
                    // Select Candidate Button
                    Expanded(
                      flex: 3,
                      child: FilledButton.icon(
                        onPressed: canBook ? onBook : null,
                        icon: const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 16,
                        ),
                        label: Text(canBook ? 'Select' : 'Slots Full'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFF8A00),
                          foregroundColor: const Color(0xFFFFCE04),
                          disabledBackgroundColor: const Color(0xFFEADFC8),
                          disabledForegroundColor: const Color(0xFF7A6A63),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          textStyle: const TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Shortlist Button
                    if (!isShortlisted && onShortlist != null) ...<Widget>[
                      Expanded(
                        flex: 2,
                        child: OutlinedButton(
                          onPressed: onShortlist,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFFF8A00),
                            side: const BorderSide(
                              color: Color(0xFFE8D9B8),
                              width: 1,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          child: const Text('Shortlist'),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],

                    // Reject Button
                    if (!isRejected && onReject != null) ...<Widget>[
                      IconButton.outlined(
                        tooltip: 'Reject',
                        onPressed: onReject,
                        style: IconButton.styleFrom(
                          foregroundColor: const Color(0xFFBA1A1A),
                          side: const BorderSide(
                            color: Color(0xFFFFDAD6),
                            width: 1,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  static String _initials(String name) {
    final List<String> parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) {
      return '?';
    }
    return parts.take(2).map((String p) => p[0].toUpperCase()).join();
  }

  Future<void> _launchTel(String phone) async {
    final String clean = phone.replaceAll(RegExp(r'[^\d+]'), '');
    await launchUrl(Uri.parse('tel:$clean'));
  }

  Future<void> _launchWhatsApp(String phone) async {
    String clean = phone.replaceAll(RegExp(r'[^\d]'), '');
    if (clean.startsWith('0')) {
      clean = '94${clean.substring(1)}';
    }
    final Uri uri = Uri.parse('https://wa.me/$clean');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _launchUrl(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final ({Color bg, Color fg, String label, IconData icon}) style =
        switch (status) {
      JobApplicationStatus.booked => (
          bg: const Color(0xFFDCFCE7),
          fg: const Color(0xFF15803D),
          label: 'Selected',
          icon: Icons.check_circle_rounded,
        ),
      JobApplicationStatus.shortlisted => (
          bg: const Color(0xFFFFF6D6),
          fg: const Color(0xFFFF8A00),
          label: 'Shortlisted',
          icon: Icons.star_rounded,
        ),
      JobApplicationStatus.rejected => (
          bg: const Color(0xFFFEE2E2),
          fg: const Color(0xFFB91C1C),
          label: 'Rejected',
          icon: Icons.cancel_rounded,
        ),
      _ => (
          bg: const Color(0xFFF7F0DC),
          fg: const Color(0xFF4A3A33),
          label: 'Applied',
          icon: Icons.schedule_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(style.icon, size: 13, color: style.fg),
          const SizedBox(width: 4),
          Text(
            style.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: style.fg,
            ),
          ),
        ],
      ),
    );
  }
}
