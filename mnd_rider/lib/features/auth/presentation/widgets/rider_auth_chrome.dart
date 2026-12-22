import 'package:flutter/material.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';

/// White sheet with rounded top corners that holds an auth form.
BoxDecoration riderAuthSheetDecoration() => BoxDecoration(
  color: AppColors.surface,
  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
  boxShadow: <BoxShadow>[
    BoxShadow(
      color: AppColors.textCharcoal.withValues(alpha: 0.08),
      blurRadius: 30,
      offset: const Offset(0, -8),
    ),
  ],
);

/// Orange pill used for the main action on every auth page.
ButtonStyle riderAuthButtonStyle() => FilledButton.styleFrom(
  backgroundColor: AppColors.brandPrimary,
  foregroundColor: AppColors.textCharcoal,
  disabledBackgroundColor: AppColors.brandPrimary.withValues(alpha: 0.4),
  disabledForegroundColor: AppColors.textCharcoal.withValues(alpha: 0.5),
  elevation: 0,
  shape: const StadiumBorder(),
);

/// Brand logo without a background tile.
class RiderAuthLogo extends StatelessWidget {
  const RiderAuthLogo({required this.height, super.key});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/branding/app_logo.png',
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      errorBuilder:
          (BuildContext context, Object error, StackTrace? stackTrace) {
            return Icon(
              Icons.two_wheeler_rounded,
              size: height / 2,
              color: AppColors.onBrand,
            );
          },
    );
  }
}
