// lib/screens/admin/tabs/OVERVIEW/WIDGETS/key_metrics.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/models/dashboard_data.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class KeyMetrics extends StatelessWidget {
  final DashboardData data;
  final bool isSmall;
  final Color? backgroundColor;

  const KeyMetrics({
    super.key,
    required this.data,
    required this.isSmall,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final metrics = [
      _MetricItem(
        title: 'Today\'s Sales',
        value: '₱${data.todaySales.toStringAsFixed(2)}',
        icon: PhosphorIcons.calendarCheck,
      ),
      _MetricItem(
        title: 'Today\'s Orders',
        value: '${data.todayOrders}',
        icon: PhosphorIcons.receipt,
      ),
      _MetricItem(
        title: 'Total Revenue',
        value: '₱${data.totalRevenue.toStringAsFixed(2)}',
        icon: PhosphorIcons.coin,
      ),
      _MetricItem(
        title: 'Avg Order Value',
        value: '₱${data.avgOrderValue.toStringAsFixed(2)}',
        icon: PhosphorIcons.scales,
      ),
      _MetricItem(
        title: 'Inventory Value',
        value: '₱${data.totalInventoryValue.toStringAsFixed(0)}',
        icon: PhosphorIcons.package,
      ),
      _MetricItem(
        title: 'Stock Health',
        value: '${data.inventoryHealth}%',
        icon: PhosphorIcons.heart,
      ),
    ];

    final double cardRadius = isSmall ? AppDimensions.radiusLarge : AppDimensions.radiusXLarge;
    final double innerPadding = isSmall ? AppDimensions.md : AppDimensions.lg;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface, // solid white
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
            // ─── Title ─────────────────────────────────────────────
            Text(
              'Key Metrics',
              style: AppTypography.headlineSmall.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                fontSize: isSmall ? 14 : 16,
              ),
            ),
            const SizedBox(height: AppDimensions.sm),

            // ─── Grid ──────────────────────────────────────────────
            _ResponsiveGrid(
              crossAxisCount: isSmall ? 2 : 4,
              spacing: AppDimensions.sm,
              runSpacing: AppDimensions.sm,
              children: metrics.map((item) => _buildMetricTile(item)).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricTile(_MetricItem item) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AppDimensions.xs,
        horizontal: AppDimensions.xs,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
        color: AppColors.surfaceVariant.withValues(alpha: 0.4),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.2),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          Icon(
            item.icon,
            size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
            color: AppColors.textMuted,
          ),
          const SizedBox(width: AppDimensions.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.value,
                  style: AppTypography.headlineSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    fontSize: isSmall ? 14 : 18,
                    height: 1.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  item.title,
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: isSmall ? 9 : 11,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Helper Classes ─────────────────────────────────────────────

class _MetricItem {
  final String title;
  final String value;
  final IconData icon;

  const _MetricItem({
    required this.title,
    required this.value,
    required this.icon,
  });
}

class _ResponsiveGrid extends StatelessWidget {
  final int crossAxisCount;
  final double spacing;
  final double runSpacing;
  final List<Widget> children;

  const _ResponsiveGrid({
    required this.crossAxisCount,
    required this.spacing,
    required this.runSpacing,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - (crossAxisCount - 1) * spacing) / crossAxisCount;
        return Wrap(
          spacing: spacing,
          runSpacing: runSpacing,
          children: children.map((child) => SizedBox(width: width, child: child)).toList(),
        );
      },
    );
  }
}