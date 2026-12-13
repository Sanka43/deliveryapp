import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_rider/app/providers/theme_mode_provider.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/constants/route_paths.dart';
import 'package:mnd_rider/core/utils/user_facing_error.dart';
import 'package:mnd_rider/core/widgets/rider_branded_dialog.dart';
import 'package:mnd_rider/core/widgets/rider_error_state.dart';
import 'package:mnd_rider/core/widgets/rider_loading_scaffold.dart';
import 'package:mnd_rider/core/widgets/rider_snackbar.dart';
import 'package:mnd_rider/features/auth/data/rider_session_actions.dart';
import 'package:mnd_rider/features/dashboard/presentation/providers/rider_dashboard_provider.dart';
import 'package:mnd_rider/features/notifications/data/rider_notifications_repository.dart';
import 'package:mnd_rider/features/profile/data/rider_feedback_launcher.dart';
import 'package:mnd_rider/features/profile/data/rider_profile_repository.dart';
import 'package:mnd_rider/features/profile/domain/rider_compliance_doc.dart';
import 'package:mnd_rider/features/profile/domain/rider_profile.dart';
import 'package:mnd_rider/features/profile/presentation/widgets/rider_profile_header_card.dart';
import 'package:mnd_rider/features/profile/presentation/widgets/rider_settings_tile.dart';
import 'package:mnd_rider/features/shell/presentation/widgets/rider_floating_nav_bar.dart';
import 'package:mnd_rider/features/subscription/domain/rider_active_plan.dart';
import 'package:mnd_rider/features/subscription/presentation/providers/rider_active_plan_provider.dart';
import 'package:mnd_rider/features/subscription/presentation/widgets/rider_active_plan_countdown_card.dart';

/// Modern Driver Hub — Dark espresso Driver ID hero, 2x2 Bento quick actions,
/// active Brum Pass countdown, grouped account & preferences (no duplicate Online switch).
class RiderProfilePage extends ConsumerWidget {
  const RiderProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<RiderProfile?> profileAsync =
        ref.watch(riderProfileStreamProvider);
    final ThemeMode themeMode =
        ref.watch(themeModeProvider).valueOrNull ?? ThemeMode.light;
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    ref.listen<AsyncValue<RiderProfile?>>(riderProfileStreamProvider, (
      AsyncValue<RiderProfile?>? _,
      AsyncValue<RiderProfile?> next,
    ) {
      final bool? online = next.valueOrNull?.isOnline;
      if (online != null) {
        ref.read(riderDashboardProvider.notifier).syncOnlineFromRemote(online);
      }
    });

