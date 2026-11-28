import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mnd_shop/app/providers/firebase_providers.dart';
import 'package:mnd_shop/app/providers/locale_provider.dart';
import 'package:mnd_shop/app/providers/theme_mode_provider.dart';
import 'package:mnd_shop/app/providers/vendor_shell_tab_provider.dart';
import 'package:mnd_shop/core/constants/app_colors.dart';
import 'package:mnd_shop/core/locale/vendor_ta_fallback.dart';
import 'package:mnd_shop/core/media/shop_cover_image_spec.dart';
import 'package:mnd_shop/core/utils/user_facing_error.dart';
import 'package:mnd_shop/core/widgets/vendor_shell_ui.dart';
import 'package:mnd_shop/features/billing/presentation/pages/vendor_monthly_fees_page.dart';
import 'package:mnd_shop/features/billing/presentation/pages/vendor_payouts_page.dart';
import 'package:mnd_shop/features/coupons/presentation/pages/vendor_coupons_page.dart';
import 'package:mnd_shop/features/ratings/presentation/pages/vendor_reviews_page.dart';
import 'package:mnd_shop/features/support/presentation/pages/vendor_support_chat_page.dart';
import 'package:mnd_shop/features/dashboard/domain/vendor_open_hours.dart';
import 'package:mnd_shop/features/orders/data/vendor_orders_repository.dart';
import 'package:mnd_shop/features/orders/presentation/providers/vendor_order_board_provider.dart';
import 'package:mnd_shop/features/products/presentation/providers/vendor_session_store_providers.dart';
import 'package:mnd_shop/features/products/presentation/providers/vendor_store_id_provider.dart';
import 'package:mnd_shop/features/profile/data/vendor_account_deletion_repository.dart';
import 'package:mnd_shop/features/profile/presentation/pages/vendor_language_page.dart';
import 'package:mnd_shop/features/profile/presentation/pages/vendor_notification_settings_page.dart';
import 'package:mnd_shop/features/profile/presentation/pages/vendor_profile_page.dart';
import 'package:mnd_shop/features/profile/presentation/pages/vendor_settings_actions.dart';
import 'package:mnd_shop/features/auth/domain/vendor_deletion_status.dart';
import 'package:mnd_shop/features/auth/presentation/widgets/shop_legal_policy_dialog.dart';
import 'package:mnd_shop/features/profile/presentation/pages/vendor_shop_gallery_page.dart';
import 'package:mnd_shop/features/profile/presentation/widgets/vendor_settings_tiles.dart';
import 'package:mnd_shop/features/jobs/presentation/pages/vendor_jobs_page.dart';
import 'package:mnd_shop/features/reports/presentation/pages/vendor_reports_page.dart';
import 'package:mnd_shop/features/dashboard/presentation/widgets/vendor_pill_bottom_nav.dart';

/// Tracks whether a "Close shop account" request is in flight, so the tile
/// can't be re-tapped to fire a second reauthenticate/deletion request
/// while the first is still processing.
///
/// autoDispose matters here: on success this page unmounts (via signOut())
/// before the `finally` block's `context.mounted` guard lets it reset the
/// flag back to false, so a plain (non-autoDispose) StateProvider would
/// keep reporting "busy" for the rest of the app process — permanently
/// disabling this tile for whichever vendor account signs in next on the
/// same app instance. autoDispose discards the state as soon as nothing
/// watches it (i.e. once this page unmounts), so the next time this page
/// is built it starts fresh.
final AutoDisposeStateProvider<bool> _vendorAccountDeletionBusyProvider =
    StateProvider.autoDispose<bool>((Ref ref) => false);

/// Hub tab: shop identity, settings shortcuts, preferences, and account.
class VendorSettingsPage extends ConsumerWidget {
  const VendorSettingsPage({super.key});

  static Color _primaryText(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return theme.brightness == Brightness.dark
        ? theme.colorScheme.onSurface
        : AppColors.textCharcoal;
  }

