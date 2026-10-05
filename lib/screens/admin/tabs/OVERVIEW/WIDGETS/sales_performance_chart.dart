// lib/screens/admin/tabs/OVERVIEW/WIDGETS/sales_performance_chart.dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class SalesPerformanceChart extends StatelessWidget {
  final List<Map<String, dynamic>> chartData;
  final double weeklyRevenue;
  final double monthlyRevenue;
  final bool isSmall;
  final Color? backgroundColor;

  const SalesPerformanceChart({
    super.key,
    required this.chartData,
    required this.weeklyRevenue,
    required this.monthlyRevenue,
    required this.isSmall,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final totalSales = chartData.fold(0.0, (sum, item) => sum + (item['sales'] as double));
    final avgSales = chartData.isNotEmpty ? totalSales / chartData.length : 0.0;
    final maxSale = chartData.isNotEmpty
        ? chartData.map((e) => e['sales'] as double).reduce((a, b) => a > b ? a : b)
        : 0.0;
    final maxDay = chartData.isNotEmpty
        ? chartData.firstWhere((e) => e['sales'] == maxSale)['day'] as String
        : '—';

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
            // ─── Header ──────────────────────────────────────────────
            Row(
              children: [
                Text(
                  'Sales Performance',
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
                      color: AppColors.border.withValues(alpha: 0.2),
                      width: 0.5,
                    ),
                    color: AppColors.surfaceVariant.withValues(alpha: 0.4),
                  ),
                  child: Text(
                    'Total ₱${totalSales.toStringAsFixed(0)}',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),

            // ─── Summary Stats Row ──────────────────────────────────
            if (chartData.isNotEmpty) ...[
              Wrap(
                spacing: AppDimensions.xs,
                runSpacing: AppDimensions.xs,
                children: [
                  _statChip(
                    label: 'Highest Day',
                    value: '$maxDay  ·  ₱${maxSale.toStringAsFixed(2)}',
                  ),
                  _statChip(
                    label: 'Average',
                    value: '₱${avgSales.toStringAsFixed(2)}',
                  ),
                  _statChip(
                    label: 'Weekly Total',
                    value: '₱${weeklyRevenue.toStringAsFixed(0)}',
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.md),
            ],

            // ─── Chart ───────────────────────────────────────────────
            if (chartData.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                  color: AppColors.surfaceVariant.withValues(alpha: 0.3),
                ),
                child: SizedBox(
                  height: isSmall ? 100 : 140,
                  child: LineChart(
                    LineChartData(
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: AppColors.border.withValues(alpha: 0.2),
                          strokeWidth: 0.5,
                          dashArray: const [4, 4],
                        ),
                      ),
                      titlesData: FlTitlesData(
                        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (index >= 0 && index < chartData.length) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Text(
                                    chartData[index]['day'],
                                    style: AppTypography.caption.copyWith(
                                      fontSize: isSmall ? 8 : 9,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                );
                              }
                              return const Text('');
                            },
                            interval: 1,
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        LineChartBarData(
                          spots: chartData.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value['sales'] as double)).toList(),
                          isCurved: true,
                          color: AppColors.primary,
                          barWidth: 2.5,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            color: AppColors.primary.withValues(alpha: 0.12),
                          ),
                        ),
                      ],
                      minX: 0,
                      maxX: (chartData.length - 1).toDouble(),
                      minY: 0,
                      maxY: chartData.map((e) => e['sales'] as double).reduce((a, b) => a > b ? a : b) * 1.2 + 100,
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          tooltipRoundedRadius: AppDimensions.radiusSmall,
                          tooltipBorder: BorderSide(
                            color: AppColors.border.withValues(alpha: 0.2),
                            width: 0.5,
                          ),
                          getTooltipItems: (touchedSpots) {
                            return touchedSpots.map((spot) {
                              return LineTooltipItem(
                                '₱${spot.y.toStringAsFixed(2)}',
                                AppTypography.bodyMedium.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              );
                            }).toList();
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // ─── Footnote ─────────────────────────────────────────────
            if (chartData.isNotEmpty) ...[
              const SizedBox(height: AppDimensions.xs),
              Text(
                'Sales trend over last ${chartData.length} days',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                  fontSize: isSmall ? 8 : 9,
                ),
              ),
            ] else ...[
              const SizedBox(height: AppDimensions.md),
              Center(
                child: Text(
                  'No sales data available',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textMuted,
                    fontSize: isSmall ? 12 : 14,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ─── Stat Chip ──────────────────────────────────────────────────
  Widget _statChip({
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.15),
          width: 0.5,
        ),
        color: AppColors.surfaceVariant.withValues(alpha: 0.4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
              fontSize: isSmall ? 9 : 10,
            ),
          ),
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
}