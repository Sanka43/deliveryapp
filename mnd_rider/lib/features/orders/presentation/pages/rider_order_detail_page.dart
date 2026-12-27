import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/constants/route_paths.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/core/utils/user_facing_error.dart';
import 'package:mnd_rider/core/widgets/rider_error_state.dart';
import 'package:mnd_rider/core/widgets/rider_primary_cta.dart';
import 'package:mnd_rider/core/widgets/rider_snackbar.dart';
import 'package:mnd_rider/features/orders/data/rider_orders_repository.dart';
import 'package:mnd_rider/features/orders/domain/rider_order_detail.dart';
import 'package:mnd_rider/features/orders/presentation/providers/vendor_phone_provider.dart';
import 'package:mnd_rider/features/orders/presentation/widgets/rider_order_type_badges.dart';
import 'package:url_launcher/url_launcher.dart';

String _humanOrderStatus(BuildContext context, String raw) {
  switch (raw.trim().toLowerCase()) {
    case 'ready_for_pickup':
    case 'ready':
      return context.l10n.statusReadyForPickup;
    case 'picked_up':
      return context.l10n.pickedUpButton;
    case 'on_the_way':
    case 'out_for_delivery':
      return context.l10n.statusOnTheWay;
    case 'delivered':
      return context.l10n.deliveredButton;
    case 'cancelled':
      return context.l10n.statusCancelled;
    case 'accepted':
      return context.l10n.statusAccepted;
    default:
      return raw.replaceAll('_', ' ');
  }
}

class RiderOrderDetailPage extends ConsumerWidget {
  const RiderOrderDetailPage({super.key, required this.orderId});

  final String orderId;

