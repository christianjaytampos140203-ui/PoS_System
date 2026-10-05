// lib/screens/admin/tabs/OVERVIEW/WIDGETS/inventory_insight.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class InventoryInsights extends StatelessWidget {
  final Map<String, int> categoryCount;
  final Map<String, double> categoryValue;
  final int lowStockCount;
  final int outOfStockCount;
  final int inventoryHealth;
  final bool isSmall;
  final Color? backgroundColor;

  const InventoryInsights({
    super.key,
    required this.categoryCount,
    required this.categoryValue,
    required this.lowStockCount,
    required this.outOfStockCount,
    required this.inventoryHealth,
    required this.isSmall,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final sorted = categoryCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.take(5).toList();
    final totalItems = categoryCount.values.fold(0, (sum, v) => sum + v);
    final totalValue = categoryValue.values.fold(0.0, (sum, v) => sum + v);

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
            // ─── Header ──────────────────────────────────────────────
            _buildHeader(context),
            const SizedBox(height: AppDimensions.sm),

            // ─── Summary Row ──────────────────────────────────────────
            if (categoryCount.isNotEmpty) ...[
              _buildSummaryRow(totalItems, totalValue),
              const SizedBox(height: AppDimensions.sm),
            ],

            // ─── Category list ──────────────────────────────────────
            if (categoryCount.isEmpty)
              _buildEmptyState()
            else
              ...top.map((entry) => _buildCategoryTile(
                    entry.key,
                    entry.value,
                    totalItems,
                    categoryValue[entry.key] ?? 0,
                  )),

            if (sorted.length > 5)
              Padding(
                padding: const EdgeInsets.only(top: AppDimensions.xxs),
                child: Text(
                  'and ${sorted.length - 5} more categories',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                    fontSize: isSmall ? 9 : 10,
                  ),
                ),
              ),

            const SizedBox(height: AppDimensions.sm),

            // ─── Stock chips ────────────────────────────────────────
            Wrap(
              spacing: AppDimensions.xs,
              runSpacing: AppDimensions.xs,
              children: [
                _stockChip('Low Stock', lowStockCount, AppColors.warning),
                _stockChip('Out of Stock', outOfStockCount, AppColors.error),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── Header with health circle ──────────────────────────────────────
  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Icon(
          PhosphorIcons.folder,
          size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
          color: AppColors.textMuted,
        ),
        const SizedBox(width: AppDimensions.xs),
        Text(
          'Inventory Insights',
          style: AppTypography.headlineSmall.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            fontSize: isSmall ? 14 : 16,
          ),
        ),
        const Spacer(),
        // Health circular indicator
        Row(
          children: [
            SizedBox(
              width: isSmall ? 28 : 32,
              height: isSmall ? 28 : 32,
              child: CircularProgressIndicator(
                value: inventoryHealth / 100,
                backgroundColor: AppColors.border.withValues(alpha: 0.3),
                color: _healthColor(inventoryHealth),
                strokeWidth: isSmall ? 3 : 4,
              ),
            ),
            const SizedBox(width: AppDimensions.xs),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$inventoryHealth%',
                  style: AppTypography.labelSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: _healthColor(inventoryHealth),
                    fontSize: isSmall ? 10 : 12,
                  ),
                ),
                Text(
                  'Health',
                  style: AppTypography.labelXSmall.copyWith(
                    color: AppColors.textMuted,
                    fontSize: isSmall ? 7 : 8,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Color _healthColor(int health) {
    if (health >= 70) return AppColors.success;
    if (health >= 40) return AppColors.warning;
    return AppColors.error;
  }

  // ─── Summary Row ──────────────────────────────────────────────────
  Widget _buildSummaryRow(int totalItems, double totalValue) {
    return Row(
      children: [
        _summaryChip(
          label: 'Categories',
          value: '${categoryCount.length}',
        ),
        const SizedBox(width: AppDimensions.sm),
        _summaryChip(
          label: 'Total Items',
          value: '$totalItems',
        ),
        const SizedBox(width: AppDimensions.sm),
        _summaryChip(
          label: 'Total Value',
          value: '₱${totalValue.toStringAsFixed(0)}',
        ),
      ],
    );
  }

  Widget _summaryChip({
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.xs,
        vertical: AppDimensions.xxs,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
        color: AppColors.surfaceVariant,
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.2),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
              fontSize: isSmall ? 9 : 10,
            ),
          ),
          const SizedBox(width: AppDimensions.xxs),
          Text(
            value,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: isSmall ? 9 : 10,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Category Tile ──────────────────────────────────────────────
  Widget _buildCategoryTile(String name, int count, int totalItems, double value) {
    final percentage = totalItems > 0 ? (count / totalItems * 100) : 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.xs),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(AppDimensions.radiusXSmall),
            ),
          ),
          const SizedBox(width: AppDimensions.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      name,
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w500,
                        fontSize: isSmall ? 12 : 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '$count items  ·  ₱${value.toStringAsFixed(0)}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: isSmall ? 9 : 10,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.xxxs),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusXSmall),
                  child: LinearProgressIndicator(
                    value: percentage / 100,
                    backgroundColor: AppColors.border.withValues(alpha: 0.2),
                    color: AppColors.primaryLight.withValues(alpha: 0.6),
                    minHeight: 4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Empty State ─────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppDimensions.md),
        child: Text(
          'No categories available',
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.textMuted,
            fontSize: isSmall ? 12 : 14,
          ),
        ),
      ),
    );
  }

  // ─── Stock Chip ──────────────────────────────────────────────────
  Widget _stockChip(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.xs,
        vertical: AppDimensions.xxs,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(
          color: color.withValues(alpha: 0.25),
          width: 0.5,
        ),
        color: color.withValues(alpha: 0.05),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
            ),
          ),
          const SizedBox(width: AppDimensions.xxs),
          Text(
            '$label: $count',
            style: AppTypography.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w500,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}