  static String resolveShopImageUrl(Map<String, dynamic>? doc) {
    if (doc == null) {
      return '';
    }
    final String direct = (doc['imageUrl'] as String?)?.trim() ?? '';
    if (direct.isNotEmpty) {
      return direct;
    }
    final List<dynamic>? gallery = doc['galleryImageUrls'] as List<dynamic>?;
    if (gallery != null && gallery.isNotEmpty) {
      return (gallery.first as String?)?.trim() ?? '';
    }
    return '';
  }

  static String _approvalLabel(BuildContext context, String? approval) {
    switch (approval) {
      case 'pending':
        return _vTxt(
          context,
          en: 'Pending approval',
          si: 'අනුමැතිය බලාපොරොත්තුයි',
        );
      case 'rejected':
        return _vTxt(context, en: 'Rejected', si: 'ප්‍රතික්ෂේපයි');
      case 'approved':
        return _vTxt(context, en: 'Approved', si: 'අනුමතයි');
      default:
        return approval == null || approval.isEmpty
            ? _vTxt(context, en: 'Approved', si: 'අනුමතයි')
            : approval;
    }
  }

  static Color _approvalColor(String? approval, ColorScheme cs) {
    switch (approval) {
      case 'pending':
        return const Color(0xFFB8860B);
      case 'rejected':
        return cs.error;
      default:
        return const Color(0xFF2A7F3A);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final Map<String, dynamic>? doc = ref
        .watch(vendorAccountDocDataProvider)
        .valueOrNull;
    final String shopName = ref.watch(vendorShopDisplayNameProvider);
    final String imageUrl = resolveShopImageUrl(doc);
    final String? approval = doc?['approvalStatus'] as String?;
    final bool canToggleLive =
        approval == null || approval.isEmpty || approval == 'approved';
    // Login email lives in Firebase Auth, not the publicly-readable vendor
    // doc — read it straight from the signed-in user.
    final String email =
        ref.watch(firebaseAuthProvider).currentUser?.email?.trim() ?? '';
    final Locale? locale = ref.watch(appLocaleProvider).valueOrNull;
    final double gutter = vendorResponsiveHorizontalPadding(context);

    return Scaffold(
      backgroundColor: theme.brightness == Brightness.dark
          ? cs.surface
          : AppColors.canvas,
      appBar: AppBar(
        title: Text(_vTxt(context, en: 'Settings', si: 'සැකසුම්')),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: theme.textTheme.titleLarge?.copyWith(
          color: _primaryText(context),
          fontWeight: FontWeight.w700,
        ),
      ),
      body: VendorResponsiveContent(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            gutter,
            4,
            gutter,
            VendorPillBottomNav.scrollBottomPadding(
              context,
              extra: 0,
              includeOuterMargin: false,
            ),
          ),
          children: <Widget>[
            _ShopIdentityHeader(
              imageUrl: imageUrl,
              shopName: shopName,
              approvalLabel: _approvalLabel(context, approval),
              approvalColor: _approvalColor(approval, cs),
              onAvatarTap: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const VendorShopGalleryPage(),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            VendorSettingsSectionTitle(
              label: _vTxt(context, en: 'Business', si: 'ව්‍යාපාරය'),
            ),
            const SizedBox(height: 10),
            _StoreOpenSwitchTile(canToggle: canToggleLive),
            const SizedBox(height: 20),
            VendorSettingsSectionTitle(
              label: _vTxt(context, en: 'Preferences', si: 'මනාපයන්'),
            ),
            const SizedBox(height: 10),
            const _DarkModeSwitchTile(),
            VendorSettingsNavTile(
              icon: Icons.notifications_outlined,
              label: _vTxt(
                context,
                en: 'Notification preferences',
                si: 'දැනුම්දීම් මනාප',
              ),
              subtitle: _vTxt(
                context,
                en: 'Sounds and in-app alerts',
                si: 'ශබ්ද සහ app දැනුම්දීම්',
              ),
              onTap: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const VendorNotificationSettingsPage(),
                  ),
                );
              },
            ),
            VendorSettingsNavTile(
              icon: Icons.language_rounded,
              label: _vTxt(context, en: 'Language', si: 'භාෂාව'),
              subtitle: describeAppLocaleChoice(locale),
              onTap: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const VendorLanguagePage(),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            VendorSettingsSectionTitle(
              label: _vTxt(context, en: 'Support', si: 'සහාය'),
            ),
            const SizedBox(height: 10),
            VendorSettingsNavTile(
              icon: Icons.lock_reset_rounded,
              label: _vTxt(
                context,
                en: 'Change password',
                si: 'මුරපදය වෙනස් කරන්න',
              ),
              subtitle: _vTxt(
                context,
                en: 'Send reset link to your email',
                si: 'email එකට reset link එක යවන්න',
              ),
              onTap: () {
                VendorSettingsActions.sendPasswordResetEmail(
                  context,
                  email: email,
                  auth: ref.read(firebaseAuthProvider),
                );
              },
            ),
            VendorSettingsNavTile(
              icon: Icons.help_outline_rounded,
              label: _vTxt(context, en: 'Help & support', si: 'උදව් සහ සහාය'),
              subtitle: _vTxt(
                context,
                en: 'Chat with our support team',
                si: 'අපේ support team එකත් සමග chat කරන්න',
              ),
              onTap: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const VendorSupportChatPage(),
                  ),
                );
              },
            ),
            VendorSettingsNavTile(
              icon: Icons.info_outline_rounded,
              label: _vTxt(context, en: 'About BRUM Shop', si: 'BRUM Shop ගැන'),
              onTap: () => VendorSettingsActions.showAboutDialog(context),
            ),
            VendorSettingsNavTile(
              icon: Icons.privacy_tip_outlined,
              label: _vTxt(
                context,
                en: 'Privacy Policy',
                si: 'රහස්‍යතා ප්‍රතිපත්තිය',
              ),
              subtitle: _vTxt(
                context,
                en: 'How we handle shop data',
                si: 'කඩ දත්ත හසුරුවන ආකාරය',
              ),
              onTap: () => showShopLegalPolicyDialog(
                context,
                type: ShopLegalPolicyType.privacy,
              ),
            ),
            VendorSettingsNavTile(
              icon: Icons.description_outlined,
              label: _vTxt(context, en: 'Terms of Service', si: 'සේවා නියම'),
              subtitle: _vTxt(
                context,
                en: 'Vendor platform rules',
                si: 'Vendor වේදිකා නීති',
              ),
              onTap: () => showShopLegalPolicyDialog(
                context,
                type: ShopLegalPolicyType.terms,
              ),
            ),
            const SizedBox(height: 20),
            VendorSettingsSectionTitle(
              label: _vTxt(context, en: 'Account', si: 'ගිණුම'),
            ),
            const SizedBox(height: 10),
            VendorSettingsNavTile(
              icon: Icons.account_balance_wallet_outlined,
              label: _vTxt(context, en: 'Payouts', si: 'ගෙවීම්'),
              subtitle: _vTxt(
                context,
                en: 'View balance and request a payout',
                si: 'ශේෂය බලා ගෙවීමක් ඉල්ලන්න',
              ),
              onTap: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const VendorPayoutsPage(),
                  ),
                );
              },
            ),
            VendorSettingsNavTile(
              icon: Icons.edit_outlined,
              label: _vTxt(context, en: 'Edit profile', si: 'පැතිකඩ සංස්කරණය'),
              onTap: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const VendorProfilePage(),
                  ),
                );
              },
            ),
            VendorSettingsNavTile(
              icon: Icons.insights_outlined,
              label: _vTxt(context, en: 'Reports', si: 'වාර්තා'),
              onTap: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const VendorReportsPage(),
                  ),
                );
              },
            ),
            VendorSettingsNavTile(
              icon: Icons.confirmation_number_outlined,
              label: _vTxt(context, en: 'Coupons', si: 'Coupons'),
              subtitle: _vTxt(
                context,
                en: 'Create promo codes for your store',
                si: 'ඔබේ store එකට promo codes හදන්න',
              ),
              onTap: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const VendorCouponsPage(),
                  ),
                );
              },
            ),
            VendorSettingsNavTile(
              icon: Icons.star_outline_rounded,
              label: _vTxt(context, en: 'Reviews', si: 'ඇගයීම්'),
              subtitle: _vTxt(
                context,
                en: 'See what customers are saying',
                si: 'Customers කියන දේවල් බලන්න',
              ),
              onTap: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const VendorReviewsPage(),
                  ),
                );
              },
            ),
            VendorSettingsNavTile(
              icon: Icons.work_outline_rounded,
              label: _vTxt(context, en: 'Jobs', si: 'රැකියා'),
              subtitle: _vTxt(
                context,
                en: 'Post vacancies and manage applicants',
                si: 'රැකියා පළ කර අයදුම්කරුවන් කළමනාකරණය කරන්න',
              ),
              onTap: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const VendorJobsPage(),
                  ),
                );
              },
            ),
            VendorSettingsNavTile(
              icon: Icons.receipt_long_outlined,
              label: _vTxt(
                context,
                en: 'Monthly platform fees',
                si: 'මාසික වේදිකා ගාස්තු',
              ),
              subtitle: _vTxt(
                context,
                en: 'View invoices and payment status',
                si: 'ඉන්වොයිස් සහ ගෙවීම් තත්ත්වය බලන්න',
              ),
              onTap: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const VendorMonthlyFeesPage(),
                  ),
                );
              },
            ),
            if (VendorDeletionStatus.canRequestDeletion(doc))
              VendorSettingsNavTile(
                icon: Icons.delete_outline_rounded,
                label: _vTxt(
                  context,
                  en: 'Close shop account',
                  si: 'Close shop account',
                ),
                subtitle: _vTxt(
                  context,
                  en: 'Permanently close this shop and remove sign-in',
                  si: 'Permanently close this shop and remove sign-in',
                ),
                onTap: ref.watch(_vendorAccountDeletionBusyProvider)
                    ? null
                    : () => _requestAccountDeletion(context, ref, shopName),
              ),
            VendorSettingsNavTile(
              icon: Icons.logout_rounded,
              label: _vTxt(context, en: 'Log out', si: 'ඉවත් වන්න'),
              trimBottomSpacing: true,
              onTap: () async {
                final bool? ok = await VendorSettingsActions.confirmLogout(
                  context,
                );
                if (ok != true || !context.mounted) {
                  return;
                }
                final String vendorId =
                    ref.read(vendorEffectiveStoreIdProvider).trim();
                await ref
                    .read(shopFirebaseMessagingServiceProvider)
                    .clearDeviceToken(vendorId: vendorId);
                await ref.read(vendorStoreIdProvider.notifier).setStoreId('');
                ref.invalidate(vendorShellTabIndexProvider);
                await ref.read(firebaseAuthProvider).signOut();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _requestAccountDeletion(
    BuildContext context,
    WidgetRef ref,
    String shopName,
  ) async {
    final User? user = ref.read(firebaseAuthProvider).currentUser;
    final String email = user?.email?.trim() ?? '';
    if (user == null || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sign in again to request account deletion.'),
        ),
      );
      return;
    }

    final _AccountDeletionInput? input = await showDialog<_AccountDeletionInput>(
      context: context,
      builder: (BuildContext ctx) => _AccountDeletionDialog(shopName: shopName),
    );
    if (input == null || !context.mounted) {
      return;
    }
    if (input.password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your password to continue.')),
      );
      return;
    }

    ref.read(_vendorAccountDeletionBusyProvider.notifier).state = true;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Closing shop account...')),
    );
    try {
      final AuthCredential credential = EmailAuthProvider.credential(
        email: email,
        password: input.password,
      );
      await user.reauthenticateWithCredential(credential);
      await ref
          .read(vendorAccountDeletionRepositoryProvider)
          .requestDeletion(reason: input.reason);
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext ctx) => AlertDialog(
          title: const Text('Shop account closed'),
          content: const Text(
            'Your shop is now closed for new orders and your sign-in has been '
            'removed. BRUM may keep order, payout, and tax records where required '
            'by law.\n\nYou will be signed out now.',
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      if (!context.mounted) {
        return;
      }
      final String vendorId = ref.read(vendorEffectiveStoreIdProvider).trim();
      await ref
          .read(shopFirebaseMessagingServiceProvider)
          .clearDeviceToken(vendorId: vendorId);
      await ref.read(vendorStoreIdProvider.notifier).setStoreId('');
      ref.invalidate(vendorShellTabIndexProvider);
      await ref.read(firebaseAuthProvider).signOut();
    } on FirebaseAuthException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        final String message = e.code == 'wrong-password' ||
                e.code == 'invalid-credential'
            ? 'Incorrect password. Try again.'
            : 'Could not verify your password. Sign in again.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } on VendorAccountDeletionException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFacingError(
                e,
                fallback: 'Could not close shop account. Please try again.',
              ),
            ),
          ),
        );
      }
    } finally {
      // On success the account gets signed out above, which unmounts this
      // page — only clear the flag when it's still around to see it.
      if (context.mounted) {
        ref.read(_vendorAccountDeletionBusyProvider.notifier).state = false;
      }
    }
  }
}

