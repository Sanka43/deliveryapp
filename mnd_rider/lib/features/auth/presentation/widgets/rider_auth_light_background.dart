import 'package:flutter/material.dart';
import 'package:mnd_rider/core/constants/app_colors.dart';

/// Warm yellow wash with two soft circles — shared by the rider auth pages.
class RiderAuthLightBackground extends StatelessWidget {
  const RiderAuthLightBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[AppColors.authMist, AppColors.canvas],
          stops: <double>[0.0, 0.65],
        ),
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            top: -90,
            right: -70,
            child: _SoftCircle(size: 260, color: AppColors.brandSecondary),
          ),
          Positioned(
            top: 180,
            left: -100,
            child: _SoftCircle(size: 220, color: AppColors.brandPrimary),
          ),
        ],
      ),
    );
  }
}

class _SoftCircle extends StatelessWidget {
  const _SoftCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: <Color>[
            color.withValues(alpha: 0.28),
            color.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}
