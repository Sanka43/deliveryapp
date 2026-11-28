import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';
import 'package:mnd_delivery_app/core/constants/app_routes.dart';
import 'package:mnd_delivery_app/core/constants/app_spacing.dart';
import 'package:mnd_delivery_app/features/customer/data/saved_address.dart';
import 'package:mnd_delivery_app/features/customer/presentation/providers/customer_notifications_provider.dart';
import 'package:mnd_delivery_app/features/customer/presentation/providers/customer_profile_provider.dart';
import 'package:mnd_delivery_app/features/customer/presentation/providers/saved_addresses_provider.dart';

/// Content below status bar (avatar + deliver-to + bell).
const double kCustomerHomeHeaderContentHeight = 60;

double customerHomeHeaderTotalHeight(BuildContext context) {
  return MediaQuery.paddingOf(context).top + kCustomerHomeHeaderContentHeight;
}

String _capitalizeWord(String word) {
  if (word.isEmpty) {
    return word;
  }
  if (word.length == 1) {
    return word.toUpperCase();
  }
  return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
}

String? _displayNameFromProfile(String? name) {
  if (name == null) {
    return null;
  }
  final String trimmed = name.trim();
  if (trimmed.isEmpty) {
    return null;
  }
  final List<String> parts =
      trimmed.split(RegExp(r'\s+')).where((String s) => s.isNotEmpty).toList();
  if (parts.isEmpty) {
    return null;
  }
  if (parts.length == 1) {
    return _capitalizeWord(parts.first);
  }
  return '${_capitalizeWord(parts.first)} ${_capitalizeWord(parts[1])}';
}

SavedAddress? _preferredAddress(List<SavedAddress> addresses) {
  for (final SavedAddress a in addresses) {
    if (a.isDefault) {
      return a;
    }
  }
  return addresses.isEmpty ? null : addresses.first;
}

class CustomerHomeHeaderSection extends ConsumerWidget {
  const CustomerHomeHeaderSection({
    required this.horizontalPadding,
    super.key,
  });

  final double horizontalPadding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(customerProfileStreamProvider).asData?.value;
    final String? displayName = _displayNameFromProfile(profile?.name);
    final List<SavedAddress> addresses =
        ref.watch(savedAddressesStreamProvider).asData?.value ??
            const <SavedAddress>[];
    final SavedAddress? address = _preferredAddress(addresses);
    final String deliverLabel = address != null
        ? (address.label.trim().isNotEmpty
            ? address.label.trim()
            : address.line1.trim())
        : 'Add delivery address';
    final String greeting = _greeting(DateTime.now().hour);
    final String? firstName = displayName?.split(' ').first;
    final TextTheme text = Theme.of(context).textTheme;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          AppSpacing.xs,
          horizontalPadding,
          AppSpacing.sm,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    firstName == null ? greeting : '$greeting, $firstName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      height: 1.15,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Semantics(
                    button: true,
                    label: 'Change delivery address, currently $deliverLabel',
                    child: InkWell(
                      onTap: () =>
                          context.push(AppRoutes.customerSavedAddresses),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(6, 3, 4, 3),
                        decoration: BoxDecoration(
                          color: AppColors.brandPrimary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.location_on_rounded,
                              size: 14,
                              color: AppColors.brandPrimary,
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                deliverLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  height: 1.1,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: AppColors.textPrimary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _NotificationBellButton(
              tooltip: 'Notifications',
              hasUnread: (ref
                          .watch(customerUnreadNotificationCountProvider)
                          .asData
                          ?.value ??
                      0) >
                  0,
              onTap: () => context.push(AppRoutes.customerNotifications),
            ),
          ],
        ),
      ),
    );
  }
}

String _greeting(int hour) {
  if (hour < 12) {
    return 'Good morning';
  }
  if (hour < 17) {
    return 'Good afternoon';
  }
  return 'Good evening';
}

class _NotificationBellButton extends StatelessWidget {
  const _NotificationBellButton({
    required this.onTap,
    this.hasUnread = false,
    this.tooltip = 'Notifications',
  });

  final VoidCallback onTap;
  final bool hasUnread;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.white,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 42,
              height: 42,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  const Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.textPrimary,
                    size: 24,
                  ),
                  if (hasUnread)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.brandPrimary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