class _AccountDeletionInput {
  const _AccountDeletionInput({
    required this.password,
    required this.reason,
  });

  final String password;
  final String reason;
}

class _AccountDeletionDialog extends StatefulWidget {
  const _AccountDeletionDialog({required this.shopName});

  final String shopName;

  @override
  State<_AccountDeletionDialog> createState() => _AccountDeletionDialogState();
}

class _AccountDeletionDialogState extends State<_AccountDeletionDialog> {
  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.pop(
      context,
      _AccountDeletionInput(
        password: _passwordController.text,
        reason: _reasonController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Close shop account'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'This permanently closes ${widget.shopName} for new orders and '
              'removes your BRUM Shop sign-in immediately.',
            ),
            const SizedBox(height: 12),
            const Text(
              'Completed orders, payouts, tax, and legal records may be kept '
              'where required. This cannot be undone from the app.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Confirm password',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reasonController,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Reason (optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          child: const Text('Close account'),
        ),
      ],
    );
  }
}

class _StoreOpenSwitchTile extends ConsumerStatefulWidget {
  const _StoreOpenSwitchTile({required this.canToggle});

  final bool canToggle;

  @override
  ConsumerState<_StoreOpenSwitchTile> createState() =>
      _StoreOpenSwitchTileState();
}

