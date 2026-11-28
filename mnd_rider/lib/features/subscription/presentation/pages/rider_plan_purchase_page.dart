import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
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
            '${plan.displayName} activated with wallet balance!',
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
        await showRiderPlanPaymentMethodSheet(
      context,
      plan: selectedPlan,
    );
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
          showRiderSnackBar(
            context,
            'Bank slip submitted! Admin will verify and activate your subscription.',
          );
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
          showRiderSnackBar(
            context,
            'Payment still pending in PayHere. Complete the payment in the browser.',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        showRiderSnackBar(context, userFacingError(e));
      }
    }
  }

  void _showActivationSuccessDialog(BuildContext context, RiderActivePlan plan) {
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
                'Subscription Activated!',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your ${plan.planTitle} is now active (${plan.remainingLabel}). You can go online and accept unlimited rides and deliveries with 0% commission cuts!',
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
                  label: const Text(
                    'Go Online & Start Riding',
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
                    'Return to Dashboard',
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

  Widget _buildBenefitRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required ThemeData theme,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 20,
              color: AppColors.primaryBlue,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;

    // Listen for plan activation while user is on this page
    ref.listen<AsyncValue<RiderActivePlan?>>(
      riderActivePlanStreamProvider,
      (AsyncValue<RiderActivePlan?>? prev, AsyncValue<RiderActivePlan?> next) {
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
      },
    );

    final AsyncValue<List<RiderPlan>> plansAsync =
        ref.watch(riderPlanPricingProvider);
    final AsyncValue<RiderActivePlan?> activePlanAsync =
        ref.watch(riderActivePlanStreamProvider);
    final RiderActivePlan? activePlan = activePlanAsync.valueOrNull;
    final Map<String, dynamic>? pendingBankTransfer =
        ref.watch(riderPendingBankTransferProvider).valueOrNull;
    final bool hasActivePlan = activePlan?.isActive ?? false;
    final bool isTrial = activePlan?.isFreeTrial ?? false;

    return plansAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Rider Subscriptions')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (Object err, _) => Scaffold(
        appBar: AppBar(title: const Text('Rider Subscriptions')),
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
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (List<RiderPlan> plans) {
        if (plans.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Rider Subscriptions')),
            body: const Center(child: Text('No plans available at the moment.')),
          );
        }

        // Determine default selected plan: 30-day plan first, or first available
        final RiderPlan defaultPlan = plans.firstWhere(
          (RiderPlan p) => p.durationDays == 30,
          orElse: () => plans.first,
        );

        final String currentSelectedKey = _selectedPlanKey ?? defaultPlan.planKey;
        final RiderPlan selectedPlan = plans.firstWhere(
          (RiderPlan p) => p.planKey == currentSelectedKey,
          orElse: () => defaultPlan,
        );

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Rider Subscriptions',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            elevation: 0,
            actions: <Widget>[
              IconButton(
                tooltip: 'Refresh Status',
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
                          label: 'Get ${selectedPlan.displayName} — ${LkrFormat.money(selectedPlan.priceLkr)}',
                          icon: Icons.bolt_rounded,
                          busy: _loadingPlanKey != null,
                          color: AppColors.primaryBlue,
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
                            Text(
                              'Encrypted PayHere Checkout · 0% Platform Commission',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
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
                              'Payment in Progress',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Cancel wait',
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
                        'Complete your payment in PayHere. Once finished, your subscription will activate automatically.',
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
                            label: const Text('Check Status'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 36),
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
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
                              'Bank Transfer Under Review',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF92400E),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Your deposit slip for ${pendingBankTransfer['planTitle'] ?? 'Subscription'} (${LkrFormat.money((pendingBankTransfer['priceLkr'] as num?)?.round() ?? 0)}) is awaiting Admin approval.',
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

              // Premium Hero Header
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.4),
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.025),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(Icons.bolt_rounded, size: 14, color: AppColors.primaryBlue),
                          const SizedBox(width: 5),
                          Text(
                            'BRUM RIDER PASS',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.primaryBlue,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Drive Without Limits',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        fontSize: 22,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Keep 100% of your trip fares and delivery fees. Zero platform cuts on every job.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 14),
                    _buildBenefitRow(
                      icon: Icons.percent_rounded,
                      title: '0% Platform Commission',
                      subtitle: 'Keep every rupee customer pays',
                      theme: theme,
                    ),
                    _buildBenefitRow(
                      icon: Icons.all_inclusive_rounded,
                      title: 'Unlimited Rides & Deliveries',
                      subtitle: 'Accept as many trips as you want',
                      theme: theme,
                    ),
                    _buildBenefitRow(
                      icon: Icons.flash_on_rounded,
                      title: 'Instant Online Activation',
                      subtitle: 'Start driving immediately upon checkout',
                      theme: theme,
                    ),
                  ],
                ),
              ),

              // Section Header
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'Select a Plan',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      'All plans include 0% cut',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              if (hasActivePlan && activePlan != null) ...<Widget>[
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                              ? 'Your 3-Day Free Trial is currently active (${activePlan.remainingLabel}). You can choose a new plan once your trial ends.'
                              : 'Your ${activePlan.planTitle} is currently active (${activePlan.remainingLabel}). You can choose a new plan once it expires.',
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
                  isCurrentPlan: hasActivePlan &&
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
