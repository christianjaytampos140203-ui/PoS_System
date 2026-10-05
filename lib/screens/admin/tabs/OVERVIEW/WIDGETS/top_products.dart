// lib/screens/admin/tabs/OVERVIEW/WIDGETS/top_products.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/models/product.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class TopProducts extends StatelessWidget {
  final List<Map<String, dynamic>> topSellers;
  final bool isSmall;
  final Color? backgroundColor;

  const TopProducts({
    super.key,
    required this.topSellers,
    required this.isSmall,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final top5 = topSellers.take(5).toList();
    if (top5.isEmpty) {
      return const SizedBox.shrink();
    }

    final maxQty = top5.isNotEmpty ? top5.map((e) => e['quantity'] as int).reduce((a, b) => a > b ? a : b) : 1;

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
                    color: AppColors.success.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    PhosphorIcons.trophy,
                    size: isSmall ? 14 : 18,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(width: AppDimensions.xs),
                Text(
                  'Top Products',
                  style: AppTypography.headlineSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: isSmall ? 14 : 16,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),

            // ─── Product List ─────────────────────────────────────
            ...top5.asMap().entries.map((entry) {
              final index = entry.key;
              final data = entry.value;
              final product = data['product'] as Product;
              final quantity = data['quantity'] as int;
              final revenue = data['revenue'] as double;
              final percentage = maxQty > 0 ? (quantity / maxQty * 100) : 0;

              return Padding(
                padding: const EdgeInsets.only(bottom: AppDimensions.xs),
                child: Row(
                  children: [
                    // Rank
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: AppTypography.labelSmall.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.xs),

                    // Product info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            style: AppTypography.bodyMedium.copyWith(
                              fontWeight: FontWeight.w500,
                              fontSize: isSmall ? 12 : 13,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${quantity} sold · ₱${revenue.toStringAsFixed(2)}',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: isSmall ? 9 : 10,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Percentage pill
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                        border: Border.all(
                          color: AppColors.success.withValues(alpha: 0.3),
                          width: 0.5,
                        ),
                      ),
                      child: Text(
                        '${percentage.toStringAsFixed(0)}%',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.success,
                          fontWeight: FontWeight.bold,
                          fontSize: 9,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}