class _StoreOpenSwitchTileState extends ConsumerState<_StoreOpenSwitchTile> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final String storeId = ref.read(vendorEffectiveStoreIdProvider).trim();
      if (storeId.isEmpty) {
        return;
      }
      ref
          .read(vendorOrdersRepositoryProvider)
          .syncVendorOpenStatusFromSchedule(storeId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool canToggle = widget.canToggle;
    final String storeId = ref.watch(vendorEffectiveStoreIdProvider).trim();
    final AsyncValue<bool> activeAsync = ref.watch(vendorStoreActiveProvider);
    final bool isOpen = activeAsync.valueOrNull ?? true;
    final bool busy = activeAsync.isLoading;
    final Map<String, dynamic>? doc =
        ref.watch(vendorAccountDocDataProvider).valueOrNull;
    final DateTime? openOverrideUntil = () {
      final Object? raw = doc?['openOverrideUntil'];
      if (raw is Timestamp) {
        return raw.toDate();
      }
      return null;
    }();
    final String subtitle = localizeVendorOpenSubtitle(
      vendorOpenStatusSubtitle(
        isOpen: isOpen && canToggle,
        now: DateTime.now(),
        openingHours: doc?['openingHours'],
        openOverrideUntil: openOverrideUntil,
        canToggle: canToggle,
      ),
      languageCode: Localizations.localeOf(context).languageCode,
    );

    return VendorSettingsSwitchTile(
      icon: Icons.storefront_rounded,
      label: _vTxt(context, en: 'Open for orders', si: 'ඇණවුම් සඳහා විවෘතයි'),
      subtitle: subtitle,
      value: isOpen && canToggle,
      onChanged: !canToggle || busy || storeId.isEmpty
          ? null
          : (bool value) async {
              if (!canToggle) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      _vTxt(
                        context,
                        en: 'Your shop must be approved before going live.',
                        si: 'Live වෙන්න පෙර ඔබගේ සාප්පුව අනුමත විය යුතුය.',
                      ),
                    ),
                  ),
                );
                return;
              }
              if (storeId.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      _vTxt(
                        context,
                        en: 'Set store ID under Products first.',
                        si: 'මුලින් Products යටතේ store ID සකසන්න.',
                      ),
                    ),
                  ),
                );
                return;
              }
              final String? err = await ref
                  .read(vendorOrdersRepositoryProvider)
                  .setVendorActive(storeId, value);
              if (context.mounted && err != null) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(err)));
              }
            },
    );
  }
}

