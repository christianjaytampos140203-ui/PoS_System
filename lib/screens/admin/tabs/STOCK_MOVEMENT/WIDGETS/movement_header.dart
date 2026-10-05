// lib/screens/admin/tabs/stock_movement/widgets/movement_header.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:intl/intl.dart';

// Theme
import '../../../../../../theme/app_colors.dart';
import '../../../../../../theme/app_typography.dart';
import '../../../../../../theme/app_dimensions.dart';

// Models
import '../../../../../../models/stock_movement.dart';

/// The collapsed compact view of a movement card.
/// Shows a summary: product, variant, type badge, quantity, timestamp, admin.
class MovementHeader extends StatelessWidget {
  final StockMovement movement;
  final bool isExpanded;
  final VoidCallback onTap;
  final bool isHovered;

  const MovementHeader({
    super.key,
    required this.movement,
    required this.isExpanded,
    required this.onTap,
    this.isHovered = false,
  });

  // ─── Helpers ──────────────────────────────────────────────────────
  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'created':
        return AppColors.primary;
      case 'restock':
        return AppColors.success;
      case 'sale':
        return AppColors.error;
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

  Color _getQuantityColor(int quantityChange) {
    if (quantityChange > 0) return AppColors.success;
    if (quantityChange < 0) return AppColors.error;
    return AppColors.textMuted;
  }

  String _getQuantityDisplay(int quantityChange) {
    if (quantityChange > 0) return '+$quantityChange';
    if (quantityChange < 0) return '$quantityChange';
    return '0';
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else if (difference.inDays < 30) {
      return '${(difference.inDays / 7).floor()}w ago';
    } else {
      return DateFormat('MMM d').format(time);
    }
  }

  // Determines left border color based on movement direction/type
  Color _getBorderColor() {
    final type = movement.movementType.toLowerCase();
    if (type == 'sale' || type == 'adjustment' && movement.quantityChange < 0) {
      return AppColors.error;
    } else if (type == 'restock' || type == 'created' || movement.quantityChange > 0) {
      return AppColors.success;
    } else if (type == 'adjustment') {
      return AppColors.warning;
    } else if (type == 'archive') {
      return AppColors.primaryLight;
    } else if (type == 'unarchive') {
      return AppColors.info;
    }
    return AppColors.textMuted;
  }

  @override
  Widget build(BuildContext context) {
    final isSmall = MediaQuery.of(context).size.width < 700;
    final typeColor = _getTypeColor(movement.movementType);
    final typeIcon = _getTypeIcon(movement.movementType);
    final qtyColor = _getQuantityColor(movement.quantityChange);
    final qtyDisplay = _getQuantityDisplay(movement.quantityChange);
    final timeDisplay = _formatTime(movement.createdAt.toLocal());
    final variantName = movement.notes != null && movement.notes!.contains('Variant:')
        ? movement.notes!.split('Variant:').last.trim().split(',').first.trim()
        : null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
          vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
        ),
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(
              color: _getBorderColor(),
              width: 4,
            ),
          ),
        ),
        child: Row(
          children: [
            // ─── Icon ──────────────────────────────────────────────────

            const SizedBox(width: AppDimensions.sm),

            // ─── Product info ─────────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    movement.productName,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: isSmall ? 13 : 14,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (variantName != null)
                    Text(
                      variantName,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                        fontSize: isSmall ? 10 : 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppDimensions.sm),

            // ─── Movement Type Badge ──────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: typeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: typeColor.withValues(alpha: 0.2)),
              ),
              child: Text(
                movement.typeDisplay,
                style: AppTypography.labelSmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: typeColor,
                  fontSize: isSmall ? 9 : 10,
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.sm),

            // ─── Quantity ──────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              child: Text(
                qtyDisplay,
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: qtyColor,
                  fontSize: isSmall ? 14 : 16,
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.sm),

            // ─── Time ──────────────────────────────────────────────────
            if (!isSmall)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  timeDisplay,
                  style: AppTypography.caption.copyWith(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            if (!isSmall) const SizedBox(width: AppDimensions.sm),

            // ─── Admin ──────────────────────────────────────────────────
            if (!isSmall)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  movement.userEmail ?? 'System',
                  style: AppTypography.caption.copyWith(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (!isSmall) const SizedBox(width: AppDimensions.sm),

            // ─── Expand icon (chevron) ─────────────────────────────────
            AnimatedRotation(
              duration: const Duration(milliseconds: 250),
              turns: isExpanded ? 0.5 : 0,
              child: Icon(
                PhosphorIcons.caretDown,
                size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}