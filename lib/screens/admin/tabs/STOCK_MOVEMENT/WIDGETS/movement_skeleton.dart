// lib/screens/admin/tabs/stock_movement/widgets/movement_skeleton.dart
import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

// Theme
import '../../../../../../theme/app_colors.dart';
import '../../../../../../theme/app_dimensions.dart';

/// A skeleton loading widget that mimics the collapsed movement card layout.
class MovementSkeleton extends StatelessWidget {
  final int itemCount;

  const MovementSkeleton({super.key, this.itemCount = 5});

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      ignoreContainers: true,
      effect: ShimmerEffect(
        baseColor: AppColors.surfaceVariant,
        highlightColor: AppColors.surface,
      ),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
        itemCount: itemCount,
        itemBuilder: (context, index) => _buildSkeletonCard(),
      ),
    );
  }

  Widget _buildSkeletonCard() {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.md,
          vertical: AppDimensions.sm,
        ),
        child: Row(
          children: [
            // ─── Left border indicator placeholder ──────────────────
            Container(
              width: 4,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: AppDimensions.md),

            // ─── Icon placeholder ────────────────────────────────────
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.border,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppDimensions.sm),

            // ─── Product name + variant ──────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    height: 14,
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
            const SizedBox(width: AppDimensions.sm),

            // ─── Type badge placeholder ──────────────────────────────
            Container(
              width: 60,
              height: 20,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(width: AppDimensions.sm),

            // ─── Quantity placeholder ────────────────────────────────
            Container(
              width: 40,
              height: 16,
              color: AppColors.border,
            ),
            const SizedBox(width: AppDimensions.sm),

            // ─── Timestamp placeholder ───────────────────────────────
            Container(
              width: 70,
              height: 12,
              color: AppColors.border,
            ),
            const SizedBox(width: AppDimensions.sm),

            // ─── Admin name placeholder ──────────────────────────────
            Container(
              width: 60,
              height: 12,
              color: AppColors.border,
            ),
            const SizedBox(width: AppDimensions.sm),

            // ─── Expand icon placeholder ─────────────────────────────
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: AppColors.border,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}