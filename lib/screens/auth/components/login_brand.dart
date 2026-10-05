// lib/screens/auth/components/login_brand.dart
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';

class LoginBrand extends StatelessWidget {
  final bool compact;

  const LoginBrand({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return _buildCompact(context);
    }
    return _buildExpanded(context);
  }

  Widget _buildExpanded(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        // Solid background (no gradient) for crisp rendering
        color: AppColors.primaryDark,
        padding: const EdgeInsets.all(48.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo – vector icon, no rasterisation issues
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: AppColors.dashboardGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.brandGreenMedium.withValues(alpha: 0.3),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                Icons.storefront,
                color: Colors.white,
                size: 48,
              ),
            ),
            const SizedBox(height: 32),
            // Brand name – clear weight and shadow for legibility
            Text(
              'Lasay Retail Store',
              style: AppTypography.displayLarge.copyWith(
                color: Colors.white,
                fontSize: 40,
                fontWeight: FontWeight.w700,
                shadows: [
                  Shadow(
                    offset: const Offset(0, 2),
                    blurRadius: 8,
                    color: Colors.black.withValues(alpha: 0.3),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Point of Sale System',
              style: AppTypography.headlineLarge.copyWith(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 24,
                fontWeight: FontWeight.w300,
                shadows: [
                  Shadow(
                    offset: const Offset(0, 1),
                    blurRadius: 4,
                    color: Colors.black.withValues(alpha: 0.2),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: 60,
              height: 3,
              decoration: BoxDecoration(
                gradient: AppColors.dashboardGradient,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),

            const Spacer(),

          ],
        ),
      ),
    );
  }

  Widget _buildCompact(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        color: AppColors.primaryDark,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: AppColors.dashboardGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.storefront, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Lasay Retail Store',
                  style: AppTypography.headingMedium.copyWith(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    shadows: [
                      Shadow(
                        offset: const Offset(0, 1),
                        blurRadius: 4,
                        color: Colors.black.withValues(alpha: 0.2),
                      ),
                    ],
                  ),
                ),
                Text(
                  'POS System',
                  style: AppTypography.bodyMedium.copyWith(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}