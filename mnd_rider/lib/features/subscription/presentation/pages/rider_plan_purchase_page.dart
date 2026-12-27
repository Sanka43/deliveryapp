import 'package:mnd_rider/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/core/constants/route_paths.dart';
import 'package:mnd_rider/core/utils/lkr_format.dart';
import 'package:mnd_rider/core/utils/user_facing_error.dart';
import 'package:mnd_rider/core/widgets/rider_primary_cta.dart';
import 'package:mnd_rider/core/widgets/rider_snackbar.dart';
import 'package:mnd_rider/features/dashboard/presentation/providers/rider_dashboard_provider.dart';
import 'package:mnd_rider/features/subscription/data/rider_plan_repository.dart';
import 'package:mnd_rider/features/subscription/domain/rider_active_plan.dart';
import 'package:mnd_rider/features/subscription/domain/rider_plan.dart';
import 'package:mnd_rider/features/subscription/presentation/providers/rider_active_plan_provider.dart';
import 'package:mnd_rider/features/earnings/presentation/providers/rider_earnings_from_orders_provider.dart';
import 'package:mnd_rider/features/subscription/presentation/widgets/rider_active_plan_countdown_card.dart';
import 'package:mnd_rider/features/subscription/presentation/widgets/rider_bank_transfer_sheet.dart';
import 'package:mnd_rider/features/subscription/presentation/widgets/rider_plan_card.dart';
import 'package:mnd_rider/features/subscription/presentation/widgets/rider_plan_payment_method_sheet.dart';
import 'package:url_launcher/url_launcher.dart';

class RiderPlanPurchasePage extends ConsumerStatefulWidget {
  const RiderPlanPurchasePage({super.key});

  @override
  ConsumerState<RiderPlanPurchasePage> createState() =>
      _RiderPlanPurchasePageState();
}

class _RiderPlanPurchasePageState extends ConsumerState<RiderPlanPurchasePage> {
  String? _loadingPlanKey;
  String? _inFlightPurchaseId;
  String? _selectedPlanKey;

  Future<void> _buyPlan(RiderPlan plan) async {
    if (_loadingPlanKey != null) return;
    setState(() => _loadingPlanKey = plan.planKey);

    try {
      final PlanCheckoutResponse response = await ref
          .read(riderPlanRepositoryProvider)
          .createCheckout(plan.planKey);

      final String checkoutUrl = response.checkoutPageUrl.isNotEmpty
          ? response.checkoutPageUrl
          : response.checkoutUrl;

      if (checkoutUrl.isEmpty) {
        throw Exception('Could not generate checkout link.');
      }

      setState(() {
        _inFlightPurchaseId = response.purchaseId;
      });

      final Uri uri = Uri.parse(checkoutUrl);
      final bool launched = await launchUrl(
        uri,
        mode: LaunchMode.inAppBrowserView,
      );
      if (!launched) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      if (mounted) {
        showRiderSnackBar(context, userFacingError(e));
      }
    } finally {
      if (mounted) {
        setState(() => _loadingPlanKey = null);
      }
    }
  }

