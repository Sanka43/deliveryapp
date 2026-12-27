import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_rider/app/providers/theme_mode_provider.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/constants/route_paths.dart';
import 'package:mnd_rider/core/utils/user_facing_error.dart';
import 'package:mnd_rider/core/widgets/rider_error_state.dart';
import 'package:mnd_rider/core/widgets/rider_snackbar.dart';
import 'package:mnd_rider/features/language/presentation/widgets/language_setting_tile.dart';
import 'package:mnd_rider/features/profile/data/rider_profile_repository.dart';
import 'package:mnd_rider/features/profile/domain/rider_notification_settings.dart';
import 'package:mnd_rider/features/profile/domain/rider_profile.dart';
import 'package:mnd_rider/features/profile/presentation/providers/rider_notification_settings_provider.dart';
import 'package:mnd_rider/features/profile/presentation/widgets/ride_alert_sound_tile.dart';
import 'package:mnd_rider/features/profile/presentation/widgets/rider_settings_tile.dart';

class RiderSettingsPage extends ConsumerWidget {
  const RiderSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final RiderProfile? profile = ref
        .watch(riderProfileStreamProvider)
        .valueOrNull;
    final AsyncValue<RiderNotificationSettings> notifications = ref.watch(
      riderNotificationSettingsProvider,
    );
    final ThemeMode themeMode =
        ref.watch(themeModeProvider).valueOrNull ?? ThemeMode.light;

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.settingsTitle)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          8,
          AppSpacing.screenPadding,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: <Widget>[
          RiderSettingsSectionHeader(title: context.l10n.drivingAndPass),
          if (profile != null)
            RiderSettingsTile(
              icon: Icons.directions_car_outlined,
              title: context.l10n.acceptPassengerRides,
              subtitle: profile.acceptsPassengerRides
                  ? context.l10n.youWillSeeRideOffers
                  : context.l10n.deliveryJobsOnly,
              trailing: Switch.adaptive(
                value: profile.acceptsPassengerRides,
                onChanged: (bool v) async {
                  final String? err = await ref
                      .read(riderProfileRepositoryProvider)
                      .setAcceptsPassengerRides(v);
                  if (context.mounted && err != null) {
                    showRiderSnackBar(context, err);
                  }
                },
              ),
            ),
          RiderSettingsTile(
            icon: Icons.card_membership_rounded,
            title: context.l10n.subscriptionPlans,
            subtitle: context.l10n.managePlanSubtitle,
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(RoutePaths.riderPlans),
          ),
          RiderSettingsSectionHeader(title: context.l10n.notificationsTitle),
          const RideAlertSoundTile(),
          if (profile != null)
            RiderSettingsTile(
              icon: Icons.local_fire_department_outlined,
              title: context.l10n.peakAlerts,
              subtitle: profile.peakAlertsEnabled
                  ? context.l10n.peakAlertsOn
                  : context.l10n.peakAlertsOff,
              trailing: Switch.adaptive(
                value: profile.peakAlertsEnabled,
                onChanged: (bool v) async {
                  final String? err = await ref
                      .read(riderProfileRepositoryProvider)
                      .setPeakAlertsEnabled(v);
                  if (context.mounted && err != null) {
                    showRiderSnackBar(context, err);
                  }
                },
              ),
            ),
          notifications.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (Object e, _) => RiderErrorState(
              message: userFacingError(e),
              onRetry: () => ref.invalidate(riderNotificationSettingsProvider),
            ),
            data: (RiderNotificationSettings n) => Column(
              children: <Widget>[
                RiderSettingsTile(
                  icon: Icons.delivery_dining_outlined,
                  title: context.l10n.newDeliveryOffers,
                  trailing: Switch.adaptive(
                    value: n.orderOffersEnabled,
                    onChanged: (bool v) => ref
                        .read(riderNotificationSettingsProvider.notifier)
                        .setOrderOffers(v),
                  ),
                ),
                RiderSettingsTile(
                  icon: Icons.route_outlined,
                  title: context.l10n.deliveryUpdates,
                  trailing: Switch.adaptive(
                    value: n.deliveryUpdatesEnabled,
                    onChanged: (bool v) => ref
                        .read(riderNotificationSettingsProvider.notifier)
                        .setDeliveryUpdates(v),
                  ),
                ),
                RiderSettingsTile(
                  icon: Icons.payments_outlined,
                  title: context.l10n.earningsAlerts,
                  trailing: Switch.adaptive(
                    value: n.earningsAlertsEnabled,
                    onChanged: (bool v) => ref
                        .read(riderNotificationSettingsProvider.notifier)
                        .setEarningsAlerts(v),
                  ),
                ),
                RiderSettingsTile(
                  icon: Icons.campaign_outlined,
                  title: context.l10n.promotionsAndTips,
                  trailing: Switch.adaptive(
                    value: n.promotionsEnabled,
                    onChanged: (bool v) => ref
                        .read(riderNotificationSettingsProvider.notifier)
                        .setPromotions(v),
                  ),
                ),
              ],
            ),
          ),
          RiderSettingsSectionHeader(title: context.l10n.appearanceSection),
          const LanguageSettingTile(),
          RiderSettingsTile(
            icon: themeMode == ThemeMode.dark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
            title: context.l10n.darkMode,
            subtitle: themeMode == ThemeMode.dark
                ? context.l10n.onLabel
                : context.l10n.offLabel,
            trailing: Switch.adaptive(
              value: themeMode == ThemeMode.dark,
              onChanged: (_) => ref.read(themeModeProvider.notifier).toggle(),
            ),
          ),
        ],
      ),
    );
  }
}
