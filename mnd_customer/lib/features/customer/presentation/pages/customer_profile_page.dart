import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_delivery_app/app/providers/locale_provider.dart';
import 'package:mnd_delivery_app/core/config/env_config.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/config/app_feature_flags.dart';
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
              border: Border.all(color: const Color(0xFFEADFC8)),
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
                color: Color(0xFF2E0A00),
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
            color: Color(0xFF2E0A00),
          ),
        ),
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
      applicationLegalese: '© BRUM Delivery\n${LegalUrls.supportEmail}',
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
        _SettingsHero(
          profile: profile,
          actions: <_HeroAction>[
            _HeroAction(
              icon: Icons.location_on_rounded,
              label: 'Addresses',
              onTap: () => context.push(AppRoutes.customerSavedAddresses),
            ),
            _HeroAction(
              icon: Icons.notifications_rounded,
              label: 'Alerts',
              onTap: () => context.push(AppRoutes.customerNotificationSettings),
            ),
            _HeroAction(
              icon: Icons.translate_rounded,
              label: currentLocaleName,
              onTap: () => context.push(AppRoutes.customerLanguage),
            ),
            if (AppFeatureFlags.enableFoodAndGrocery)
              _HeroAction(
                icon: Icons.favorite_rounded,
                label: 'Favorites',
                onTap: () => context.push(AppRoutes.customerFavorites),
              ),
          ],
        ),
        const SizedBox(height: 14),
        _InviteBanner(onTap: () => context.push(AppRoutes.customerReferral)),
        const _SettingsSectionHeader(title: 'Help & legal'),
        _SettingsGroupCard(
          children: <Widget>[
            _SettingsRowTile(
              icon: Icons.headset_mic_rounded,
              title: 'Help & Live Support',
              onTap: () => context.push(AppRoutes.customerSupport),
            ),
            const _SettingsDivider(),
            _SettingsRowTile(
              icon: Icons.shield_rounded,
              title: 'Privacy Policy',
              onTap: () => context.push(AppRoutes.customerPrivacy),
            ),
            const _SettingsDivider(),
            _SettingsRowTile(
              icon: Icons.description_rounded,
              title: 'Terms of Service',
              onTap: () => context.push(AppRoutes.customerTerms),
            ),
            const _SettingsDivider(),
            _SettingsRowTile(
              icon: Icons.receipt_long_rounded,
              title: 'Refund & Cancellation Policy',
              onTap: () => context.push(AppRoutes.customerRefund),
            ),
            const _SettingsDivider(),
            _SettingsRowTile(
              icon: Icons.info_rounded,
              title: 'About BRUM App',
              onTap: () => _showAbout(context),
            ),
          ],
        ),
        const _SettingsSectionHeader(title: 'Account'),
        _SettingsGroupCard(
          children: <Widget>[
            _SettingsRowTile(
              icon: Icons.logout_rounded,
              title: 'Sign Out',
              onTap: () => _handleSignOut(context, ref),
            ),
            const _SettingsDivider(),
            _SettingsRowTile(
              icon: Icons.delete_outline_rounded,
              iconBgColor: const Color(0xFFFEE2E2),
              iconColor: AppColors.error,
              title: 'Delete Account',
              titleColor: AppColors.error,
              chevronColor: AppColors.error,
              onTap: () => _handleDeleteAccount(context, ref),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const _VersionFooter(),
      ],
    );
  }
}

class _HeroAction {
  const _HeroAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

/// Profile header: identity row + quick actions in one deep-brown card.
class _SettingsHero extends StatelessWidget {
  const _SettingsHero({required this.profile, required this.actions});

  final CustomerProfile profile;
  final List<_HeroAction> actions;

  static const Color _cardTop = Color(0xFF3F1406);
  static const Color _cardBottom = Color(0xFF2E0A00);

  @override
  Widget build(BuildContext context) {
    final String displayName =
        profile.name.isNotEmpty ? profile.name : 'BRUM Customer';
    final String displayPhone = profile.phone.isNotEmpty
        ? profile.phone
        : (profile.email ?? 'No contact info');

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[_cardTop, _cardBottom],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: _cardBottom.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          Positioned(
            top: -56,
            right: -36,
            child: _GlowCircle(
              size: 170,
              color: AppColors.brandPrimary.withValues(alpha: 0.38),
            ),
          ),
          Positioned(
            bottom: -70,
            left: -50,
            child: _GlowCircle(
              size: 150,
              color: AppColors.brandPrimaryLight.withValues(alpha: 0.16),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: <Color>[
                            AppColors.brandPrimaryLight,
                            AppColors.brandPrimary,
                          ],
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: CustomerProfileAvatar(profile: profile, size: 60),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: <Widget>[
                              Icon(
                                Icons.phone_iphone_rounded,
                                size: 13,
                                color: Colors.white.withValues(alpha: 0.65),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  displayPhone,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white.withValues(alpha: 0.72),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: AppColors.brandPrimary,
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => context.push(AppRoutes.customerEditProfile),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.edit_rounded,
                                size: 14,
                                color: AppColors.onBrand,
                              ),
                              SizedBox(width: 5),
                              Text(
                                'Edit',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.onBrand,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      children: <Widget>[
                        for (int i = 0; i < actions.length; i++) ...<Widget>[
                          if (i > 0)
                            VerticalDivider(
                              width: 1,
                              thickness: 1,
                              indent: 14,
                              endIndent: 14,
                              color: Colors.white.withValues(alpha: 0.12),
                            ),
                          Expanded(child: _HeroActionButton(action: actions[i])),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: <Color>[color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

class _HeroActionButton extends StatelessWidget {
  const _HeroActionButton({required this.action});

  final _HeroAction action;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: action.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.brandPrimary.withValues(alpha: 0.22),
                shape: BoxShape.circle,
              ),
              child: Icon(
                action.icon,
                size: 19,
                color: AppColors.brandPrimaryLight,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              action.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InviteBanner extends StatelessWidget {
  const _InviteBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFF1CC),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.card_giftcard_rounded,
                color: AppColors.brandPrimaryDark,
                size: 26,
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Invite & Earn',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Invite friends and earn rewards',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                color: AppColors.brandPrimaryDark,
                size: 20,
              ),
            ],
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
      padding: const EdgeInsets.only(left: 4, bottom: 8, top: 22),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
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
        border: Border.all(color: const Color(0xFFEADFC8)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

class _SettingsRowTile extends StatelessWidget {
  const _SettingsRowTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.iconColor,
    this.iconBgColor,
    this.titleColor,
    this.chevronColor,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? iconBgColor;
  final Color? titleColor;
  final Color? chevronColor;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: <Widget>[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBgColor ?? const Color(0xFFFFF6D6),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                icon,
                size: 19,
                color: iconColor ?? AppColors.brandPrimary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: titleColor ?? AppColors.textPrimary,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: chevronColor ?? const Color(0xFFA89A93),
              size: 20,
            ),
          ],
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
      color: Color(0xFFF7F0DC),
      indent: 62,
    );
  }
}

class _VersionFooter extends StatelessWidget {
  const _VersionFooter();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FutureBuilder<PackageInfo>(
        future: PackageInfo.fromPlatform(),
        builder: (BuildContext context, AsyncSnapshot<PackageInfo> snap) {
          final PackageInfo? info = snap.data;
          return Column(
            children: <Widget>[
              const Text(
                'BRUM Delivery App',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF4A3A33),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                info == null
                    ? ''
                    : 'Version ${info.version} (Build ${info.buildNumber})',
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFFA89A93),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          );
        },
      ),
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
                    color: const Color(0xFFFFF6D6),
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
                  'BRUM Settings',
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
