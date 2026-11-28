import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/features/jobs/domain/job_constants.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/providers/jobs_providers.dart';

/// Horizontal scrolling job category chips matching the prototype.
class JobsCategoryChips extends ConsumerWidget {
  const JobsCategoryChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final JobsFilterState filter = ref.watch(jobsFilterProvider);
    final String? selected = filter.category;
    final bool isAllSelected = selected == null || selected.isEmpty;

    // Categories list starting with 'All'
    final List<String> categories = <String>[
      'All',
      ...JobConstants.quickCategories,
    ];

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (BuildContext context, int index) {
          final String cat = categories[index];
          final bool isAll = index == 0;
          final bool isSelected = isAll
              ? isAllSelected
              : selected?.toLowerCase() == cat.toLowerCase();

          return InkWell(
            onTap: () {
              if (isAll) {
                ref.read(jobsFilterProvider.notifier).state =
                    filter.copyWith(clearCategory: true);
              } else {
                ref.read(jobsFilterProvider.notifier).state = isSelected
                    ? filter.copyWith(clearCategory: true)
                    : filter.copyWith(category: cat);
              }
            },
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.brandPrimary : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? AppColors.brandPrimary
                      : const Color(0xFFEADFC8),
                  width: 1,
                ),
                boxShadow: isSelected
                    ? <BoxShadow>[
                        BoxShadow(
                          color: AppColors.brandPrimary.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : const <BoxShadow>[
                        BoxShadow(
                          color: Color(0x06000000),
                          blurRadius: 4,
                          offset: Offset(0, 1),
                        ),
                      ],
              ),
              child: Text(
                cat,
                style: TextStyle(
                  color: isSelected ? Colors.white : const Color(0xFF4A3A33),
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  fontSize: 13,
                  letterSpacing: 0.1,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
