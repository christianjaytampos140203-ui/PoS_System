// lib/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_status_header.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:provider/provider.dart';
import 'package:retail_pos/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_status_controller.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class CashierStatusHeader extends StatelessWidget {
  const CashierStatusHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CashierStatusController>();
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < AppDimensions.breakpointMobile;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // ─── Left: Icon + Title + Count Badge ──────────────────
        Row(
          children: [
            Icon(
              PhosphorIcons.users,
              size: isSmall ? AppDimensions.iconMedium : AppDimensions.iconLarge,
              color: AppColors.textPrimary,
            ),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Cashiers',
              style: AppTypography.headingLarge.copyWith(
                fontSize: isSmall ? 18 : 24,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.xs,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${controller.totalCashiers}',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
        // ─── Right: Last Updated + Refresh ──────────────────────
        Row(
          children: [
            if (controller.lastUpdated != null)
              Padding(
                padding: const EdgeInsets.only(right: AppDimensions.sm),
                child: Text(
                  'Updated ${_formatLastUpdated(controller.lastUpdated!)}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
                ),
              ),
            IconButton(
              icon: Icon(
                PhosphorIcons.arrowsClockwise,
                size: 18,
                color: AppColors.textSecondary,
              ),
              onPressed: controller.refresh,
              tooltip: 'Refresh',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            ),
          ],
        ),
      ],
    );
  }

  String _formatLastUpdated(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}