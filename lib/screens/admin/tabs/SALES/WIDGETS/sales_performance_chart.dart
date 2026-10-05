import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class SalesPerformanceChart extends StatelessWidget {
  final List<Map<String, dynamic>> chartData;
  final double weeklyRevenue;
  final double monthlyRevenue;
  final bool isSmall;

  const SalesPerformanceChart({
    super.key,
    required this.chartData,
    required this.weeklyRevenue,
    required this.monthlyRevenue,
    required this.isSmall,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.3), width: 1),
      ),
      child: Padding(
        padding: EdgeInsets.all(isSmall ? AppDimensions.sm : AppDimensions.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    PhosphorIcons.chartLine,
                    size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                    color: AppColors.info,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  'Sales Performance',
                  style: isSmall
                      ? AppTypography.titleSmall.copyWith(fontSize: 14, fontWeight: FontWeight.w600)
                      : AppTypography.headlineSmall,
                ),
                const Spacer(),
                Row(
                  children: [
                    _buildStatChip('Weekly', '₱${weeklyRevenue.toStringAsFixed(0)}', AppColors.success, isSmall),
                    const SizedBox(width: 4),
                    _buildStatChip('Monthly', '₱${monthlyRevenue.toStringAsFixed(0)}', AppColors.primary, isSmall),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),
            if (chartData.isNotEmpty)
              SizedBox(
                height: isSmall ? 140 : 180,
                child: LineChart(
                  LineChartData(
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (value) => FlLine(color: AppColors.border.withValues(alpha: 0.2), strokeWidth: 1),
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
                              return Text(
                                chartData[index]['day'],
                                style: AppTypography.caption.copyWith(fontSize: isSmall ? 8 : 9, color: AppColors.textMuted),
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
                        color: AppColors.info,
                        barWidth: 3,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(show: true, color: AppColors.info.withValues(alpha: 0.1)),
                      ),
                    ],
                    minX: 0,
                    maxX: (chartData.length - 1).toDouble(),
                    minY: 0,
                    maxY: chartData.map((e) => e['sales'] as double).reduce((a, b) => a > b ? a : b) * 1.2 + 100,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatChip(String label, String value, Color color, bool isSmall) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppTypography.caption.copyWith(
              fontSize: isSmall ? 8 : 9,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            value,
            style: AppTypography.labelSmall.copyWith(
              fontSize: isSmall ? 9 : 10,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}