import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_delivery_app/core/config/app_feature_flags.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/constants/app_routes.dart';
import 'package:mnd_delivery_app/core/constants/category_assets.dart';
import 'package:mnd_delivery_app/core/widgets/coming_soon_bottom_sheet.dart';
import 'package:mnd_delivery_app/core/widgets/home/home_section_entrance.dart';
import 'package:mnd_delivery_app/core/widgets/home/mnd_pressable.dart';
import 'package:mnd_delivery_app/features/jobs/presentation/providers/jobs_providers.dart';
import 'package:mnd_delivery_app/features/rides/presentation/providers/rides_providers.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_map_markers.dart';
import 'package:mnd_delivery_app/features/rides/presentation/rides_map_support.dart';
import 'package:mnd_delivery_app/l10n/generated/app_localizations.dart';

enum _CategoryAction { food, groceries, ride, jobs }

class _CategoryItem {
  const _CategoryItem({
    required this.assetPath,
    required this.action,
  });

  final String assetPath;
  final _CategoryAction action;
}

const List<_CategoryItem> _kCategories = <_CategoryItem>[
  _CategoryItem(
    assetPath: CategoryAssets.food,
    action: _CategoryAction.food,
  ),
  _CategoryItem(
    assetPath: CategoryAssets.groceries,
    action: _CategoryAction.groceries,
  ),
  _CategoryItem(
    assetPath: CategoryAssets.ride,
    action: _CategoryAction.ride,
  ),
  _CategoryItem(
    assetPath: CategoryAssets.jobs,
    action: _CategoryAction.jobs,
  ),
];

String _categoryLabel(BuildContext context, _CategoryAction action) {
  final AppLocalizations l10n = AppLocalizations.of(context);
  switch (action) {
    case _CategoryAction.food:
      return l10n.categoryFood;
    case _CategoryAction.groceries:
      return l10n.categoryGroceries;
    case _CategoryAction.ride:
      return l10n.categoryRides;
    case _CategoryAction.jobs:
      return l10n.categoryJobs;
  }
}

void _onCategoryTap(BuildContext context, WidgetRef ref, _CategoryItem item) {
  switch (item.action) {
    case _CategoryAction.food:
      if (!AppFeatureFlags.enableFoodAndGrocery) {
        showComingSoonBottomSheet(context, service: ComingSoonService.food);
        return;
      }
      context.push(AppRoutes.customerFood);
    case _CategoryAction.groceries:
      if (!AppFeatureFlags.enableFoodAndGrocery) {
        showComingSoonBottomSheet(context, service: ComingSoonService.grocery);
        return;
      }
      context.push(AppRoutes.customerGrocery);
    case _CategoryAction.ride:
      ref.read(activeRideTripProvider);
      if (isRidesMapSupported()) {
        RidesMapMarkers.ensureLoaded();
      }
      context.push(AppRoutes.customerRides);
    case _CategoryAction.jobs:
      ref.read(activeJobsStreamProvider);
      ref.read(savedJobIdsProvider);
      ref.read(myJobApplicationsStreamProvider);
      context.push(AppRoutes.customerJobs);
  }
}

/// Equal service tiles — shared gray icon background, no selected state.
class HomeCategoryRail extends ConsumerWidget {
  const HomeCategoryRail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return HomeSectionEntrance(
      delay: const Duration(milliseconds: 60),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          const double gap = 10;
          final double cardWidth =
              (constraints.maxWidth - gap * (_kCategories.length - 1)) /
                  _kCategories.length;

          return Row(
            children: <Widget>[
              for (int i = 0; i < _kCategories.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: gap),
                SizedBox(
                  width: cardWidth,
                  child: _ServiceTile(
                    key: _kCategories[i].action == _CategoryAction.food
                        ? const ValueKey<String>('homeFoodCategoryTile')
                        : null,
                    item: _kCategories[i],
                    onTap: () => _onCategoryTap(context, ref, _kCategories[i]),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({
    super.key,
    required this.item,
    required this.onTap,
  });

  final _CategoryItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String label = _categoryLabel(context, item.action);
    final bool isComingSoon = !AppFeatureFlags.enableFoodAndGrocery &&
        (item.action == _CategoryAction.food ||
            item.action == _CategoryAction.groceries);

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: MndPressable(
        onTap: onTap,
        scale: 0.96,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AspectRatio(
              aspectRatio: 1,
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.homeMutedFill,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: Image.asset(
                        item.assetPath,
                        fit: BoxFit.contain,
                        semanticLabel: label,
                      ),
                    ),
                  ),
                  if (isComingSoon)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.brandPrimary,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          AppLocalizations.of(context).badgeComingSoon,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                    letterSpacing: -0.1,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
