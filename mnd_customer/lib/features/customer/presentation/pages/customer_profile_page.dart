import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_delivery_app/app/providers/locale_provider.dart';
import 'package:mnd_delivery_app/core/config/env_config.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/constants/app_routes.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/core/constants/legal_urls.dart';
import 'package:mnd_delivery_app/core/utils/user_facing_error.dart';
import 'package:mnd_delivery_app/core/widgets/home/mnd_premium_card.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_confirm_dialog.dart';
import 'package:mnd_delivery_app/core/widgets/mnd_snackbar.dart';
import 'package:mnd_delivery_app/core/widgets/sign_in_required_prompt.dart';
import 'package:mnd_delivery_app/features/auth/presentation/providers/guest_browsing_provider.dart';
import 'package:mnd_delivery_app/features/auth/presentation/providers/phone_auth_controller.dart';
import 'package:mnd_delivery_app/features/customer/domain/entities/customer_profile.dart';
import 'package:mnd_delivery_app/features/customer/presentation/providers/customer_profile_provider.dart';
import 'package:mnd_delivery_app/features/customer/presentation/widgets/customer_profile_avatar.dart';
import 'package:mnd_delivery_app/features/customer/presentation/widgets/floating_glass_nav_bar.dart';
import 'package:mnd_delivery_app/l10n/generated/app_localizations.dart';
import 'package:package_info_plus/package_info_plus.dart';

typedef CustomerSettingsPage = CustomerProfilePage;

