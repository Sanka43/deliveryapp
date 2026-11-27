import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/constants/app_routes.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/core/widgets/home/home_section_entrance.dart';
import 'package:mnd_delivery_app/core/widgets/home/mnd_pressable.dart';
import 'package:mnd_delivery_app/features/rides/domain/ride_constants.dart';
import 'package:mnd_delivery_app/features/rides/presentation/providers/rides_providers.dart';
import 'package:mnd_delivery_app/features/rides/presentation/widgets/rides_vehicle_icon.dart';
import 'package:mnd_delivery_app/l10n/generated/app_localizations.dart';

/// Quick Ride booking card on customer home: "Where to?" input + vehicle shortcut chips.
class HomeQuickRideCard extends ConsumerWidget {
  const HomeQuickRideCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TextTheme theme = Theme.of(context).textTheme;

    void onSelectVehicle(RideVehicleType type) {
      ref.read(rideBookingDraftProvider.notifier).setVehicleType(type.firestoreValue);
      context.push(AppRoutes.customerRides);
    }

    return HomeSectionEntrance(
      delay: const Duration(milliseconds: 90),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.textSecondary.withValues(alpha: 0.12),
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Section Header
            Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: AppColors.brandPrimary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.local_taxi_rounded,
                    size: 18,
                    color: AppColors.brandPrimary,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.homeQuickRideTitle,
                        style: theme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      Text(
                        l10n.homeQuickRideSubtitle,
                        style: theme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // "Where to?" interactive bar
            MndPressable(
              onTap: () => context.push(AppRoutes.customerRides),
              child: Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.homeMutedFill,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.textSecondary.withValues(alpha: 0.12),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: AppColors.brandPrimary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.homeWhereToHint,
                        style: theme.bodyMedium?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.search_rounded,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Vehicle shortcut tiles
            Row(
              children: <Widget>[
                Expanded(
                  child: _VehicleQuickTile(
                    type: RideVehicleType.wheel,
                    title: l10n.homeVehicleTuk,
                    seats: '3 Seats',
                    onTap: () => onSelectVehicle(RideVehicleType.wheel),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _VehicleQuickTile(
                    type: RideVehicleType.bike,
                    title: l10n.homeVehicleBike,
                    seats: '1 Seat',
                    onTap: () => onSelectVehicle(RideVehicleType.bike),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _VehicleQuickTile(
                    type: RideVehicleType.car,
                    title: l10n.homeVehicleCar,
                    seats: '4 Seats',
                    onTap: () => onSelectVehicle(RideVehicleType.car),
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

class _VehicleQuickTile extends StatelessWidget {
  const _VehicleQuickTile({
    required this.type,
    required this.title,
    required this.seats,
    required this.onTap,
  });

  final RideVehicleType type;
  final String title;
  final String seats;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MndPressable(
      onTap: onTap,
      scale: 0.96,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.homeMutedFill,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.textSecondary.withValues(alpha: 0.08),
          ),
        ),
        child: Column(
          children: <Widget>[
            RidesVehicleIcon(
              type: type,
              size: 34,
              color: AppColors.textPrimary,
            ),
            const SizedBox(height: 6),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              seats,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