    if (profileAsync.isLoading && !profileAsync.hasValue) {
      return const RiderLoadingScaffold(message: 'Loading profile…');
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object e, _) => Center(
          child: RiderErrorState(
            message: userFacingError(
              e,
              fallback: 'Could not load profile. Please try again.',
            ),
            onRetry: () => ref.invalidate(riderProfileStreamProvider),
          ),
        ),
        data: (RiderProfile? p) {
          final RiderProfile profile = p ?? const RiderProfile.guest();
          final int unread =
              ref.watch(riderUnreadNotificationCountProvider).valueOrNull ?? 0;
          final RiderActivePlan? plan =
              ref.watch(riderActivePlanStreamProvider).valueOrNull;
          final bool hasActivePlan = plan != null && plan.isActive;
          final String docSummary = _documentsSubtitle(profile);
          final bool docsWarning = docSummary != 'All valid';

          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: <Widget>[
              SliverAppBar(
                pinned: true,
                automaticallyImplyLeading: false,
                title: Text(
                  'Driver Hub',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: cs.onSurface,
                  ),
                ),
                centerTitle: false,
                actions: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: IconButton.outlined(
                      tooltip: 'Settings',
                      onPressed: () => context.push(RoutePaths.settings),
                      style: IconButton.styleFrom(
                        side: BorderSide(color: cs.outlineVariant),
                      ),
                      icon: const Icon(Icons.tune_rounded, size: 20),
                    ),
                  ),
                ],
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  6,
                  AppSpacing.screenPadding,
                  16 + riderFloatingNavTotalHeight(context),
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate(
                    <Widget>[
                      RiderProfileHeaderCard(
                        profile: profile,
                        onEdit: () => context.push(
                          RoutePaths.profileEdit,
                          extra: profile,
                        ),
                      ),
                      const SizedBox(height: 10),
                      // 2x2 Bento Quick Hub Grid
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _HubBentoTile(
                              icon: Icons.bolt_rounded,
                              title: 'Brum Pass',
                              subtitle: hasActivePlan
                                  ? plan.remainingLabel
                                  : '0% commission',
                              badge: hasActivePlan ? 'Active' : 'Get',
                              accent: hasActivePlan
                                  ? AppColors.onlineGreen
                                  : cs.primary,
                              onTap: () => context.push(RoutePaths.riderPlans),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _HubBentoTile(
                              icon: Icons.verified_user_outlined,
                              title: 'Documents',
                              subtitle: docSummary,
                              badge: docsWarning ? 'Action' : 'Valid',
                              accent: docsWarning
                                  ? AppColors.warningAmber
                                  : AppColors.onlineGreen,
                              onTap: () =>
                                  context.push(RoutePaths.renewDocuments),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _HubBentoTile(
                              icon: Icons.summarize_outlined,
                              title: 'Reports',
                              subtitle: 'PDF earnings export',
                              badge: 'PDF',
                              accent: cs.primary,
                              onTap: () => context.push(RoutePaths.report),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _HubBentoTile(
                              icon: Icons.history_rounded,
                              title: 'History',
                              subtitle: 'Past trips & orders',
                              badge: 'Log',
                              accent: cs.primary,
                              onTap: () => context.push(RoutePaths.history),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const RiderActivePlanCountdownCard(),
                      const RiderSettingsSectionHeader(title: 'Account'),
                      RiderProfileMenuGroup(
                        children: <Widget>[
                          RiderProfileMenuRow(
                            icon: Icons.notifications_outlined,
                            title: 'Notifications',
                            subtitle: unread > 0
                                ? '$unread unread alerts'
                                : 'Inbox and alerts',
                            trailing: unread > 0
                                ? Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: cs.primary,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '$unread',
                                      style: TextStyle(
                                        color: cs.onPrimary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 11,
                                        fontFeatures: const <FontFeature>[
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  )
                                : const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 22,
                                  ),
                            onTap: () =>
                                context.push(RoutePaths.notifications),
                          ),
                          RiderProfileMenuRow(
                            icon: Icons.badge_outlined,
                            title: 'Profile & vehicle',
                            subtitle: profile.vehicleNumber.isEmpty
                                ? profile.vehicleType.label
                                : '${profile.vehicleType.label} · ${profile.vehicleNumber}',
                            onTap: () => context.push(
                              RoutePaths.profileEdit,
                              extra: profile,
                            ),
                          ),
                          RiderProfileMenuRow(
                            icon: Icons.receipt_long_outlined,
                            title: 'Transactions',
                            subtitle: 'Payouts and wallet ledger',
                            onTap: () =>
                                context.push(RoutePaths.transactions),
                          ),
                        ],
                      ),
                      const RiderSettingsSectionHeader(title: 'Help'),
                      RiderProfileMenuGroup(
                        children: <Widget>[
                          RiderProfileMenuRow(
                            icon: Icons.feedback_outlined,
                            title: 'Send feedback',
                            subtitle: 'Report a problem or suggest an idea',
                            onTap: () async {
                              final bool opened = await launchRiderFeedback();
                              if (!opened && context.mounted) {
                                showRiderSnackBar(
                                  context,
                                  'Could not open WhatsApp or email. Message '
                                  '${RiderFeedbackContacts.whatsAppDisplay}.',
                                );
                              }
                            },
                          ),
                        ],
                      ),
                      const RiderSettingsSectionHeader(title: 'Preferences'),
                      RiderProfileMenuGroup(
                        children: <Widget>[
                          RiderProfileMenuRow(
                            icon: Icons.tune_rounded,
                            title: 'Settings',
                            subtitle: 'Ride preferences and alerts',
                            onTap: () => context.push(RoutePaths.settings),
                          ),
                          RiderProfileMenuRow(
                            icon: themeMode == ThemeMode.dark
                                ? Icons.dark_mode_outlined
                                : Icons.light_mode_outlined,
                            title: 'Dark mode',
                            subtitle:
                                themeMode == ThemeMode.dark ? 'On' : 'Off',
                            trailing: Switch.adaptive(
                              value: themeMode == ThemeMode.dark,
                              onChanged: (_) => ref
                                  .read(themeModeProvider.notifier)
                                  .toggle(),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      _SignOutButton(
                        onPressed: () async {
                          final bool confirm = await showRiderConfirmDialog(
                            context,
                            title: 'Sign out?',
                            message:
                                'You will go offline and need to sign in again.',
                            confirmLabel: 'Sign out',
                            isDestructive: true,
                          );
                          if (confirm) {
                            await riderSignOutAndClear(ref);
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      _DeleteAccountTextButton(
                        onPressed: () => context.push(RoutePaths.deleteAccount),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HubBentoTile extends StatelessWidget {
  const _HubBentoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String badge;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    return Material(
      color: cs.surface,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 16, color: accent),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                    ),
                    child: Text(
                      badge,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w800,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "All valid" or a note about the soonest-expiring/expired document.
String _documentsSubtitle(RiderProfile profile) {
  final List<RiderComplianceDocStatus> statuses = riderComplianceDocStatuses(
    licenseExpiresAt: profile.licenseExpiresAt,
    insuranceExpiresAt: profile.insuranceExpiresAt,
    revenueLicenseExpiresAt: profile.revenueLicenseExpiresAt,
  );
  final int expiredCount = statuses.where((s) => s.isExpired).length;
  if (expiredCount > 0) {
    return '$expiredCount document${expiredCount == 1 ? '' : 's'} expired';
  }
  final List<RiderComplianceDocStatus> expiringSoon =
      statuses.where((s) => s.isExpiringSoon).toList()
        ..sort(
          (a, b) => a.daysUntilExpiry!.compareTo(b.daysUntilExpiry!),
        );
  if (expiringSoon.isNotEmpty) {
    return '${expiringSoon.first.kind.label} expires in ${expiringSoon.first.daysUntilExpiry}d';
  }
  return 'All valid';
}

class _SignOutButton extends StatelessWidget {
  const _SignOutButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: cs.error,
          backgroundColor: cs.error.withValues(alpha: 0.04),
          side: BorderSide(color: cs.error.withValues(alpha: 0.35)),
          minimumSize: const Size.fromHeight(AppSpacing.touchMin),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          ),
          textStyle: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.logout_rounded, size: 18),
            SizedBox(width: 8),
            Text('Sign out'),
          ],
        ),
      ),
    );
  }
}

class _DeleteAccountTextButton extends StatelessWidget {
  const _DeleteAccountTextButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;

    return Center(
      child: TextButton(
        onPressed: onPressed,
        child: Text(
          'Delete account',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: cs.error,
            decoration: TextDecoration.underline,
            decorationColor: cs.error,
          ),
        ),
      ),
    );
  }
}