class CustomerProfilePage extends ConsumerWidget {
  const CustomerProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<CustomerProfile?> async =
        ref.watch(customerProfileStreamProvider);
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.backgroundCanvas,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: Center(
          child: Container(
            margin: const EdgeInsets.only(left: 14),
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              icon: const Icon(
                Icons.chevron_left_rounded,
                color: Color(0xFF0F172A),
                size: 24,
              ),
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.customer);
                }
              },
            ),
          ),
        ),
        title: Text(
          l10n.navSettings,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Center(
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF60A5FA),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ],
      ),
      body: async.when(
        data: (CustomerProfile? profile) {
          if (profile == null) {
            return _SignedOutBody(
              onSignIn: () => navigateToSignIn(
                ref,
                context,
                redirectTo: AppRoutes.customerProfile,
              ),
            );
          }
          return _SettingsScrollContent(profile: profile);
        },
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (Object e, StackTrace _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.error_outline_rounded,
                    color: AppColors.error,
                    size: 28,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  userFacingError(
                    e,
                    fallback: 'Could not load settings. Please try again.',
                  ),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(customerProfileStreamProvider),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsScrollContent extends ConsumerWidget {
  const _SettingsScrollContent({required this.profile});

  final CustomerProfile profile;

  Future<void> _showAbout(BuildContext context) async {
    final PackageInfo info = await PackageInfo.fromPlatform();
    if (!context.mounted) {
      return;
    }
    final ThemeData theme = Theme.of(context);
    showAboutDialog(
      context: context,
      applicationName: EnvConfig.appTitle,
      applicationVersion: '${info.version} (${info.buildNumber})',
      applicationLegalese: '© MND Delivery\n${LegalUrls.supportEmail}',
      children: <Widget>[
        const SizedBox(height: AppSpacing.sm),
        Text(
          AppLocalizations.of(context).settingsAboutBody,
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }

  Future<void> _handleSignOut(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool ok = await MndConfirmDialog.show(
      context,
      title: l10n.settingsSignOutTitle,
      message: l10n.settingsSignOutMessage,
      icon: Icons.logout_rounded,
      confirmLabel: l10n.settingsSignOutTitle,
      variant: MndConfirmDialogVariant.primary,
    );

    if (!ok || !context.mounted) {
      return;
    }

    await ref.read(phoneAuthControllerProvider.notifier).signOut();

    if (!context.mounted) {
      return;
    }

    final String? error = ref.read(phoneAuthControllerProvider).errorMessage;
    if (error != null) {
      showMndSnackBar(context, error);
      return;
    }

    ref.read(guestBrowsingProvider.notifier).state = false;
    context.go(AppRoutes.login);
  }

  Future<void> _handleDeleteAccount(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool ok = await MndConfirmDialog.show(
      context,
      title: l10n.settingsDeleteAccountTitle,
      message: l10n.settingsDeleteAccountMessage,
      icon: Icons.delete_forever_rounded,
      confirmLabel: l10n.actionDelete,
      variant: MndConfirmDialogVariant.destructive,
    );

    if (!ok || !context.mounted) {
      return;
    }

    await ref.read(phoneAuthControllerProvider.notifier).deleteAccount();

    if (!context.mounted) {
      return;
    }

    final String? error = ref.read(phoneAuthControllerProvider).errorMessage;
    if (error != null) {
      showMndSnackBar(context, error);
      return;
    }

    ref.read(guestBrowsingProvider.notifier).state = false;
    context.go(AppRoutes.login);
    showMndSnackBar(context, l10n.settingsAccountDeletedMessage);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final double bottomClearance =
        floatingNavTotalHeight(context) + AppSpacing.md;
    final Locale? currentLocale = ref.watch(appLocaleProvider).valueOrNull;
    final String currentLocaleName = switch (currentLocale?.languageCode) {
      'si' => 'සිංහල',
      'ta' => 'தமிழ்',
      _ => 'English',
    };

    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        bottomClearance,
      ),
      children: <Widget>[
        _SettingsProfileCard(profile: profile),
        const _SettingsSectionHeader(title: 'PREFERENCES'),
        _SettingsGroupCard(
          children: <Widget>[
            _SettingsRowTile(
              icon: Icons.location_on_outlined,
              title: 'Saved Addresses',
              subtitle: 'Manage home, office and saved spots',
              onTap: () => context.push(AppRoutes.customerSavedAddresses),
            ),
            const _SettingsDivider(),
            _SettingsRowTile(
              icon: Icons.notifications_none_rounded,
              title: 'Notifications',
              subtitle: 'Manage alerts and dispatch pings',
              onTap: () => context.push(AppRoutes.customerNotificationSettings),
            ),
            const _SettingsDivider(),
            _SettingsRowTile(
              icon: Icons.translate_rounded,
              title: 'Language',
              subtitle: 'App language interface',
              badgeText: currentLocaleName,
              onTap: () => context.push(AppRoutes.customerLanguage),
            ),
            const _SettingsDivider(),
            _SettingsRowTile(
              icon: Icons.card_giftcard_rounded,
              title: 'Invite & Earn',
              subtitle: 'Invite friends and earn rewards',
              onTap: () => context.push(AppRoutes.customerReferral),
            ),
          ],
        ),
        const _SettingsSectionHeader(title: 'SUPPORT & SECURITY'),
        _SettingsGroupCard(
          children: <Widget>[
            _SettingsRowTile(
              icon: Icons.headset_mic_outlined,
              title: 'Help & Live Support',
              subtitle: '24/7 customer concierge and live chat',
              onTap: () => context.push(AppRoutes.customerSupport),
            ),
            const _SettingsDivider(),
            _SettingsRowTile(
              icon: Icons.shield_outlined,
              title: 'Privacy Policy',
              subtitle: 'Data protection & privacy terms',
              onTap: () => context.push(AppRoutes.customerPrivacy),
            ),
            const _SettingsDivider(),
            _SettingsRowTile(
              icon: Icons.description_outlined,
              title: 'Terms of Service',
              subtitle: 'Platform usage terms & conditions',
              onTap: () => context.push(AppRoutes.customerTerms),
            ),
            const _SettingsDivider(),
            _SettingsRowTile(
              icon: Icons.receipt_long_outlined,
              title: 'Refund & Cancellation Policy',
              subtitle: 'Cancellation rules and order refunds',
              onTap: () => context.push(AppRoutes.customerRefund),
            ),
            const _SettingsDivider(),
            _SettingsRowTile(
              icon: Icons.info_outline_rounded,
              title: 'About MND App',
              subtitle: 'Version details and legal info',
              onTap: () => _showAbout(context),
            ),
          ],
        ),
        const _SettingsSectionHeader(title: 'ACCOUNT'),
        _SettingsCardItem(
          child: _SettingsRowTile(
            icon: Icons.logout_rounded,
            title: 'Sign Out',
            subtitle: profile.name.isNotEmpty
                ? "Log out of ${profile.name}'s account"
                : 'Log out of your account',
            onTap: () => _handleSignOut(context, ref),
          ),
        ),
        const SizedBox(height: 10),
        _SettingsCardItem(
          borderColor: const Color(0xFFFEE2E2),
          child: _SettingsRowTile(
            icon: Icons.delete_outline_rounded,
            iconBgColor: const Color(0xFFFEE2E2),
            iconColor: const Color(0xFFDC2626),
            title: 'Delete Account',
            titleColor: const Color(0xFFDC2626),
            subtitle: 'Permanently delete account and all data',
            chevronColor: const Color(0xFFDC2626),
            onTap: () => _handleDeleteAccount(context, ref),
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Column(
            children: const <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.local_shipping_outlined,
                    size: 14,
                    color: Color(0xFF64748B),
                  ),
                  SizedBox(width: 6),
                  Text(
                    'MND Delivery App',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 3),
              Text(
                'Version 1.0.7 (Build 13)',
                style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFF94A3B8),
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Secured with end-to-end encryption • MND Concierge Ltd.',
                style: TextStyle(
                  fontSize: 10.5,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingsProfileCard extends StatelessWidget {
  const _SettingsProfileCard({required this.profile});

  final CustomerProfile profile;

  @override
  Widget build(BuildContext context) {
    final String displayName =
        profile.name.isNotEmpty ? profile.name : 'MND Customer';
    final String displayPhone = profile.phone.isNotEmpty
        ? profile.phone
        : (profile.email ?? 'No contact info');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: () => context.push(AppRoutes.customerEditProfile),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: <Widget>[
                Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    CustomerProfileAvatar(
                      profile: profile,
                      size: 52,
                    ),
                    if (profile.isProfileComplete)
                      Positioned(
                        right: -1,
                        bottom: -1,
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(1.5),
                          child: const Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: AppColors.brandPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        displayPhone,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF94A3B8),
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsSectionHeader extends StatelessWidget {
  const _SettingsSectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8, top: 20),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: Color(0xFF64748B),
        ),
      ),
    );
  }
}

class _SettingsGroupCard extends StatelessWidget {
  const _SettingsGroupCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

class _SettingsCardItem extends StatelessWidget {
  const _SettingsCardItem({
    required this.child,
    this.borderColor,
  });

  final Widget child;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor ?? const Color(0xFFE2E8F0)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _SettingsRowTile extends StatelessWidget {
  const _SettingsRowTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badgeText,
    this.iconColor,
    this.iconBgColor,
    this.titleColor,
    this.chevronColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? badgeText;
  final Color? iconColor;
  final Color? iconBgColor;
  final Color? titleColor;
  final Color? chevronColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBgColor ?? const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: iconColor ?? const Color(0xFF2563EB),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: titleColor ?? AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              if (badgeText != null) ...<Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    badgeText!,
                    style: const TextStyle(
                      color: Color(0xFF2563EB),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Icon(
                Icons.chevron_right_rounded,
                color: chevronColor ?? const Color(0xFF94A3B8),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      thickness: 1,
      color: Color(0xFFF1F5F9),
      indent: 70,
    );
  }
}

class _SignedOutBody extends StatelessWidget {
  const _SignedOutBody({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final double bottomClearance =
        floatingNavTotalHeight(context) + AppSpacing.md;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        bottomClearance,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: MndPremiumCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            borderRadius: AppColors.cardRadiusLg,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.settings_suggest_rounded,
                    size: 44,
                    color: AppColors.brandPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'MND Settings',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Sign in to manage your saved addresses, notification preferences, language, and account security.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onSignIn,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppColors.buttonRadius),
                      ),
                    ),
                    icon: const Icon(Icons.login_rounded, size: 20),
                    label: const Text(
                      'Sign In / Register',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