  Future<void> _buyPlanWithWallet(RiderPlan plan) async {
    if (_loadingPlanKey != null) return;
    setState(() => _loadingPlanKey = plan.planKey);

    try {
      final Map<String, dynamic> res = await ref
          .read(riderPlanRepositoryProvider)
          .buyWithWallet(plan.planKey);

      if (res['success'] == true) {
        ref.invalidate(riderActivePlanStreamProvider);
        ref.invalidate(riderWalletProvider);
        if (mounted) {
          showRiderSnackBar(
            context,
            context.l10n.planActivatedWithWallet(plan.displayName),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        showRiderSnackBar(context, userFacingError(e));
      }
    } finally {
      if (mounted) {
        setState(() => _loadingPlanKey = null);
      }
    }
  }

  Future<void> _handleGetPlan(RiderPlan selectedPlan) async {
    final RiderPlanPaymentChoice? choice =
        await showRiderPlanPaymentMethodSheet(context, plan: selectedPlan);
    if (!mounted || choice == null) return;

    switch (choice) {
      case RiderPlanPaymentChoice.wallet:
        await _buyPlanWithWallet(selectedPlan);
      case RiderPlanPaymentChoice.card:
        await _buyPlan(selectedPlan);
      case RiderPlanPaymentChoice.bankTransfer:
        final bool? submitted = await showRiderBankTransferSheet(
          context,
          plan: selectedPlan,
        );
        if (mounted && submitted == true) {
          ref.invalidate(riderPendingBankTransferProvider);
          showRiderSnackBar(context, context.l10n.bankSlipSubmitted);
        }
    }
  }

  Future<void> _checkPaymentStatus() async {
    if (_inFlightPurchaseId == null) return;
    try {
      final Map<String, dynamic> res = await ref
          .read(riderPlanRepositoryProvider)
          .verifyPayment(_inFlightPurchaseId!, sandboxComplete: true);
      if (res['activated'] == true) {
        ref.invalidate(riderActivePlanStreamProvider);
      } else {
        if (mounted) {
          showRiderSnackBar(context, context.l10n.payherePending);
        }
      }
    } catch (e) {
      if (mounted) {
        showRiderSnackBar(context, userFacingError(e));
      }
    }
  }

  void _showActivationSuccessDialog(
    BuildContext context,
    RiderActivePlan plan,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) {
        return Container(
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.fromLTRB(
            24,
            16,
            24,
            MediaQuery.paddingOf(ctx).bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.onSurface.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: AppColors.successGreen.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  size: 46,
                  color: AppColors.successGreen,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                context.l10n.subscriptionActivated,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.subscriptionActiveBody(
                  plan.planTitle,
                  plan.remainingLabel,
                ),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    ref.read(riderDashboardProvider.notifier).setOnline(true);
                    context.go(RoutePaths.shell);
                  },
                  icon: const Icon(Icons.bolt_rounded),
                  label: Text(
                    context.l10n.goOnlineStartRiding,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.onlineGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: TextButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    context.go(RoutePaths.shell);
                  },
                  child: Text(
                    context.l10n.returnToDashboard,
                    style: TextStyle(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    // Listen for plan activation while user is on this page
    ref.listen<AsyncValue<RiderActivePlan?>>(riderActivePlanStreamProvider, (
      AsyncValue<RiderActivePlan?>? prev,
      AsyncValue<RiderActivePlan?> next,
    ) {
      if (prev == null || !prev.hasValue) return;
      final RiderActivePlan? prevPlan = prev.valueOrNull;
      final RiderActivePlan? nextPlan = next.valueOrNull;

      if (nextPlan != null && nextPlan.isActive) {
        final bool wasActive = prevPlan?.isActive == true;
        final bool isNewActivation = !wasActive || _inFlightPurchaseId != null;

        if (isNewActivation) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _inFlightPurchaseId = null;
              });
              _showActivationSuccessDialog(context, nextPlan);
            }
          });
        }
      }
    });

    final AsyncValue<List<RiderPlan>> plansAsync = ref.watch(
      riderPlanPricingProvider,
    );
    final AsyncValue<RiderActivePlan?> activePlanAsync = ref.watch(
      riderActivePlanStreamProvider,
    );
    final RiderActivePlan? activePlan = activePlanAsync.valueOrNull;
    final Map<String, dynamic>? pendingBankTransfer = ref
        .watch(riderPendingBankTransferProvider)
        .valueOrNull;
    final bool hasActivePlan = activePlan?.isActive ?? false;
    final bool isTrial = activePlan?.isFreeTrial ?? false;

