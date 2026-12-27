import 'package:mnd_rider/l10n/l10n.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';
import 'package:mnd_rider/core/constants/app_spacing.dart';
import 'package:mnd_rider/features/auth/domain/rider_vehicle_type.dart';
import 'package:mnd_rider/features/profile/domain/rider_profile.dart';

/// Dark espresso Driver ID Hero Card — matches Wallet & Brum Pass hero cards.
class RiderProfileHeaderCard extends StatelessWidget {
  const RiderProfileHeaderCard({super.key, required this.profile, this.onEdit});

  final RiderProfile profile;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme cs = theme.colorScheme;
    final bool dark = theme.brightness == Brightness.dark;
    final Color cardBg = dark ? cs.surfaceContainerHigh : AppColors.onBrand;
    final Color mutedText = dark ? cs.onSurfaceVariant : AppColors.mutedOnNavy;

    final bool verified = profile.isApprovedToDrive;
    final String meta = _metaLine(profile);
    final String vehicleValue = profile.vehicleNumber.isEmpty
        ? profile.vehicleType.label
        : profile.vehicleNumber;
    final String ratingValue = profile.ratingCount > 0
        ? '${profile.rating.toStringAsFixed(1)} (${profile.ratingCount})'
        : context.l10n.newRatingBadge;
    final (String statusLabel, Color statusColor) = verified
        ? (context.l10n.verifiedBadge, AppColors.onlineGreen)
        : (
            profile.approvalStatusLabel,
            _approvalColor(profile.approvalStatusLabel),
          );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.brandPrimary.withValues(alpha: dark ? 0.25 : 0.32),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.26 : 0.10),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                _Avatar(profile: profile, verified: verified),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              _titleCase(profile.fullName),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                                letterSpacing: -0.2,
                                height: 1.15,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          if (verified) ...<Widget>[
                            const SizedBox(width: 5),
                            const RiderVerifiedBadge(
                              size: 16,
                              color: AppColors.brandSecondary,
                            ),
                          ],
                        ],
                      ),
                      if (meta.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: mutedText,
                            fontWeight: FontWeight.w500,
                            height: 1.25,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (onEdit != null) ...<Widget>[
                  const SizedBox(width: 8),
                  Material(
                    color: Colors.white.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                    child: InkWell(
                      onTap: onEdit,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.pillRadius,
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.edit_outlined,
                              size: 15,
                              color: AppColors.brandSecondary,
                            ),
                            SizedBox(width: 4),
                            Text(
                              context.l10n.editButton,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _HeroSpec(
                      icon: _vehicleIcon(profile.vehicleType),
                      iconColor: AppColors.brandSecondary,
                      label: profile.vehicleType.label.toUpperCase(),
                      value: vehicleValue,
                      mutedColor: mutedText,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 30,
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                  Expanded(
                    child: _HeroSpec(
                      icon: Icons.star_rounded,
                      iconColor: AppColors.brandSecondary,
                      label: context.l10n.ratingCaps,
                      value: ratingValue,
                      mutedColor: mutedText,
                      tabular: true,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 30,
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                  Expanded(
                    child: _HeroSpec(
                      icon: verified
                          ? Icons.verified_user_rounded
                          : Icons.hourglass_top_rounded,
                      iconColor: statusColor,
                      label: context.l10n.accountCaps,
                      value: statusLabel,
                      valueColor: verified ? Colors.white : statusColor,
                      mutedColor: mutedText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _metaLine(RiderProfile profile) {
    final List<String> parts = <String>[];
    if (profile.phone.isNotEmpty) {
      parts.add(profile.phone);
    }
    if (profile.city.isNotEmpty) {
      parts.add(_titleCase(profile.city));
    }
    return parts.join(' · ');
  }

  static String _titleCase(String value) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) {
      return trimmed;
    }
    return trimmed
        .split(RegExp(r'\s+'))
        .map((String word) {
          if (word.isEmpty) {
            return word;
          }
          return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
        })
        .join(' ');
  }

  static Color _approvalColor(String label) {
    final String s = label.toLowerCase();
    if (s.contains('rejected')) {
      return AppColors.errorRed;
    }
    return AppColors.warningAmber;
  }

  static IconData _vehicleIcon(RiderVehicleType type) {
    return switch (type) {
      RiderVehicleType.bike => Icons.two_wheeler_rounded,
      RiderVehicleType.threeWheeler => Icons.electric_rickshaw_outlined,
      RiderVehicleType.car => Icons.directions_car_outlined,
      RiderVehicleType.van => Icons.local_shipping_outlined,
    };
  }
}

class _HeroSpec extends StatelessWidget {
  const _HeroSpec({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.mutedColor,
    this.valueColor = Colors.white,
    this.tabular = false,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final Color mutedColor;
  final Color valueColor;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 12, color: iconColor),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: mutedColor,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelLarge?.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
              fontFeatures: tabular
                  ? const <FontFeature>[FontFeature.tabularFigures()]
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// Drawn verify seal — scalloped brand badge + check (no image asset).
class RiderVerifiedBadge extends StatelessWidget {
  const RiderVerifiedBadge({super.key, this.size = 20, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final Color effectiveColor = color ?? Theme.of(context).colorScheme.primary;
    final Color checkColor = effectiveColor == AppColors.brandSecondary
        ? AppColors.onBrand
        : Colors.white;
    return Semantics(
      label: context.l10n.verifiedBadge,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _VerifiedBadgePainter(
            color: effectiveColor,
            checkColor: checkColor,
          ),
        ),
      ),
    );
  }
}

class _VerifiedBadgePainter extends CustomPainter {
  const _VerifiedBadgePainter({required this.color, required this.checkColor});

  final Color color;
  final Color checkColor;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Offset center = Offset(w / 2, h / 2);
    final double radius = math.min(w, h) / 2;

    final Path seal = Path();
    const int points = 12;
    final double outer = radius;
    final double inner = radius * 0.78;
    for (int i = 0; i < points * 2; i++) {
      final double r = i.isEven ? outer : inner;
      final double angle = (i * math.pi / points) - math.pi / 2;
      final Offset p = Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      );
      if (i == 0) {
        seal.moveTo(p.dx, p.dy);
      } else {
        seal.lineTo(p.dx, p.dy);
      }
    }
    seal.close();

    canvas.drawPath(
      seal,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );

    canvas.drawCircle(
      center,
      radius * 0.52,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );

    final Path check = Path()
      ..moveTo(w * 0.28, h * 0.52)
      ..lineTo(w * 0.43, h * 0.66)
      ..lineTo(w * 0.72, h * 0.34);

    canvas.drawPath(
      check,
      Paint()
        ..color = checkColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.6, w * 0.13)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(covariant _VerifiedBadgePainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.checkColor != checkColor;
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.profile, required this.verified});

  final RiderProfile profile;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: verified
              ? const <Color>[AppColors.brandSecondary, AppColors.brandPrimary]
              : <Color>[
                  Colors.white.withValues(alpha: 0.45),
                  Colors.white.withValues(alpha: 0.2),
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.darkSurfaceHigh,
        ),
        clipBehavior: Clip.antiAlias,
        child: profile.profilePhotoUrl != null
            ? Image.network(
                profile.profilePhotoUrl!,
                fit: BoxFit.cover,
                semanticLabel: context.l10n.profilePhotoLabel,
                errorBuilder:
                    (
                      BuildContext context,
                      Object error,
                      StackTrace? stackTrace,
                    ) {
                      return const Icon(
                        Icons.person_rounded,
                        size: 32,
                        color: AppColors.brandSecondary,
                      );
                    },
              )
            : const Icon(
                Icons.person_rounded,
                size: 32,
                color: AppColors.brandSecondary,
              ),
      ),
    );
  }
}
