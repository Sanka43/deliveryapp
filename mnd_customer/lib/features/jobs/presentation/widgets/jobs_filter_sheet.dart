import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/providers/jobs_providers.dart';

void showJobsFilterSheet(BuildContext context, WidgetRef ref) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext ctx) {
      return Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          top: AppSpacing.sm,
          bottom: MediaQuery.paddingOf(ctx).bottom + AppSpacing.lg,
        ),
        child: _JobsFilterSheetBody(parentRef: ref),
      );
    },
  );
}

class _JobsFilterSheetBody extends ConsumerStatefulWidget {
  const _JobsFilterSheetBody({required this.parentRef});

  final WidgetRef parentRef;

  @override
  ConsumerState<_JobsFilterSheetBody> createState() =>
      _JobsFilterSheetBodyState();
}

class _JobsFilterSheetBodyState extends ConsumerState<_JobsFilterSheetBody> {
  late JobsFilterState local;
  late double _minSalary;

  static const List<String> _arrangements = <String>[
    'Full-time',
    'Part-time',
    'Contract',
    'Casual / On-Call',
    'Gig Dispatch',
  ];

  @override
  void initState() {
    super.initState();
    local = widget.parentRef.read(jobsFilterProvider);
    _minSalary = local.minSalary ?? 45000;
    if (_minSalary < 25000) _minSalary = 25000;
    if (_minSalary > 150000) _minSalary = 150000;
  }

  bool _matchesJobType(String? a, String? b) {
    if (a == null || b == null) return false;
    final String cleanA =
        a.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
    final String cleanB =
        b.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
    return cleanA == cleanB;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Centered Drag Handle Pill
        Center(
          child: Container(
            width: 38,
            height: 4,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFD0E0FD),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),

        // Header: Icon + Title + Close Button
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Row(
              children: const <Widget>[
                Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: Color(0xFF001D39),
                ),
                SizedBox(width: 8),
                Text(
                  'Filter Job Openings',
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF001D39),
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
            IconButton(
              icon: const Icon(
                Icons.close_rounded,
                size: 20,
                color: Color(0xFF43474D),
              ),
              splashRadius: 20,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Section: Job Arrangement
        const Text(
          'Job Arrangement',
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF001D39),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 10,
          children: _arrangements.map((String t) {
            final bool sel = _matchesJobType(local.jobType, t);
            return InkWell(
              onTap: () {
                setState(() {
                  local = sel
                      ? local.copyWith(clearJobType: true)
                      : local.copyWith(jobType: t);
                });
              },
              borderRadius: BorderRadius.circular(10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: sel
                      ? const Color(0xFF001D39)
                      : const Color(0xFFEFF4FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  t,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: sel ? FontWeight.w700 : FontWeight.w600,
                    color: sel ? Colors.white : const Color(0xFF43474D),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),

        // Section: On-demand / Remote only card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F5FF),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const <Widget>[
                    Text(
                      'On-demand / Remote only',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF001D39),
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Include work with flexible location',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: local.remoteOnly,
                activeTrackColor: const Color(0xFF001D39),
                activeThumbColor: Colors.white,
                inactiveTrackColor: const Color(0xFFD6E2F7),
                inactiveThumbColor: Colors.white,
                trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
                onChanged: (bool v) =>
                    setState(() => local = local.copyWith(remoteOnly: v)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Section: Min Salary (Monthly)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            const Text(
              'Min Salary (Monthly)',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF001D39),
              ),
            ),
            Text(
              'Rs. ${NumberFormat("#,##0").format(_minSalary.toInt())}+',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF215084),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: const Color(0xFF001D39),
            inactiveTrackColor: const Color(0xFFE2E8F0),
            thumbColor: const Color(0xFF001D39),
            overlayColor: const Color(0xFF001D39).withValues(alpha: 0.12),
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
          ),
          child: Slider(
            value: _minSalary,
            min: 25000,
            max: 150000,
            divisions: 25,
            onChanged: (double val) {
              setState(() {
                _minSalary = val;
              });
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const <Widget>[
              Text(
                'Rs. 25,000',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
              Text(
                'Rs. 85,000',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
              Text(
                'Rs. 150,000+',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Action Buttons: Reset & Apply Filters
        Row(
          children: <Widget>[
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  setState(() {
                    local = const JobsFilterState();
                    _minSalary = 25000;
                  });
                  widget.parentRef.read(jobsFilterProvider.notifier).state =
                      const JobsFilterState();
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEFF4FF),
                  foregroundColor: const Color(0xFF001D39),
                  elevation: 0,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Reset',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  widget.parentRef.read(jobsFilterProvider.notifier).state =
                      local.copyWith(
                    minSalary: _minSalary > 25000 ? _minSalary : null,
                    clearMinSalary: _minSalary <= 25000,
                  );
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF001D39),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Apply Filters',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
