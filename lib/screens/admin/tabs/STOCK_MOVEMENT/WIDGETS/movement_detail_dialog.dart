// lib/screens/admin/tabs/stock_movement/widgets/movement_detail_dialog.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

// Theme
import '../../../../../../theme/app_colors.dart';
import '../../../../../../theme/app_typography.dart';
import '../../../../../../theme/app_dimensions.dart';

// Models & Widgets
import '../../../../../../models/stock_movement.dart';
import 'movement_expanded.dart';

class MovementDetailDialog extends StatelessWidget {
  final StockMovement movement;
  final List<StockMovement> timelineMovements;
  final bool isLoadingTimeline;

  const MovementDetailDialog({
    super.key,
    required this.movement,
    required this.timelineMovements,
    required this.isLoadingTimeline,
  });

  @override
  Widget build(BuildContext context) {
    final isSmall = MediaQuery.of(context).size.width < 600;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
      ),
      elevation: AppDimensions.elevationHigh,
      child: Container(
        width: isSmall ? double.infinity : 600,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        padding: const EdgeInsets.all(AppDimensions.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Simple header ──────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        PhosphorIcons.arrowLeft,
                        size: AppDimensions.iconMedium,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: () => Navigator.pop(context),
                      splashRadius: 20,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Text(
                      'Activity Detail',
                      style: AppTypography.headingSmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: Icon(
                    PhosphorIcons.x,
                    size: AppDimensions.iconMedium,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: () => Navigator.pop(context),
                  splashRadius: 20,
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),
            // ─── Main Content ──────────────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                child: MovementExpanded(
                  movement: movement,
                  timelineMovements: timelineMovements,
                  isLoadingTimeline: isLoadingTimeline,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}