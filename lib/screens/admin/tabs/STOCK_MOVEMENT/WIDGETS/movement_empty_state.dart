// lib/screens/admin/tabs/stock_movement/widgets/movement_empty_state.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

// Theme
import '../../../../../../theme/app_colors.dart';
import '../../../../../../theme/app_typography.dart';
import '../../../../../../theme/app_dimensions.dart';

enum EmptyStateType {
  noMovements,
  noResults,
  noInternet,
  permissionDenied,
}

class MovementEmptyState extends StatelessWidget {
  final EmptyStateType type;
  final VoidCallback? onRetry;
  final VoidCallback? onClearFilters;

  const MovementEmptyState({
    super.key,
    this.type = EmptyStateType.noMovements,
    this.onRetry,
    this.onClearFilters,
  });

  @override
  Widget build(BuildContext context) {
    final isSmall = MediaQuery.of(context).size.width < 700;

    late String title;
    late String subtitle;
    late IconData icon;
    late Color iconColor;
    bool showRetry = false;
    bool showClearFilters = false;

    switch (type) {
      case EmptyStateType.noMovements:
        title = 'No Stock Movements';
        subtitle = 'Stock movements will appear here when products are added, sold, or adjusted.';
        icon = PhosphorIcons.clockCounterClockwise;
        iconColor = AppColors.textMuted;
        break;
      case EmptyStateType.noResults:
        title = 'No Results Found';
        subtitle = 'Try adjusting your search or filters to find what you\'re looking for.';
        icon = PhosphorIcons.magnifyingGlass;
        iconColor = AppColors.textMuted;
        showClearFilters = true;
        break;
      case EmptyStateType.noInternet:
        title = 'No Internet Connection';
        subtitle = 'Please check your network and try again.';
        icon = PhosphorIcons.wifiSlash;
        iconColor = AppColors.warning;
        showRetry = true;
        break;
      case EmptyStateType.permissionDenied:
        title = 'Permission Denied';
        subtitle = 'You don\'t have permission to view stock movements.';
        icon = PhosphorIcons.lock;
        iconColor = AppColors.error;
        break;
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 80,
                color: iconColor.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            Text(
              title,
              style: AppTypography.headingMedium.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
            Text(
              subtitle,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
                fontSize: isSmall ? 13 : 14,
              ),
              textAlign: TextAlign.center,
            ),
            if (showClearFilters && onClearFilters != null) ...[
              const SizedBox(height: AppDimensions.md),
              TextButton.icon(
                onPressed: onClearFilters,
                icon: Icon(PhosphorIcons.x, size: 16, color: AppColors.primary),
                label: Text(
                  'Clear Filters',
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.primary,
                  ),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                ),
              ),
            ],
            if (showRetry && onRetry != null) ...[
              const SizedBox(height: AppDimensions.md),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: Icon(
                  PhosphorIcons.arrowsClockwise,
                  size: AppDimensions.iconMedium,
                  color: AppColors.textLight,
                ),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textLight,
                  elevation: AppDimensions.elevationLow,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.lg,
                    vertical: AppDimensions.md,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}