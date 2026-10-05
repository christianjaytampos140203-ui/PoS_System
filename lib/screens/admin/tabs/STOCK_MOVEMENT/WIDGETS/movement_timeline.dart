// lib/screens/admin/tabs/stock_movement/widgets/movement_timeline.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:intl/intl.dart';

// Theme
import '../../../../../../theme/app_colors.dart';
import '../../../../../../theme/app_typography.dart';
import '../../../../../../theme/app_dimensions.dart';

// Models
import '../../../../../../models/stock_movement.dart';

/// A compact vertical timeline widget showing the product's movement history.
class MovementTimeline extends StatelessWidget {
  final List<StockMovement> movements;
  final bool isLoading;

  const MovementTimeline({
    super.key,
    required this.movements,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return _buildLoadingTimeline();
    }

    if (movements.isEmpty) {
      return _buildEmptyTimeline();
    }

    final displayMovements = movements.take(20).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          children: [
            Icon(
              PhosphorIcons.gitBranch,
              size: AppDimensions.iconSmall,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Recent Activity',
              style: AppTypography.labelMedium.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const Spacer(),
            if (movements.length > 20)
              Text(
                '+${movements.length - 20} more',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 10,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppDimensions.sm),
        ...displayMovements.asMap().entries.map((entry) {
          final index = entry.key;
          final movement = entry.value;
          final isLast = index == displayMovements.length - 1;
          return _buildTimelineItem(movement, isLast);
        }),
      ],
    );
  }

  Widget _buildTimelineItem(StockMovement movement, bool isLast) {
    final typeColor = _getTypeColor(movement.movementType);
    final typeIcon = _getTypeIcon(movement.movementType);
    final timeStr = DateFormat('MMM d, h:mma').format(movement.createdAt.toLocal());
    final changeDisplay = movement.quantityChange > 0
        ? '+${movement.quantityChange}'
        : '${movement.quantityChange}';
    final changeColor = movement.quantityChange > 0
        ? AppColors.success
        : movement.quantityChange < 0
            ? AppColors.error
            : AppColors.textMuted;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline dot + line
          SizedBox(
            width: 20,
            child: Column(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: typeColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: typeColor.withValues(alpha: 0.3), width: 2),
                  ),
                  child: Icon(
                    typeIcon,
                    size: 5,
                    color: Colors.white,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: AppColors.border.withValues(alpha: 0.4),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppDimensions.sm),
          // Content – compact row
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppDimensions.md),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          movement.typeDisplay,
                          style: AppTypography.labelMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: typeColor,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          movement.productName,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Text(
                    changeDisplay,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.bold,
                      color: changeColor,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Text(
                    timeStr,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  if (movement.userEmail != null)
                    Text(
                      movement.userEmail!.split('@').first,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 10,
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

  Widget _buildLoadingTimeline() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              PhosphorIcons.gitBranch,
              size: AppDimensions.iconSmall,
              color: AppColors.textMuted,
            ),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Loading history...',
              style: AppTypography.labelMedium.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.md),
        ...List.generate(4, (index) => _buildSkeletonItem()),
      ],
    );
  }

  Widget _buildSkeletonItem() {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: AppColors.border,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppDimensions.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 60,
                  height: 12,
                  color: AppColors.border,
                ),
                const SizedBox(height: 4),
                Container(
                  width: 100,
                  height: 10,
                  color: AppColors.border,
                ),
              ],
            ),
          ),
          Container(
            width: 40,
            height: 12,
            color: AppColors.border,
          ),
          const SizedBox(width: AppDimensions.sm),
          Container(
            width: 60,
            height: 10,
            color: AppColors.border,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyTimeline() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              PhosphorIcons.gitBranch,
              size: AppDimensions.iconSmall,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'No additional history',
              style: AppTypography.labelMedium.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.sm),
        Text(
          'This is the only record for this product.',
          style: AppTypography.caption.copyWith(
            color: AppColors.textMuted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  // ─── Helpers ──────────────────────────────────────────────────────
  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'created':
        return AppColors.primary;
      case 'restock':
        return AppColors.success;
      case 'sale':
        return AppColors.primary;
      case 'return':
        return AppColors.info;
      case 'adjustment':
        return AppColors.warning;
      case 'archive':
        return AppColors.primaryLight;
      case 'unarchive':
        return AppColors.info;
      default:
        return AppColors.textMuted;
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'created':
        return PhosphorIcons.package;
      case 'restock':
        return PhosphorIcons.plusCircle;
      case 'sale':
        return PhosphorIcons.shoppingCart;
      case 'return':
        return PhosphorIcons.arrowCounterClockwise;
      case 'adjustment':
        return PhosphorIcons.scales;
      case 'archive':
        return PhosphorIcons.archive;
      case 'unarchive':
        return PhosphorIcons.arrowCounterClockwise;
      default:
        return PhosphorIcons.circle;
    }
  }
}