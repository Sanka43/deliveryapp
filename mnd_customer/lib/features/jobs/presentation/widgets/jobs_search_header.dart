import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/providers/jobs_providers.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/widgets/jobs_filter_sheet.dart';

/// Search input, quick keyword suggestion chips, location picker and filter HUD.
class JobsSearchHeader extends ConsumerStatefulWidget {
  const JobsSearchHeader({super.key});

  @override
  ConsumerState<JobsSearchHeader> createState() => _JobsSearchHeaderState();
}

class _JobsSearchHeaderState extends ConsumerState<JobsSearchHeader> {
  late final TextEditingController _controller;

  static const List<String> _quickSuggestions = <String>[
    'Driver',
    'Delivery',
    'Cashier',
    'Helper',
    'Restaurant',
    'Warehouse',
    'Shop Staff',
  ];

  @override
  void initState() {
    super.initState();
    _controller =
        TextEditingController(text: ref.read(jobsFilterProvider).query);
    _controller.addListener(_onTextChanged);
  }

  void _onTextChanged() => setState(() {});

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    super.dispose();
  }

  int _countActiveFilters(JobsFilterState filter) {
    int count = 0;
    if (filter.category != null) {
      count++;
    }
    if (filter.jobType != null) {
      count++;
    }
    if (filter.remoteOnly) {
      count++;
    }
    if (filter.locationLabel != 'Near you') {
      count++;
    }
    if (filter.minSalary != null && filter.minSalary! > 25000) {
      count++;
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final JobsFilterState filter = ref.watch(jobsFilterProvider);
    final int activeFiltersCount = _countActiveFilters(filter);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // ── Search Field ──
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFEFF4FF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 0.8),
          ),
          child: Row(
            children: <Widget>[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Icon(
                  Icons.search_rounded,
                  color: Color(0xFF64748B),
                  size: 20,
                ),
              ),
              Expanded(
                child: TextField(
                  controller: _controller,
                  onChanged: (String v) {
                    ref.read(jobsFilterProvider.notifier).state =
                        filter.copyWith(query: v);
                  },
                  style: const TextStyle(
                    color: Color(0xFF0B1C30),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Search title, company, skill...',
                    hintStyle: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                    filled: false,
                    fillColor: Colors.transparent,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              if (_controller.text.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  color: const Color(0xFF64748B),
                  onPressed: () {
                    _controller.clear();
                    ref.read(jobsFilterProvider.notifier).state =
                        filter.copyWith(query: '');
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // ── Quick Suggestion Chips (Horizontal Scroll) ──
        SizedBox(
          height: 28,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _quickSuggestions.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (BuildContext context, int index) {
              final String word = _quickSuggestions[index];
              return InkWell(
                onTap: () {
                  _controller.text = word;
                  ref.read(jobsFilterProvider.notifier).state =
                      filter.copyWith(query: word);
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5EEFF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    word,
                    style: const TextStyle(
                      color: Color(0xFF43474D),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),

        // ── Location Selector & Filters Trigger Row ──
        Row(
          children: <Widget>[
            // Location Picker
            Expanded(
              child: InkWell(
                onTap: () => _pickLocation(context),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border:
                        Border.all(color: const Color(0xFFE2E8F0), width: 0.8),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x06000000),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.place_rounded,
                        size: 17,
                        color: Color(0xFF346095),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          filter.locationLabel == 'Near you'
                              ? 'Near you • Colombo & Gampaha'
                              : filter.locationLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF0B1C30),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.expand_more_rounded,
                        size: 18,
                        color: Color(0xFF64748B),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),

            // Filters Button
            InkWell(
              onTap: () => showJobsFilterSheet(context, ref),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border:
                      Border.all(color: const Color(0xFFE2E8F0), width: 0.8),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x06000000),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.tune_rounded,
                      size: 17,
                      color: Color(0xFF001D39),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Filters',
                      style: TextStyle(
                        color: Color(0xFF001D39),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (activeFiltersCount > 0) ...<Widget>[
                      const SizedBox(width: 6),
                      Container(
                        width: 18,
                        height: 18,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.brandPrimary,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '$activeFiltersCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _pickLocation(BuildContext context) async {
    final List<String> options = <String>[
      'Near you',
      'Colombo',
      'Kandy',
      'Galle',
      'Gampaha',
      'Jaffna',
      'Remote only',
    ];
    final String? picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: options
              .map(
                (String o) => ListTile(
                  leading: const Icon(
                    Icons.location_on_outlined,
                    color: Color(0xFF346095),
                  ),
                  title: Text(
                    o,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Color(0xFF0B1C30),
                    ),
                  ),
                  onTap: () => Navigator.pop(ctx, o),
                ),
              )
              .toList(),
        ),
      ),
    );
    if (picked != null) {
      ref.read(jobsFilterProvider.notifier).state =
          ref.read(jobsFilterProvider).copyWith(
                locationLabel: picked,
                remoteOnly: picked == 'Remote only',
              );
    }
  }
}