class _DarkModeSwitchTile extends ConsumerWidget {
  const _DarkModeSwitchTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AsyncValue<ThemeMode> modeAsync = ref.watch(themeModeProvider);
    final bool isDark = theme.brightness == Brightness.dark;
    final bool busy = modeAsync.isLoading;

    return VendorSettingsSwitchTile(
      icon: isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
      label: _vTxt(context, en: 'Dark mode', si: 'අඳුරු තේමාව'),
      subtitle: _vTxt(
        context,
        en: 'Light or dark theme for the app',
        si: 'යෙදුම සඳහා දීප්තිමත් හෝ අඳුරු තේමාව',
      ),
      value: isDark,
      onChanged: busy
          ? null
          : (bool enabled) {
              ref
                  .read(themeModeProvider.notifier)
                  .setThemeMode(enabled ? ThemeMode.dark : ThemeMode.light);
            },
    );
  }
}

String _vTxt(
  BuildContext context, {
  required String en,
  required String si,
  String? ta,
}) {
  final String languageCode = Localizations.localeOf(context).languageCode;
  if (languageCode == 'si') return si;
  if (languageCode == 'ta') return ta ?? vendorTamilFallback(en);
  return en;
}

class _ShopIdentityHeader extends StatelessWidget {
  const _ShopIdentityHeader({
    required this.imageUrl,
    required this.shopName,
    required this.approvalLabel,
    required this.approvalColor,
    this.onAvatarTap,
  });

