import 'package:flutter/material.dart';
import 'package:mnd_delivery_app/core/constants/app_colors.dart';

/// Rides UI tokens — aligned with the app-wide brand palette
/// (orange primary, cream canvas, white cards, brown ink).
class RidesColors {
  RidesColors._();

  /// Kept as ints for existing `Color(RidesColors.x)` call sites.
  static const int pickupGreen = 0xFF1B8A3E;
  static const int dropoffRed = 0xFFE03B2F;
  static const int stopAmber = 0xFFC77800;
  static const int cardWhite = 0xFFFFFFFF;

  /// Legacy names — now resolve to the light palette so any stragglers
  /// still match the app instead of the old dark-brown sheet.
  static const int sheetNavy = 0xFFFFFFFF;
  static const int sheetNavyDeep = 0xFF2E0A00;
  static const int mutedOnNavy = 0xFF7A6A63;

  static const Color accent = AppColors.brandPrimary;
  static const Color accentDark = AppColors.brandPrimaryDark;
  static const Color accentBlue = AppColors.brandPrimary;
  static const Color accentSoft = Color(0xFFFFF1D6);
  static const Color ink = AppColors.textPrimary;
  static const Color muted = AppColors.textSecondary;
  static const Color onAccent = AppColors.onBrand;
  static const Color canvas = AppColors.backgroundCanvas;
  static const Color tile = AppColors.homeMutedFill;
  static const Color hairline = Color(0xFFEFE3C6);
  static const Color success = AppColors.success;
  static const Color warning = Color(0xFFB45309);
  static const Color mapFallback = AppColors.serviceRides;

  /// Road line drawn on the map.
  static const Color route = Color(0xFF111111);
}

/// Shared chrome for floating cards over the map.
class RidesSheet {
  RidesSheet._();

  static const double outerMargin = 12;
  static const double cardRadius = 24;
  static const double cardGap = 10;
  static const double cardPaddingH = 18;
  static const double cardPaddingTop = 10;
  static const double cardPaddingBottom = 16;

  static const double primaryButtonHeight = 54;
  static const double buttonRadius = 14;
  static const double actionIconSize = 20;

  static List<BoxShadow> get shadow => <BoxShadow>[
        BoxShadow(
          color: const Color(0xFF2E0A00).withValues(alpha: 0.16),
          blurRadius: 28,
          offset: const Offset(0, 10),
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.05),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ];
}

/// White floating card with a grab handle — the one container every rides
/// screen uses over the map.
class RidesCard extends StatelessWidget {
  const RidesCard({
    super.key,
    required this.child,
    this.showHandle = true,
    this.padding,
  });

  final Widget child;
  final bool showHandle;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(RidesSheet.cardRadius),
        boxShadow: RidesSheet.shadow,
      ),
      padding: padding ??
          const EdgeInsets.fromLTRB(
            RidesSheet.cardPaddingH,
            RidesSheet.cardPaddingTop,
            RidesSheet.cardPaddingH,
            RidesSheet.cardPaddingBottom,
          ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (showHandle)
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: RidesColors.hairline,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          Flexible(child: child),
        ],
      ),
    );
  }
}

/// Orange brand CTA (brown label, like the rest of the app).
class RidesPrimaryButton extends StatelessWidget {
  const RidesPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.iconAtEnd = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  /// Put [icon] after the label (e.g. a forward arrow) instead of before it.
  final bool iconAtEnd;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: RidesSheet.primaryButtonHeight,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: RidesColors.accent,
          foregroundColor: RidesColors.onAccent,
          disabledBackgroundColor:
              RidesColors.accent.withValues(alpha: 0.35),
          disabledForegroundColor:
              RidesColors.onAccent.withValues(alpha: 0.55),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RidesSheet.buttonRadius),
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: RidesColors.onAccent,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  if (icon != null && !iconAtEnd) ...<Widget>[
                    Icon(icon, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                            color: RidesColors.onAccent,
                          ),
                    ),
                  ),
                  if (icon != null && iconAtEnd) ...<Widget>[
                    const SizedBox(width: 8),
                    Icon(icon, size: 20),
                  ],
                ],
              ),
      ),
    );
  }
}

/// Outlined secondary action.
class RidesSecondaryButton extends StatelessWidget {
  const RidesSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final Color tone = destructive ? AppColors.error : RidesColors.ink;
    return SizedBox(
      width: double.infinity,
      height: RidesSheet.primaryButtonHeight,
      child: OutlinedButton(
        onPressed: loading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: tone,
          side: BorderSide(
            color: destructive
                ? AppColors.error.withValues(alpha: 0.45)
                : RidesColors.hairline,
            width: 1.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RidesSheet.buttonRadius),
          ),
        ),
        child: loading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: tone),
              )
            : Text(
                label,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tone,
                    ),
              ),
      ),
    );
  }
}

/// White circular map-overlay button (back / history / close).
class RidesRoundButton extends StatelessWidget {
  const RidesRoundButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final Widget btn = Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 3,
      shadowColor: const Color(0x332E0A00),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, color: RidesColors.ink, size: 22),
        ),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

/// Soft cream tile used for stats / info blocks inside cards.
class RidesTile extends StatelessWidget {
  const RidesTile({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    this.color = RidesColors.tile,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(RidesSheet.buttonRadius),
      ),
      child: child,
    );
  }
}

/// Small icon + label + value stat tile.
class RidesStat extends StatelessWidget {
  const RidesStat({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    return RidesTile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: RidesColors.accentDark),
          const SizedBox(height: 6),
          Text(
            label,
            style: t.labelSmall?.copyWith(
              color: RidesColors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.titleSmall?.copyWith(
              color: RidesColors.ink,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Vertical pick-up → stops → drop-off timeline.
class RidesRouteTimeline extends StatelessWidget {
  const RidesRouteTimeline({
    super.key,
    required this.pickup,
    required this.dropoff,
    this.stops = const <String>[],
  });

  final String pickup;
  final String dropoff;
  final List<String> stops;

  @override
  Widget build(BuildContext context) {
    final List<({String label, Color color, String text})> rows =
        <({String label, Color color, String text})>[
      (
        label: 'Pick-up',
        color: const Color(RidesColors.pickupGreen),
        text: pickup,
      ),
      for (int i = 0; i < stops.length; i++)
        (
          label: 'Stop ${i + 1}',
          color: const Color(RidesColors.stopAmber),
          text: stops[i],
        ),
      (
        label: 'Drop-off',
        color: const Color(RidesColors.dropoffRed),
        text: dropoff,
      ),
    ];
    final TextTheme t = Theme.of(context).textTheme;
    return Column(
      children: <Widget>[
        for (int i = 0; i < rows.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SizedBox(
                  width: 16,
                  child: Column(
                    children: <Widget>[
                      const SizedBox(height: 5),
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: rows[i].color,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: rows[i].color.withValues(alpha: 0.35),
                              blurRadius: 0,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                      if (i < rows.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            color: RidesColors.hairline,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: i < rows.length - 1 ? 12 : 0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          rows[i].label,
                          style: t.labelSmall?.copyWith(
                            color: rows[i].color,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                          ),
                        ),
                        Text(
                          rows[i].text.isEmpty
                              ? 'Location unavailable'
                              : rows[i].text,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodyMedium?.copyWith(
                            color: RidesColors.ink,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