    return plansAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: Text(context.l10n.riderSubscriptionsTitle)),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (Object err, _) => Scaffold(
        appBar: AppBar(title: Text(context.l10n.riderSubscriptionsTitle)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(userFacingError(err), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => ref.invalidate(riderPlanPricingProvider),
                  child: Text(context.l10n.retryButton),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (List<RiderPlan> plans) {
        if (plans.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: Text(context.l10n.riderSubscriptionsTitle)),
            body: Center(child: Text(context.l10n.noPlansAvailable)),
          );
        }

        // Determine default selected plan: 30-day plan first, or first available
        final RiderPlan defaultPlan = plans.firstWhere(
          (RiderPlan p) => p.durationDays == 30,
          orElse: () => plans.first,
        );

        final String currentSelectedKey =
            _selectedPlanKey ?? defaultPlan.planKey;
        final RiderPlan selectedPlan = plans.firstWhere(
          (RiderPlan p) => p.planKey == currentSelectedKey,
          orElse: () => defaultPlan,
        );

        return Scaffold(
          appBar: AppBar(
            title: Text(
              context.l10n.riderSubscriptionsTitle,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            elevation: 0,
            actions: <Widget>[
              IconButton(
                tooltip: context.l10n.refreshStatusTooltip,
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () {
                  ref.invalidate(riderActivePlanStreamProvider);
                  ref.invalidate(riderPlanPricingProvider);
                },
              ),
            ],
          ),
          bottomNavigationBar: hasActivePlan
              ? null
              : SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 16,
                          offset: const Offset(0, -4),
                        ),
                      ],
                      border: Border(
                        top: BorderSide(
                          color: cs.outlineVariant.withValues(alpha: 0.4),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        RiderPrimaryCta(
                          label: context.l10n.getPlanForPrice(
                            selectedPlan.displayName,
                            LkrFormat.money(selectedPlan.priceLkr),
                          ),
                          icon: Icons.bolt_rounded,
                          busy: _loadingPlanKey != null,
                          height: AppSpacing.ctaHeight,
                          color: cs.primary,
                          foregroundColor: cs.onPrimary,
                          onPressed: _loadingPlanKey != null
                              ? null
                              : () => _handleGetPlan(selectedPlan),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 13,
                              color: cs.onSurfaceVariant.withValues(alpha: 0.8),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                context.l10n.payhereCheckoutNote,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: <Widget>[
              // In-flight payment progress notification
              if (_inFlightPurchaseId != null) ...<Widget>[
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: cs.primary.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              context.l10n.paymentInProgress,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: context.l10n.cancelWaitTooltip,
                            icon: const Icon(Icons.close_rounded, size: 20),
                            onPressed: () {
                              setState(() {
                                _inFlightPurchaseId = null;
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        context.l10n.completePayherePayment,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: <Widget>[
                          OutlinedButton.icon(
                            onPressed: _checkPaymentStatus,
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: Text(context.l10n.checkStatusButton),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 36),
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],

              // Pending bank transfer status notice
              if (pendingBankTransfer != null) ...<Widget>[
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.hourglass_top_rounded,
                          color: Color(0xFFD97706),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              context.l10n.bankTransferUnderReview,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF92400E),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              context.l10n.depositSlipAwaiting(
                                '${pendingBankTransfer['planTitle'] ?? context.l10n.subscriptionWord}',
                                LkrFormat.money(
                                  (pendingBankTransfer['priceLkr'] as num?)
                                          ?.round() ??
                                      0,
                                ),
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Active plan countdown card if active
              if (hasActivePlan && activePlan != null) ...<Widget>[
                const RiderActivePlanCountdownCard(
                  margin: EdgeInsets.only(bottom: 20),
                  showExtendButton: false,
                ),
              ],

              // Compact Dark Espresso Brum Pass Hero Card
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.onBrand,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.brandPrimary.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.brandSecondary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.bolt_rounded,
                            size: 12,
                            color: AppColors.onBrand,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            context.l10n.zeroCommissionCaps,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.onBrand,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                              fontSize: 9.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.l10n.keepEveryFare,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.l10n.zeroPlatformCuts,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.mutedOnNavy,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: <Widget>[
                        _HeroPerkChip(
                          icon: Icons.percent_rounded,
                          label: context.l10n.zeroCut,
                        ),
                        _HeroPerkChip(
                          icon: Icons.all_inclusive_rounded,
                          label: context.l10n.unlimitedJobs,
                        ),
                        _HeroPerkChip(
                          icon: Icons.flash_on_rounded,
                          label: context.l10n.instantPerk,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Section Header
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        context.l10n.selectAPlan,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        context.l10n.allPlansZeroCut,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (hasActivePlan && activePlan != null) ...<Widget>[
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: cs.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.info_outline_rounded,
                        size: 20,
                        color: cs.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          isTrial
                              ? context.l10n.trialActiveNote(
                                  activePlan.remainingLabel,
                                )
                              : context.l10n.planActiveNote(
                                  activePlan.planTitle,
                                  activePlan.remainingLabel,
                                ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Clean Single-Choice Plan Cards
              for (final RiderPlan plan in plans)
                RiderPlanCard(
                  plan: plan,
                  isSelected: currentSelectedKey == plan.planKey,
                  isCurrentPlan:
                      hasActivePlan &&
                      !isTrial &&
                      activePlan?.planKey == plan.planKey,
                  isEnabled: !hasActivePlan,
                  isLoading: _loadingPlanKey == plan.planKey,
                  onSelect: () {
                    setState(() {
                      _selectedPlanKey = plan.planKey;
                    });
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}

class _HeroPerkChip extends StatelessWidget {
  const _HeroPerkChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 12, color: AppColors.brandSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}