  Future<void> _callPhone(BuildContext context, String phone) async {
    final String digits = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (digits.isEmpty) {
      return;
    }
    final Uri uri = Uri(scheme: 'tel', path: digits);
    if (!await launchUrl(uri) && context.mounted) {
      showRiderSnackBar(context, context.l10n.couldNotOpenDialer);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<RiderOrderDetail?> orderAsync = ref.watch(
      riderOrderDetailProvider(orderId),
    );

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      appBar: AppBar(title: Text(context.l10n.orderDetailsTitle)),
      body: orderAsync.when(
        data: (RiderOrderDetail? order) {
          if (order == null) {
            return Center(child: Text(context.l10n.orderNotFound));
          }
          final String? shopPhone = ref
              .watch(vendorPhoneProvider(order.vendorId))
              .valueOrNull;
          return _Body(
            order: order,
            shopPhone: shopPhone,
            onCallCustomer: () =>
                _callPhone(context, order.deliveryAddress.phone),
            onCallShop: shopPhone == null || shopPhone.isEmpty
                ? null
                : () => _callPhone(context, shopPhone),
            onContinueTrip: order.isActiveDelivery
                ? () {
                    context.push(
                      '${RoutePaths.trip}/${order.id}',
                      extra: order,
                    );
                  }
                : null,
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object e, _) => Center(
          child: RiderErrorState(
            message: userFacingError(e),
            onRetry: () => ref.invalidate(riderOrderDetailProvider(orderId)),
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.order,
    required this.onCallCustomer,
    this.onCallShop,
    this.shopPhone,
    this.onContinueTrip,
  });

  final RiderOrderDetail order;
  final VoidCallback onCallCustomer;
  final VoidCallback? onCallShop;
  final String? shopPhone;
  final VoidCallback? onContinueTrip;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final Color statusColor = switch (order.status) {
      'delivered' => AppColors.onlineGreen,
      'cancelled' => cs.error,
      _ => cs.primary,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: <Widget>[
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.onlineGreen.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.delivery_dining_rounded,
                      color: AppColors.onlineGreen,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          order.storeName,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          order.referenceForDisplay,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontFamily: 'monospace',
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      _humanOrderStatus(context, order.status),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (order.isEmergency) ...<Widget>[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.errorRed.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(
                      AppSpacing.buttonRadius,
                    ),
                    border: Border.all(
                      color: AppColors.errorRed.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.bolt_rounded,
                        color: AppColors.errorRed,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.l10n.emergencyOrderNote,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.errorRed,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (order.isScheduled) ...<Widget>[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(
                      AppSpacing.buttonRadius,
                    ),
                    border: Border.all(
                      color: cs.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.schedule_rounded, color: cs.primary, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.l10n.scheduledForWhen(
                            formatScheduledFor(order.scheduledFor!),
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (order.isPrepaidOnline) ...<Widget>[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.onlineGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(
                      AppSpacing.buttonRadius,
                    ),
                    border: Border.all(
                      color: AppColors.onlineGreen.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.onlineGreen,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.l10n.paidOnlineNoCash,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.onlineGreen,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _MoneyRow(
                  label: context.l10n.deliveryFee,
                  amount: order.deliveryFeeLkr,
                ),
              ] else ...<Widget>[
                if (!order.productsPaid)
                  _MoneyRow(
                    label: context.l10n.subtotalLabel,
                    amount: order.subtotalLkr,
                  ),
                if (order.discountLkr > 0)
                  _MoneyRow(
                    label: context.l10n.discountLabel,
                    amount: -order.discountLkr,
                  ),
                _MoneyRow(
                  label: context.l10n.deliveryFee,
                  amount: order.deliveryFeeLkr,
                ),
                if (order.serviceChargeLkr > 0)
                  _MoneyRow(
                    label: context.l10n.serviceChargeLabel,
                    amount: order.serviceChargeLkr,
                  ),
                const SizedBox(height: 8),
                Divider(
                  height: 1,
                  color: cs.outlineVariant.withValues(alpha: 0.6),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        context.l10n.codToCollect,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                    Text(
                      LkrFormat.money(order.collectAmountLkr()),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: cs.primary,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if ((order.pickupAddress ?? '').isNotEmpty) ...<Widget>[
                _AddressRow(
                  icon: Icons.store_mall_directory_outlined,
                  label: context.l10n.pickupTitle,
                  text: order.pickupAddress!,
                ),
                const SizedBox(height: 12),
              ],
              _AddressRow(
                icon: Icons.location_on_outlined,
                label: context.l10n.dropoffTitle,
                text: order.dropoffAddressSingleLine,
              ),
              if (order.deliveryAddress.phone.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                _AddressRow(
                  icon: Icons.phone_outlined,
                  label: context.l10n.phoneLabel,
                  text: order.deliveryAddress.phone,
                ),
              ],
              if ((order.deliveryNote ?? '').isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                _AddressRow(
                  icon: Icons.sticky_note_2_outlined,
                  label: context.l10n.noteLabel,
                  text: order.deliveryNote!,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                context.l10n.itemsLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 10),
              ...order.items.map(
                (RiderOrderLineItem i) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: <Widget>[
                      Text(
                        '${i.quantity}×',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          i.productName,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: cs.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (onCallShop != null) ...<Widget>[
          SizedBox(
            height: AppSpacing.ctaHeight,
            child: OutlinedButton.icon(
              onPressed: onCallShop,
              icon: const Icon(Icons.storefront_outlined),
              label: Text(context.l10n.callShopButton),
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (order.deliveryAddress.phone.isNotEmpty)
          SizedBox(
            height: AppSpacing.ctaHeight,
            child: OutlinedButton.icon(
              onPressed: onCallCustomer,
              icon: const Icon(Icons.phone_outlined),
              label: Text(context.l10n.callCustomerButton),
            ),
          ),
        if (onContinueTrip != null) ...<Widget>[
          const SizedBox(height: 10),
          RiderPrimaryCta(
            label: context.l10n.continueTripButton,
            icon: Icons.navigation_rounded,
            color: cs.primary,
            foregroundColor: cs.onPrimary,
            height: AppSpacing.ctaHeight,
            onPressed: onContinueTrip,
          ),
        ],
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow({required this.label, required this.amount});

  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            amount < 0
                ? '- ${LkrFormat.money(-amount)}'
                : LkrFormat.money(amount),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: cs.onSurface,
              fontWeight: FontWeight.w600,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _AddressRow extends StatelessWidget {
  const _AddressRow({
    required this.icon,
    required this.label,
    required this.text,
  });

  final IconData icon;
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 18, color: AppColors.offlineGrey),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label.toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: cs.onSurface,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
