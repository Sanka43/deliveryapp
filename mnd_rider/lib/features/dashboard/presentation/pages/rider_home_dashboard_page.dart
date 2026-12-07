import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mnd_rider/core/services/maps/rider_maps_helper.dart';
import 'package:mnd_rider/core/widgets/rider_snackbar.dart';
import 'package:mnd_rider/features/auth/domain/rider_profile_document.dart';
import 'package:mnd_rider/features/auth/presentation/providers/rider_approval_provider.dart';
import 'package:mnd_rider/features/auth/presentation/providers/rider_registration_provider.dart';
import 'package:mnd_rider/features/dashboard/presentation/providers/rider_dashboard_provider.dart';
import 'package:mnd_rider/features/dashboard/presentation/providers/rider_home_stats_provider.dart';
import 'package:mnd_rider/features/dashboard/presentation/providers/rider_map_location_provider.dart';
import 'package:mnd_rider/features/dashboard/presentation/providers/rider_peak_zones_provider.dart';
import 'package:mnd_rider/features/dashboard/presentation/widgets/rider_home_map.dart';
import 'package:mnd_rider/features/dashboard/presentation/widgets/rider_home_profile_header.dart';
import 'package:mnd_rider/features/dashboard/presentation/widgets/rider_home_stats_panel.dart';
import 'package:mnd_rider/features/dashboard/presentation/widgets/rider_peak_zones_banner.dart';
import 'package:mnd_rider/features/dashboard/presentation/widgets/rider_pending_approval_panel.dart';
import 'package:mnd_rider/features/earnings/presentation/widgets/rider_cash_hold_banner.dart';
import 'package:mnd_rider/features/shell/presentation/widgets/rider_floating_nav_bar.dart';
import 'package:mnd_rider/features/subscription/data/rider_plan_repository.dart';
import 'package:mnd_rider/features/subscription/presentation/providers/rider_active_plan_provider.dart';
import 'package:mnd_rider/features/subscription/presentation/widgets/rider_plan_required_bottom_sheet.dart';

/// Map-first home — full-bleed map with floating earnings + online controls.
class RiderHomeDashboardPage extends ConsumerStatefulWidget {
  const RiderHomeDashboardPage({super.key});

  @override
  ConsumerState<RiderHomeDashboardPage> createState() =>
      _RiderHomeDashboardPageState();
}

class _RiderHomeDashboardPageState
    extends ConsumerState<RiderHomeDashboardPage> {
  GoogleMapController? _mapController;
  final GlobalKey _bottomDockKey = GlobalKey();
  double _bottomDockHeight = 190;

  void _measureBottomDock() {
    final BuildContext? ctx = _bottomDockKey.currentContext;
    if (ctx == null) {
      return;
    }
    final RenderBox? box = ctx.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      final double h = box.size.height;
      if ((h - _bottomDockHeight).abs() > 2) {
        setState(() => _bottomDockHeight = h);
      }
    }
  }

  Future<void> _recenter() async {
    final LatLng? pos = ref.read(riderMapLocationProvider).valueOrNull?.latLng;
    if (_mapController == null || pos == null) {
      return;
    }
    await _mapController!.animateCamera(
      CameraUpdate.newCameraPosition(
        RiderMapsHelper.cameraFor(pos, zoom: 15.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final RiderDashboardState dash = ref.watch(riderDashboardProvider);
    final RiderDashboardNotifier ctrl = ref.read(
      riderDashboardProvider.notifier,
    );
    final RiderHomeStats stats = ref.watch(riderHomeStatsProvider);
    final RiderProfileDocument? profile = ref
        .watch(riderAuthProfileProvider)
        .valueOrNull;
    final bool approved = ref.watch(riderIsApprovedToDriveProvider);
    final bool rejected = profile?.isRejected ?? false;
    final MediaQueryData mq = MediaQuery.of(context);
    final double topPad = mq.padding.top + 72;
    final double navInset = riderFloatingNavTotalHeight(context);
    final double bottomPad = _bottomDockHeight + navInset + 8;

    WidgetsBinding.instance.addPostFrameCallback((_) => _measureBottomDock());

    ref.listen<AsyncValue<RiderProfileDocument?>>(riderAuthProfileProvider, (
      AsyncValue<RiderProfileDocument?>? _,
      AsyncValue<RiderProfileDocument?> next,
    ) {
      final RiderProfileDocument? doc = next.valueOrNull;
      if (doc == null) {
        return;
      }
      if (!doc.isApprovedToDrive && dash.isOnline) {
        ctrl.setOnline(false);
      } else if (doc.isApprovedToDrive) {
        ctrl.syncOnlineFromRemote(doc.online);
        if (!doc.freeTrialClaimed) {
          ref.read(riderPlanRepositoryProvider).claimFreeTrial().ignore();
        }
      }
    });

    ref.listen<bool>(riderHasActivePlanProvider, (_, bool hasPlan) {
      if (!hasPlan && dash.isOnline) {
        ctrl.setOnline(false);
      }
    });

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          RiderHomeMap(
            topPadding: topPad,
            bottomPadding: bottomPad,
            vehicleType: profile?.vehicleType,
            onControllerReady: (GoogleMapController c) {
              _mapController = c;
            },
          ),
          SafeArea(
            bottom: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    RiderHomeProfileHeader(
                      isOnline: approved && dash.isOnline,
                      todayEarningsLkr: stats.todayEarningsLkr,
                    ),
                    const RiderCashHoldBanner(margin: EdgeInsets.only(top: 10)),
                    if (approved)
                      RiderPeakZonesBanner(
                        isOnline: dash.isOnline,
                        margin: const EdgeInsets.only(top: 10),
                        onTap: (RiderPeakZone z) =>
                            _mapController?.animateCamera(
                              CameraUpdate.newLatLngZoom(
                                LatLng(z.lat, z.lng),
                                14,
                              ),
                            ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.fromLTRB(14, 0, 14, navInset + 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Align(
                    alignment: Alignment.centerRight,
                    child: _RecenterFab(onPressed: _recenter),
                  ),
                  const SizedBox(height: 12),
                  KeyedSubtree(
                    key: _bottomDockKey,
                    child: approved
                        ? RiderHomeStatsPanel(
                            stats: stats,
                            isOnline: approved && dash.isOnline,
                            onOnlineChanged: (bool value) async {
                              final String? err = await ctrl.setOnline(value);
                              if (err != null && context.mounted) {
                                if (value &&
                                    !ref.read(riderHasActivePlanProvider)) {
                                  showRiderPlanRequiredSheet(context);
                                } else {
                                  showRiderSnackBar(context, err);
                                }
                              }
                            },
                          )
                        : RiderPendingApprovalPanel(
                            key: const ValueKey<String>('pending'),
                            profile: profile,
                            rejected: rejected,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecenterFab extends StatelessWidget {
  const _RecenterFab({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final bool dark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surface.withValues(alpha: dark ? 0.94 : 0.98),
        shape: BoxShape.circle,
        border: Border.all(color: cs.outlineVariant),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.36 : 0.12),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Semantics(
            button: true,
            label: 'Recenter map on your location',
            child: SizedBox(
              width: 50,
              height: 50,
              child: Icon(
                Icons.my_location_rounded,
                color: cs.onSurface,
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