  final String imageUrl;
  final String shopName;
  final String approvalLabel;
  final Color approvalColor;
  final VoidCallback? onAvatarTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    const BorderRadius imageRadius = BorderRadius.all(Radius.circular(16));

    Widget placeholder() {
      return ColoredBox(
        color: AppColors.primaryBlue.withValues(alpha: 0.12),
        child: Center(
          child: Icon(
            Icons.storefront_rounded,
            size: 48,
            color: AppColors.primaryBlue,
          ),
        ),
      );
    }

    return Column(
      children: <Widget>[
        GestureDetector(
          onTap: onAvatarTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: imageRadius,
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.primaryBlue.withValues(alpha: 0.18),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: AspectRatio(
              // Matches crop/upload: 1432×800 → same wide cover customers see.
              aspectRatio: ShopCoverImageSpec.previewAspectRatio,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  ClipRRect(
                    borderRadius: imageRadius,
                    child: imageUrl.isEmpty
                        ? placeholder()
                        : Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => placeholder(),
                            loadingBuilder:
                                (_, Widget child, ImageChunkEvent? loading) {
                                  if (loading == null) {
                                    return child;
                                  }
                                  return Center(
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primaryBlue.withValues(
                                        alpha: 0.7,
                                      ),
                                    ),
                                  );
                                },
                          ),
                  ),
                  if (onAvatarTap != null)
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: Material(
                        color: AppColors.primaryBlue,
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(
                            Icons.camera_alt_rounded,
                            size: 18,
                            color: cs.onPrimary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          shopName,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: VendorSettingsPage._primaryText(context),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: approvalColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: approvalColor.withValues(alpha: 0.4)),
          ),
          child: Text(
            approvalLabel,
            style: theme.textTheme.labelMedium?.copyWith(
              color: approvalColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
