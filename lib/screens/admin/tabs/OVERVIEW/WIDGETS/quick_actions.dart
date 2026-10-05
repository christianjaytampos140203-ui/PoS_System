// lib/screens/admin/tabs/OVERVIEW/WIDGETS/quick_actions.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class QuickActions extends StatelessWidget {
  final bool isSmall;
  final Color? backgroundColor;

  const QuickActions({
    super.key,
    required this.isSmall,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final actions = [
      {'icon': PhosphorIcons.plus, 'label': 'Add Product', 'color': AppColors.primary},
      {'icon': PhosphorIcons.truck, 'label': 'Restock', 'color': AppColors.success},
      {'icon': PhosphorIcons.scales, 'label': 'Adjust Inventory', 'color': AppColors.warning},
      {'icon': PhosphorIcons.folder, 'label': 'Create Category', 'color': AppColors.primaryLight},
      {'icon': PhosphorIcons.user, 'label': 'Add Supplier', 'color': AppColors.info},
      {'icon': PhosphorIcons.receipt, 'label': 'View Sales', 'color': AppColors.primary},
      {'icon': PhosphorIcons.chartBar, 'label': 'Reports', 'color': AppColors.primaryLight},
    ];

    final double cardRadius = isSmall ? AppDimensions.radiusLarge : AppDimensions.radiusXLarge;
    final double innerPadding = isSmall ? AppDimensions.md : AppDimensions.lg;

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.surface,
        borderRadius: BorderRadius.circular(cardRadius),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.4),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(alpha: 0.12),
            blurRadius: 20,
            spreadRadius: 2,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.6),
            blurRadius: 6,
            spreadRadius: -1,
            offset: const Offset(0, -1),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(innerPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Header ────────────────────────────────────────────
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    PhosphorIcons.lightning,
                    size: isSmall ? 14 : 18,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppDimensions.xs),
                Text(
                  'Quick Actions',
                  style: AppTypography.headlineSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: isSmall ? 14 : 16,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),

            // ─── Action Buttons ───────────────────────────────────
            Wrap(
              spacing: AppDimensions.xs,
              runSpacing: AppDimensions.xs,
              children: actions.map((action) {
                final color = action['color'] as Color;
                return OutlinedButton.icon(
                  onPressed: () {},
                  icon: Icon(
                    action['icon'] as IconData,
                    size: isSmall ? 14 : 16,
                    color: color,
                  ),
                  label: Text(
                    action['label'] as String,
                    style: AppTypography.labelMedium.copyWith(
                      fontSize: isSmall ? 10 : 11,
                      fontWeight: FontWeight.w500,
                      color: color,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: color,
                    side: BorderSide(color: color.withValues(alpha: 0.4), width: 1),
                    padding: EdgeInsets.symmetric(
                      horizontal: isSmall ? 8 : 12,
                      vertical: isSmall ? 4 : 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                    ),
                    elevation: 0,
                    backgroundColor: Colors.transparent,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}