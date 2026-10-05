// lib/screens/admin/tabs/OVERVIEW/WIDGETS/financial_summary.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class FinancialSummary extends StatelessWidget {
  final double grossRevenue;
  final double discounts;
  final double taxes;
  final double netRevenue;
  final Map<String, int> paymentMethods;
  final double avgOrderValue;
  final bool isSmall;
  final Color? backgroundColor;

  const FinancialSummary({
    super.key,
    required this.grossRevenue,
    required this.discounts,
    required this.taxes,
    required this.netRevenue,
    required this.paymentMethods,
    required this.avgOrderValue,
    required this.isSmall,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final metrics = [
      _MetricData(
        label: 'Gross Revenue',
        value: '₱${grossRevenue.toStringAsFixed(2)}',
        icon: PhosphorIcons.coin,
      ),
      _MetricData(
        label: 'Discounts',
        value: '₱${discounts.toStringAsFixed(2)}',
        icon: PhosphorIcons.percent,
      ),
      _MetricData(
        label: 'Taxes',
        value: '₱${taxes.toStringAsFixed(2)}',
        icon: PhosphorIcons.scales,
      ),
      _MetricData(
        label: 'Net Revenue',
        value: '₱${netRevenue.toStringAsFixed(2)}',
        icon: PhosphorIcons.trendUp,
        isHighlighted: true,
      ),
      _MetricData(
        label: 'Avg Order Value',
        value: '₱${avgOrderValue.toStringAsFixed(2)}',
        icon: PhosphorIcons.shoppingCart,
      ),
    ];

    final paymentIcons = {
      'cash': PhosphorIcons.money,
      'card': PhosphorIcons.creditCard,
      'gcash': PhosphorIcons.qrCode,
      'paypal': PhosphorIcons.paypalLogo,
      'bank_transfer': PhosphorIcons.bank,
    };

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
            Row(
              children: [
                Icon(
                  PhosphorIcons.coin,
                  size: isSmall ? 16 : 20,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: AppDimensions.xs),
                Text(
                  'Financial Summary',
                  style: AppTypography.headlineSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    fontSize: isSmall ? 14 : 16,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2),
                      width: 0.5,
                    ),
                    color: AppColors.surfaceVariant.withValues(alpha: 0.4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Net: ',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                          fontSize: 9,
                        ),
                      ),
                      Text(
                        '₱${netRevenue.toStringAsFixed(2)}',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),

            // ─── Metrics Grid ────────────────────────────────────────
            _ResponsiveGrid(
              crossAxisCount: isSmall ? 2 : 4,
              spacing: AppDimensions.xs,
              runSpacing: AppDimensions.xs,
              children: metrics.map((m) => _buildMetricItem(m)).toList(),
            ),

            const SizedBox(height: AppDimensions.sm),

            // ─── Payment Methods ────────────────────────────────────
            if (paymentMethods.isNotEmpty) ...[
              const Divider(
                color: AppColors.border,
                height: 1,
                thickness: 0.5,
              ),
              const SizedBox(height: AppDimensions.xs),
              Row(
                children: [
                  Text(
                    'Payment Methods',
                    style: AppTypography.labelMedium.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                      fontSize: isSmall ? 10 : 11,
                    ),
                  ),
                  const Spacer(),
                  Wrap(
                    spacing: AppDimensions.xs,
                    runSpacing: AppDimensions.xxs,
                    children: paymentMethods.entries.map((entry) {
                      final method = entry.key.toLowerCase();
                      final icon = paymentIcons[method] ?? PhosphorIcons.creditCard;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                          border: Border.all(
                            color: AppColors.border.withValues(alpha: 0.3),
                            width: 0.5,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              icon,
                              size: 10,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${entry.key.toUpperCase()}: ${entry.value}',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: isSmall ? 8 : 9,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMetricItem(_MetricData data) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
        border: Border.all(
          color: data.isHighlighted
              ? AppColors.primary.withValues(alpha: 0.2)
              : AppColors.border.withValues(alpha: 0.15),
          width: data.isHighlighted ? 1 : 0.5,
        ),
      ),
      child: Row(
        children: [
          Icon(
            data.icon,
            size: isSmall ? 14 : 16,
            color: data.isHighlighted ? AppColors.primary : AppColors.textMuted,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.value,
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: data.isHighlighted ? AppColors.primary : AppColors.textPrimary,
                    fontSize: isSmall ? 13 : 15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  data.label,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: isSmall ? 8 : 9,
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

// ─── Helper classes ────────────────────────────────────────────────

class _MetricData {
  final String label;
  final String value;
  final IconData icon;
  final bool isHighlighted;

  _MetricData({
    required this.label,
    required this.value,
    required this.icon,
    this.isHighlighted = false,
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