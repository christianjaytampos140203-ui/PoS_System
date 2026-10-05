// lib/screens/admin/tabs/SALES/WIDGETS/sales_summary_cards.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/models/sale.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_typography.dart';

class SalesSummaryCards extends StatelessWidget {
  final List<Sale> sales;
  final List<List<Map<String, dynamic>>> itemsList;
  final bool isSmall;
  final String selectedPreset;
  final DateTime? fromDate;
  final DateTime? toDate;

  const SalesSummaryCards({
    super.key,
    required this.sales,
    required this.itemsList,
    required this.isSmall,
    required this.selectedPreset,
    this.fromDate,
    this.toDate,
  });

  @override
  Widget build(BuildContext context) {
    final totalSales = sales.length;
    final totalRevenue = sales.fold(0.0, (sum, s) => sum + s.total);
    final avgOrder = totalSales > 0 ? totalRevenue / totalSales : 0.0;
    final totalItems = itemsList.fold(0, (sum, items) {
      return sum + items.fold(0, (s, item) => s + (item['quantity'] as int));
    });

    final metrics = [
      _MetricData(
        label: _buildPeriodLabel('Orders', selectedPreset, fromDate, toDate),
        value: totalSales.toDouble(),
        icon: PhosphorIcons.receipt,
        color: AppColors.primaryLight,
        format: (v) => v.toInt().toString(),
      ),
      _MetricData(
        label: _buildPeriodLabel('Sales', selectedPreset, fromDate, toDate),
        value: totalRevenue,
        icon: PhosphorIcons.coin,
        color: AppColors.success,
        format: (v) => '₱${v.toStringAsFixed(2)}',
      ),
      _MetricData(
        label: _buildPeriodLabel('Avg Order', selectedPreset, fromDate, toDate),
        value: avgOrder,
        icon: PhosphorIcons.trendUp,
        color: AppColors.warning,
        format: (v) => '₱${v.toStringAsFixed(2)}',
      ),
      _MetricData(
        label: _buildPeriodLabel('Items Sold', selectedPreset, fromDate, toDate),
        value: totalItems.toDouble(),
        icon: PhosphorIcons.shoppingCart,
        color: AppColors.info,
        format: (v) => v.toInt().toString(),
      ),
    ];

    return Card(
      elevation: 0,
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(isSmall ? 12 : 20),
        side: BorderSide(
          color: AppColors.border.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(isSmall ? 12 : 16),
        child: _ResponsiveGrid(
          crossAxisCount: isSmall ? 2 : 4,
          spacing: 8,
          runSpacing: 8,
          children: metrics.map((m) => _buildMetricCard(m, isSmall)).toList(),
        ),
      ),
    );
  }

  String _buildPeriodLabel(String metric, String preset, DateTime? from, DateTime? to) {
    // If no preset is selected (shouldn't happen after we set default), default to Today
    final effectivePreset = preset.isEmpty ? 'Today' : preset;
    switch (effectivePreset) {
      case 'Today':
        return "Today's $metric";
      case 'Yesterday':
        return "Yesterday's $metric";
      case 'This Week':
        return "This Week's $metric";
      case 'Last Week':
        return "Last Week's $metric";
      case 'This Month':
        return "This Month's $metric";
      case 'Last Month':
        return "Last Month's $metric";
      case 'This Year':
        return "Year-to-Date $metric";
      case 'Custom':
        if (from != null && to != null) {
          final dateFormat = DateFormat('MMM d');
          final yearFormat = DateFormat('yyyy');
          String range;
          if (from.year == to.year && from.month == to.month && from.day == to.day) {
            range = DateFormat('MMM d, yyyy').format(from);
          } else if (from.year == to.year) {
            range = '${dateFormat.format(from)}–${dateFormat.format(to)}';
          } else {
            range = '${dateFormat.format(from)}, ${yearFormat.format(from)} – ${dateFormat.format(to)}, ${yearFormat.format(to)}';
          }
          return "$metric: $range";
        } else {
          return "Selected $metric";
        }
      default:
        return metric;
    }
  }

  Widget _buildMetricCard(_MetricData data, bool isSmall) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surface, // white
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.15),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            data.icon,
            size: isSmall ? 14 : 18,
            color: data.color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeOut,
                  tween: Tween<double>(begin: 0, end: data.value),
                  builder: (context, value, child) {
                    return Text(
                      data.format(value),
                      style: AppTypography.headlineSmall.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        fontSize: isSmall ? 14 : 18,
                        height: 1.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    );
                  },
                ),
                Text(
                  data.label,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: isSmall ? 9 : 11,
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

class _MetricData {
  final String label;
  final double value;
  final IconData icon;
  final Color color;
  final String Function(double) format;

  _MetricData({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.format,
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