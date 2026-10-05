// lib/screens/admin/tabs/SALES/WIDGETS/sales_analytics_dashboard.dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/models/sale.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_dimensions.dart';
import 'package:retail_pos/theme/app_typography.dart';

class SalesAnalyticsDashboard extends StatelessWidget {
  final List<Map<String, dynamic>> salesData;
  final Map<String, dynamic> filters;
  final bool isLoading;

  const SalesAnalyticsDashboard({
    super.key,
    required this.salesData,
    required this.filters,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final sales = salesData.map((d) => d['sale'] as Sale).toList();
    final itemsList = salesData.map((d) => d['items'] as List<Map<String, dynamic>>).toList();

    final chartData = _computeChartData(sales, itemsList);
    final topProducts = _computeTopProducts(salesData, 10);
    final topVariants = _computeTopVariants(salesData, 10);
    final paymentStats = _computePaymentStats(sales);
    final cashierStats = _computeCashierStats(salesData);

    final isSmall = MediaQuery.of(context).size.width < 600;
    final isMedium = MediaQuery.of(context).size.width >= 600 &&
        MediaQuery.of(context).size.width < 1200;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── Date Range Chip ──────────────────────────────────────
          _buildDateRangeChip(),
          const SizedBox(height: AppDimensions.md),

          // ─── Charts ────────────────────────────────────────────────
          _buildChartSection(chartData, isSmall, isMedium),
          const SizedBox(height: AppDimensions.md),

          // ─── Top Products & Variants ──────────────────────────────
          _buildTopSection(topProducts, topVariants, isSmall),
          const SizedBox(height: AppDimensions.md),

          // ─── Payment Methods & Cashier Performance ────────────────
          _buildBottomSection(paymentStats, cashierStats, isSmall),
        ],
      ),
    );
  }

  // ─── Data computation methods (unchanged) ──────────────────────────

  Map<String, List<FlSpot>> _computeChartData(
    List<Sale> sales,
    List<List<Map<String, dynamic>>> itemsList,
  ) {
    final now = DateTime.now();
    final from = filters['fromDate'] as DateTime? ?? now.subtract(const Duration(days: 30));
    final to = filters['toDate'] as DateTime? ?? now;
    final days = to.difference(from).inDays + 1;
    final useDays = days <= 31;

    Map<DateTime, double> revenueMap = {};
    Map<DateTime, int> ordersMap = {};
    Map<DateTime, int> itemsMap = {};

    for (int i = 0; i < sales.length; i++) {
      final sale = sales[i];
      final dateKey = DateTime(
        sale.createdAt.year,
        sale.createdAt.month,
        useDays ? sale.createdAt.day : 1,
      );
      revenueMap[dateKey] = (revenueMap[dateKey] ?? 0) + sale.total;
      ordersMap[dateKey] = (ordersMap[dateKey] ?? 0) + 1;
      final itemCount = itemsList[i].fold(0, (sum, item) => sum + (item['quantity'] as int));
      itemsMap[dateKey] = (itemsMap[dateKey] ?? 0) + itemCount;
    }

    final sortedKeys = revenueMap.keys.toList()..sort();

    final revenueSpots = sortedKeys.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), revenueMap[entry.value]!);
    }).toList();

    final ordersSpots = sortedKeys.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), ordersMap[entry.value]!.toDouble());
    }).toList();

    final itemsSpots = sortedKeys.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), itemsMap[entry.value]!.toDouble());
    }).toList();

    return {
      'revenue': revenueSpots,
      'orders': ordersSpots,
      'items': itemsSpots,
    };
  }

  List<Map<String, dynamic>> _computeTopProducts(
    List<Map<String, dynamic>> data,
    int limit,
  ) {
    Map<String, double> productRevenue = {};
    Map<String, int> productQuantity = {};
    for (var entry in data) {
      final items = entry['items'] as List<Map<String, dynamic>>;
      for (var item in items) {
        final name = item['product_name'] ?? 'Unknown';
        final qty = item['quantity'] as int;
        final total = item['total'] as double;
        productRevenue[name] = (productRevenue[name] ?? 0) + total;
        productQuantity[name] = (productQuantity[name] ?? 0) + qty;
      }
    }
    final sorted = productRevenue.keys.toList()
      ..sort((a, b) => productRevenue[b]!.compareTo(productRevenue[a]!));
    final top = sorted.take(limit).map((name) => {
      'name': name,
      'quantity': productQuantity[name]!,
      'revenue': productRevenue[name]!,
    }).toList();
    return top;
  }

  List<Map<String, dynamic>> _computeTopVariants(
    List<Map<String, dynamic>> data,
    int limit,
  ) {
    Map<String, double> variantRevenue = {};
    Map<String, int> variantQuantity = {};
    Map<String, String> variantProduct = {};
    for (var entry in data) {
      final items = entry['items'] as List<Map<String, dynamic>>;
      for (var item in items) {
        final variantName = item['variant_name'] as String?;
        if (variantName != null && variantName.isNotEmpty) {
          final productName = item['product_name'] ?? 'Unknown';
          final key = '$productName - $variantName';
          final qty = item['quantity'] as int;
          final total = item['total'] as double;
          variantRevenue[key] = (variantRevenue[key] ?? 0) + total;
          variantQuantity[key] = (variantQuantity[key] ?? 0) + qty;
          variantProduct[key] = productName;
        }
      }
    }
    final sorted = variantRevenue.keys.toList()
      ..sort((a, b) => variantRevenue[b]!.compareTo(variantRevenue[a]!));
    final top = sorted.take(limit).map((key) => {
      'variant': key.split(' - ').last,
      'product': variantProduct[key]!,
      'quantity': variantQuantity[key]!,
      'revenue': variantRevenue[key]!,
    }).toList();
    return top;
  }

  Map<String, Map<String, dynamic>> _computePaymentStats(List<Sale> sales) {
    Map<String, double> totalByMethod = {};
    Map<String, int> countByMethod = {};
    for (var sale in sales) {
      final method = sale.paymentMethod;
      totalByMethod[method] = (totalByMethod[method] ?? 0) + sale.total;
      countByMethod[method] = (countByMethod[method] ?? 0) + 1;
    }
    final totalRevenue = totalByMethod.values.fold(0.0, (a, b) => a + b);
    Map<String, Map<String, dynamic>> stats = {};
    for (var method in totalByMethod.keys) {
      stats[method] = {
        'total': totalByMethod[method]!,
        'count': countByMethod[method]!,
        'percentage': totalRevenue > 0 ? (totalByMethod[method]! / totalRevenue * 100) : 0,
      };
    }
    return stats;
  }

  List<Map<String, dynamic>> _computeCashierStats(
    List<Map<String, dynamic>> data,
  ) {
    Map<String, Map<String, dynamic>> cashierMap = {};
    for (var entry in data) {
      final sale = entry['sale'] as Sale;
      final cashier = entry['cashier_display_name'] ??
          entry['cashier_email'] ??
          'Unknown';
      final items = entry['items'] as List<Map<String, dynamic>>;
      final itemCount = items.fold(0, (sum, i) => sum + (i['quantity'] as int));
      if (!cashierMap.containsKey(cashier)) {
        cashierMap[cashier] = {
          'revenue': 0.0,
          'orders': 0,
          'items': 0,
        };
      }
      cashierMap[cashier]!['revenue'] =
          (cashierMap[cashier]!['revenue'] as double) + sale.total;
      cashierMap[cashier]!['orders'] =
          (cashierMap[cashier]!['orders'] as int) + 1;
      cashierMap[cashier]!['items'] =
          (cashierMap[cashier]!['items'] as int) + itemCount;
    }
    final list = cashierMap.entries.map((e) {
      final rev = e.value['revenue'] as double;
      final orders = e.value['orders'] as int;
      final items = e.value['items'] as int;
      return {
        'name': e.key,
        'revenue': rev,
        'orders': orders,
        'avgOrder': orders > 0 ? rev / orders : 0.0,
        'items': items,
      };
    }).toList();
    list.sort((a, b) => (b['revenue'] as double).compareTo(a['revenue'] as double));
    return list;
  }

  // ─── UI Builders ─────────────────────────────────────────────────────

  Widget _buildDateRangeChip() {
    final from = filters['fromDate'] as DateTime?;
    final to = filters['toDate'] as DateTime?;
    if (from == null || to == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(PhosphorIcons.calendar, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            '${DateFormat('MMM dd').format(from)} - ${DateFormat('MMM dd').format(to)}',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartSection(Map<String, List<FlSpot>> chartData, bool isSmall, bool isMedium) {
    final chartHeight = isSmall ? 150.0 : 180.0;
    final crossAxisCount = isSmall ? 1 : (isMedium ? 2 : 3);

    return Card(
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(isSmall ? 12 : 20),
        side: BorderSide(
          color: AppColors.border.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.06),
      child: Padding(
        padding: EdgeInsets.all(isSmall ? 12 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  PhosphorIcons.chartLine,
                  size: isSmall ? 16 : 20,
                  color: const Color(0xFF152A47),
                ),
                const SizedBox(width: 8),
                Text(
                  'Sales Trends',
                  style: AppTypography.headlineSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF152A47),
                    fontSize: isSmall ? 14 : 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _ResponsiveGrid(
              crossAxisCount: crossAxisCount,
              spacing: 12,
              runSpacing: 12,
              children: [
                _buildSingleChart('Revenue', chartData['revenue']!, AppColors.primaryLight, chartHeight, isSmall),
                _buildSingleChart('Orders', chartData['orders']!, AppColors.success, chartHeight, isSmall),
                _buildSingleChart('Items Sold', chartData['items']!, AppColors.info, chartHeight, isSmall),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSingleChart(String title, List<FlSpot> spots, Color color, double height, bool isSmall) {
    if (spots.isEmpty) {
      return Container(
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            'No data',
            style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
          ),
        ),
      );
    }

    final maxY = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b) * 1.2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.labelMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            fontSize: isSmall ? 10 : 12,
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: height,
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: maxY / 5,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: AppColors.border.withValues(alpha: 0.3),
                  strokeWidth: 1,
                  dashArray: const [4, 4],
                ),
              ),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index >= 0 && index < spots.length) {
                        final date = DateTime.fromMillisecondsSinceEpoch(
                          spots[index].x.toInt() * 86400000,
                        );
                        return Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Text(
                            DateFormat('dd').format(date),
                            style: AppTypography.caption.copyWith(
                              fontSize: 8,
                              color: AppColors.textMuted,
                            ),
                          ),
                        );
                      }
                      return const Text('');
                    },
                    interval: spots.length > 10 ? spots.length / 10 : 1,
                  ),
                ),
                leftTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: color,
                  barWidth: 2.5,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    color: color.withValues(alpha: 0.15),
                  ),
                ),
              ],
              minX: 0,
              maxX: (spots.length - 1).toDouble(),
              minY: 0,
              maxY: maxY,
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  tooltipRoundedRadius: 8,
                  tooltipBorder: BorderSide(
                    color: AppColors.border.withValues(alpha: 0.5),
                    width: 1,
                  ),
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((spot) {
                      return LineTooltipItem(
                        '₱${spot.y.toStringAsFixed(2)}',
                        AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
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
      ],
    );
  }

  Widget _buildTopSection(
    List<Map<String, dynamic>> topProducts,
    List<Map<String, dynamic>> topVariants,
    bool isSmall,
  ) {
    return Card(
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(isSmall ? 12 : 20),
        side: BorderSide(
          color: AppColors.border.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.06),
      child: Padding(
        padding: EdgeInsets.all(isSmall ? 12 : 16),
        child: isSmall
            ? Column(
                children: [
                  _buildTopList('Top Products', topProducts, 'product', isSmall),
                  const SizedBox(height: AppDimensions.lg),
                  _buildTopList('Top Variants', topVariants, 'variant', isSmall),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _buildTopList('Top Products', topProducts, 'product', isSmall)),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(child: _buildTopList('Top Variants', topVariants, 'variant', isSmall)),
                ],
              ),
      ),
    );
  }

  Widget _buildTopList(String title, List<Map<String, dynamic>> items, String type, bool isSmall) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.headlineSmall.copyWith(
            fontWeight: FontWeight.w600,
            color: const Color(0xFF152A47),
            fontSize: isSmall ? 14 : 16,
          ),
        ),
        const SizedBox(height: 8),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'No data available',
              style: AppTypography.bodyMedium.copyWith(color: AppColors.textMuted),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length.clamp(0, 10),
            separatorBuilder: (_, __) => Divider(
              height: 1,
              color: AppColors.border.withValues(alpha: 0.3),
            ),
            itemBuilder: (context, index) {
              final item = items[index];
              final name = type == 'product' ? item['name'] : item['variant'];
              final product = type == 'variant' ? item['product'] : null;
              final qty = item['quantity'];
              final revenue = item['revenue'];

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: AppTypography.bodyMedium.copyWith(
                              fontWeight: FontWeight.w500,
                              fontSize: isSmall ? 12 : 13,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (product != null)
                            Text(
                              product,
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: isSmall ? 9 : 10,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 1,
                      child: Text(
                        '×$qty',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: isSmall ? 12 : 13,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Expanded(
                      flex: 1,
                      child: Text(
                        '₱${revenue.toStringAsFixed(2)}',
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                          fontSize: isSmall ? 12 : 13,
                        ),
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildBottomSection(
    Map<String, Map<String, dynamic>> paymentStats,
    List<Map<String, dynamic>> cashierStats,
    bool isSmall,
  ) {
    return isSmall
        ? Column(
            children: [
              _buildPaymentMethods(paymentStats, isSmall),
              const SizedBox(height: AppDimensions.md),
              _buildCashierPerformance(cashierStats, isSmall),
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildPaymentMethods(paymentStats, isSmall)),
              const SizedBox(width: AppDimensions.md),
              Expanded(child: _buildCashierPerformance(cashierStats, isSmall)),
            ],
          );
  }

  Widget _buildPaymentMethods(Map<String, Map<String, dynamic>> stats, bool isSmall) {
    final sortedKeys = stats.keys.toList()
      ..sort((a, b) => stats[b]!['total'].compareTo(stats[a]!['total']));

    return Card(
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(isSmall ? 12 : 20),
        side: BorderSide(
          color: AppColors.border.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.06),
      child: Padding(
        padding: EdgeInsets.all(isSmall ? 12 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  PhosphorIcons.creditCard,
                  size: isSmall ? 16 : 20,
                  color: const Color(0xFF152A47),
                ),
                const SizedBox(width: 8),
                Text(
                  'Payment Methods',
                  style: AppTypography.headlineSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF152A47),
                    fontSize: isSmall ? 14 : 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (stats.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'No payments recorded',
                    style: AppTypography.bodyMedium.copyWith(color: AppColors.textMuted),
                  ),
                ),
              )
            else
              ...sortedKeys.map((method) {
                final data = stats[method]!;
                final percentage = data['percentage'] as double;
                final color = _getPaymentColor(method);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          SizedBox(
                            width: 70,
                            child: Text(
                              method.toUpperCase(),
                              style: AppTypography.bodyMedium.copyWith(
                                fontWeight: FontWeight.w500,
                                fontSize: isSmall ? 12 : 13,
                              ),
                            ),
                          ),
                          Expanded(
                            child: LinearProgressIndicator(
                              value: percentage / 100,
                              backgroundColor: AppColors.borderLight,
                              color: color,
                              minHeight: 6,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${percentage.toStringAsFixed(1)}%',
                            style: AppTypography.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                              color: color,
                              fontSize: isSmall ? 12 : 13,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '₱${data['total'].toStringAsFixed(2)}',
                            style: AppTypography.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                              fontSize: isSmall ? 12 : 13,
                            ),
                          ),
                        ],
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

  Color _getPaymentColor(String method) {
    switch (method.toLowerCase()) {
      case 'cash':
        return AppColors.success;
      case 'card':
        return AppColors.primary;
      case 'gcash':
        return AppColors.info;
      default:
        return AppColors.secondary;
    }
  }

  Widget _buildCashierPerformance(List<Map<String, dynamic>> cashierStats, bool isSmall) {
    return Card(
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(isSmall ? 12 : 20),
        side: BorderSide(
          color: AppColors.border.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.06),
      child: Padding(
        padding: EdgeInsets.all(isSmall ? 12 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  PhosphorIcons.user,
                  size: isSmall ? 16 : 20,
                  color: const Color(0xFF152A47),
                ),
                const SizedBox(width: 8),
                Text(
                  'Cashier Performance',
                  style: AppTypography.headlineSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF152A47),
                    fontSize: isSmall ? 14 : 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (cashierStats.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'No cashier data',
                    style: AppTypography.bodyMedium.copyWith(color: AppColors.textMuted),
                  ),
                ),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: isSmall ? 12 : 20,
                  headingTextStyle: AppTypography.labelMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                    fontSize: isSmall ? 10 : 12,
                  ),
                  dataTextStyle: AppTypography.bodyMedium.copyWith(
                    fontSize: isSmall ? 11 : 13,
                  ),
                  border: TableBorder(
                    horizontalInside: BorderSide(
                      color: AppColors.border.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  columns: const [
                    DataColumn(label: Text('Cashier')),
                    DataColumn(label: Text('Revenue'), numeric: true),
                    DataColumn(label: Text('Orders'), numeric: true),
                    DataColumn(label: Text('Avg Order'), numeric: true),
                    DataColumn(label: Text('Items'), numeric: true),
                  ],
                  rows: cashierStats.take(5).map((c) {
                    return DataRow(
                      cells: [
                        DataCell(Text(c['name'])),
                        DataCell(Text('₱${c['revenue'].toStringAsFixed(2)}')),
                        DataCell(Text('${c['orders']}')),
                        DataCell(Text('₱${c['avgOrder'].toStringAsFixed(2)}')),
                        DataCell(Text('${c['items']}')),
                      ],
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Helper Classes ────────────────────────────────────────────────────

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