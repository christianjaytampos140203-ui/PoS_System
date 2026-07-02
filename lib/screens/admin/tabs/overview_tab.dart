import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:intl/intl.dart';

// Theme
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';

// Providers
import '../../../providers/auth_provider.dart';
import '../../../providers/product_provider.dart';
import '../../../providers/category_provider.dart';
import '../../../providers/sales_provider.dart';

// Services & Models
import '../../../services/stock_movement_service.dart';
import '../../../models/stock_movement.dart';

class OverviewTab extends StatefulWidget {
  const OverviewTab({super.key});

  @override
  State<OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<OverviewTab> {
  final StockMovementService _stockService = StockMovementService();
  List<StockMovement> _recentMovements = [];

  @override
  void initState() {
    super.initState();
    _loadRecentMovements();
  }

  Future<void> _loadRecentMovements() async {
    try {
      final movements = await _stockService.fetchStockMovements();
      setState(() {
        _recentMovements = movements.take(5).toList();
      });
    } catch (_) {
      // ignore
    }
  }

  Future<void> _refreshAllData(
    ProductProvider productProvider,
    SalesProvider salesProvider,
    CategoryProvider categoryProvider,
  ) async {
    await Future.wait([
      productProvider.loadProducts(includeArchived: false),
      salesProvider.refreshSales(),
      categoryProvider.loadCategories(),
      _loadRecentMovements(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final productProvider = Provider.of<ProductProvider>(context);
    final salesProvider = Provider.of<SalesProvider>(context);
    final categoryProvider = Provider.of<CategoryProvider>(context);

    if (productProvider.isLoading || salesProvider.isLoading || categoryProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final user = authProvider.user;
    final userEmail = user?.email;
    final displayName = user?.displayName ?? (userEmail != null ? userEmail.split('@').first : 'Admin');

    // ─── Metrics ──────────────────────────────────────────────────────
    final totalProducts = productProvider.products.length;

    // ─── CORRECTED: Compute low stock & out of stock using same logic as Products tab ──
    final activeProducts = productProvider.products.where((p) => !p.isArchived).toList();
    int lowStockCount = 0;
    int outOfStockCount = 0;
    for (final product in activeProducts) {
      final totalStock = product.totalStock; // handles variants (sum of variant stocks)
      if (totalStock <= 0) {
        outOfStockCount++;
      } else if (totalStock <= product.reorderLevel) {
        lowStockCount++;
      }
    }

    final inventoryHealth = totalProducts > 0
        ? ((totalProducts - lowStockCount - outOfStockCount) / totalProducts * 100).toInt()
        : 100;

    final todaySales = salesProvider.todaySales;
    final totalRevenue = salesProvider.totalRevenue;
    final salesData = salesProvider.last7DaysSales;

    // ─── Category distribution ──────────────────────────────────────
    final categoryMap = <String, int>{};
    for (final cat in categoryProvider.categories) {
      final count = productProvider.products.where((p) => p.category == cat.name && !p.isArchived).length;
      if (count > 0) {
        categoryMap[cat.name] = count;
      }
    }
    final uncategorizedCount = productProvider.products.where((p) => (p.category == null || p.category!.isEmpty) && !p.isArchived).length;
    if (uncategorizedCount > 0) {
      categoryMap['Uncategorized'] = uncategorizedCount;
    }

    // ─── Payment method distribution ────────────────────────────────
    final paymentMap = <String, int>{};
    for (final sale in salesProvider.sales) {
      paymentMap[sale.paymentMethod] = (paymentMap[sale.paymentMethod] ?? 0) + 1;
    }

    // ─── Sales by day (last 7 days) ──────────────────────────────────
    final dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final daySales = List.filled(7, 0.0);
    final now = DateTime.now();
    final salesMap = <String, double>{};
    for (final sale in salesProvider.sales) {
      final key = '${sale.createdAt.year}-${sale.createdAt.month}-${sale.createdAt.day}';
      salesMap[key] = (salesMap[key] ?? 0) + sale.total;
    }

    for (int i = 0; i < 7; i++) {
      final day = now.subtract(Duration(days: i));
      final key = '${day.year}-${day.month}-${day.day}';
      final total = salesMap[key] ?? 0.0;
      final dayIndex = ((day.weekday - 1) % 7);
      daySales[dayIndex] = total;
    }

    final categoryColors = const [
      Color(0xFF3B82F6),
      Color(0xFF8B5CF6),
      Color(0xFFF97316),
      Color(0xFF22C55E),
      Color(0xFFEF4444),
      Color(0xFFF59E0B),
      Color(0xFF06B6D4),
      Color(0xFFEC4899),
    ];

    final pieData = categoryMap.entries
        .map((e) => PieChartSectionData(
              value: e.value.toDouble(),
              title: '${e.value}',
              color: categoryColors[categoryMap.keys.toList().indexOf(e.key) % categoryColors.length],
              radius: 40,
              titleStyle: AppTypography.labelSmall.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ))
        .toList();

    final paymentColors = [
      AppColors.success,
      AppColors.info,
      AppColors.warning,
    ];
    final paymentPieData = paymentMap.entries
        .map((e) => PieChartSectionData(
              value: e.value.toDouble(),
              title: '${e.value}',
              color: paymentColors[paymentMap.keys.toList().indexOf(e.key) % paymentColors.length],
              radius: 35,
              titleStyle: AppTypography.labelSmall.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ))
        .toList();

    // ─── Recent events ──────────────────────────────────────────────
    final recentSales = salesProvider.sales.take(3).toList();
    final recentEvents = <Map<String, dynamic>>[];

    for (final sale in recentSales) {
      recentEvents.add({
        'type': 'sale',
        'title': 'Sale #${sale.id.substring(0, 8).toUpperCase()}',
        'subtitle': '₱${sale.total.toStringAsFixed(2)} - ${sale.paymentMethod.toUpperCase()}',
        'time': DateFormat('MMM dd, HH:mm').format(sale.createdAt.toLocal()),
        'icon': PhosphorIcons.receipt,
        'color': AppColors.success,
      });
    }

    for (final movement in _recentMovements.take(2)) {
      final icon = movement.quantityChange > 0 ? PhosphorIcons.plusCircle : PhosphorIcons.minusCircle;
      final color = movement.quantityChange > 0 ? AppColors.success : AppColors.error;
      recentEvents.add({
        'type': 'stock',
        'title': movement.productName,
        'subtitle': '${movement.quantityChange > 0 ? '+' : ''}${movement.quantityChange} units (${movement.movementType})',
        'time': DateFormat('MMM dd, HH:mm').format(movement.createdAt.toLocal()),
        'icon': icon,
        'color': color,
      });
    }

    recentEvents.sort((a, b) => b['time'].compareTo(a['time']));

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 700;
    final padding = isSmallScreen ? AppDimensions.sm : AppDimensions.md;

    return RefreshIndicator(
      onRefresh: () => _refreshAllData(productProvider, salesProvider, categoryProvider),
      color: AppColors.primary,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Header ──────────────────────────────────────────────
            _buildHeader(
              displayName,
              isSmallScreen,
              onRefresh: () => _refreshAllData(productProvider, salesProvider, categoryProvider),
            ),
            const SizedBox(height: AppDimensions.lg),

            // ─── Metric Cards ────────────────────────────────────────
            _buildMetricCards(
              totalProducts,
              lowStockCount,
              outOfStockCount,
              inventoryHealth,
              todaySales,
              totalRevenue,
              isSmallScreen,
            ),
            const SizedBox(height: AppDimensions.lg),

            // ─── Charts Row 1 ────────────────────────────────────────
            isSmallScreen
                ? Column(
                    children: [
                      _buildSalesChart(salesData, isSmallScreen),
                      const SizedBox(height: AppDimensions.md),
                      _buildCategoryPieChart(pieData, categoryMap, isSmallScreen),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: _buildSalesChart(salesData, isSmallScreen),
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Expanded(
                        flex: 1,
                        child: _buildCategoryPieChart(pieData, categoryMap, isSmallScreen),
                      ),
                    ],
                  ),
            const SizedBox(height: AppDimensions.lg),

            // ─── Charts Row 2 ────────────────────────────────────────
            isSmallScreen
                ? Column(
                    children: [
                      _buildSalesByDayBarChart(dayNames, daySales, isSmallScreen),
                      const SizedBox(height: AppDimensions.md),
                      _buildPaymentMethodPieChart(paymentPieData, paymentMap, isSmallScreen),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: _buildSalesByDayBarChart(dayNames, daySales, isSmallScreen),
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Expanded(
                        flex: 1,
                        child: _buildPaymentMethodPieChart(paymentPieData, paymentMap, isSmallScreen),
                      ),
                    ],
                  ),
            const SizedBox(height: AppDimensions.lg),

            // ─── Recent Events ──────────────────────────────────────
            _buildRecentEvents(recentEvents, isSmallScreen),
            const SizedBox(height: AppDimensions.lg),

            // ─── Quick Actions ──────────────────────────────────────
            _buildQuickActions(isSmallScreen),
            const SizedBox(height: AppDimensions.lg),

            // ─── Help Center ────────────────────────────────────────
            _buildHelpCenter(isSmallScreen),
          ],
        ),
      ),
    );
  }

  // ─── Header ──────────────────────────────────────────────────────────
  Widget _buildHeader(String displayName, bool isSmall, {required VoidCallback onRefresh}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            const SizedBox(width: AppDimensions.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back, $displayName!',
                  style: AppTypography.headingMedium.copyWith(
                    fontSize: isSmall ? 16 : 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Here\'s what\'s happening with your store today.',
                  style: AppTypography.bodyMedium.copyWith(
                    fontSize: isSmall ? 12 : 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
        Row(
          children: [
            IconButton(
              icon: Icon(PhosphorIcons.arrowsClockwise, size: isSmall ? 18 : 24),
              onPressed: onRefresh,
              tooltip: 'Refresh data',
            ),
            if (!isSmall)
              const SizedBox(width: AppDimensions.xs),
            if (!isSmall)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.sm,
                  vertical: AppDimensions.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.borderLight,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                ),
                child: Text(
                  'Updated: ${DateFormat('MMM dd, HH:mm').format(DateTime.now())}',
                  style: AppTypography.caption.copyWith(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  // ─── Metric Cards ────────────────────────────────────────────────────
  Widget _buildMetricCards(
    int totalProducts,
    int lowStock,
    int outOfStock,
    int health,
    double todaySales,
    double revenue,
    bool isSmall,
  ) {
    return ResponsiveGrid(
      children: [
        _buildMetricCard(
          title: 'Total Products',
          value: '$totalProducts',
          icon: PhosphorIcons.package,
          gradient: const LinearGradient(
            colors: [AppColors.primary, Color(0xFF1E293B)],
          ),
          isSmall: isSmall,
        ),
        _buildMetricCard(
          title: 'Low Stock',
          value: '$lowStock',
          icon: PhosphorIcons.warning,
          gradient: lowStock > 0
              ? LinearGradient(
                  colors: [AppColors.warning, const Color(0xFFEA580C)],
                )
              : LinearGradient(
                  colors: [AppColors.success, const Color(0xFF16A34A)],
                ),
          isSmall: isSmall,
        ),
        _buildMetricCard(
          title: 'Out of Stock',
          value: '$outOfStock',
          icon: PhosphorIcons.xCircle,
          gradient: outOfStock > 0
              ? LinearGradient(
                  colors: [AppColors.error, const Color(0xFFDC2626)],
                )
              : LinearGradient(
                  colors: [AppColors.success, const Color(0xFF16A34A)],
                ),
          isSmall: isSmall,
        ),
        _buildMetricCard(
          title: 'Inventory Health',
          value: '$health%',
          icon: PhosphorIcons.heart,
          gradient: health > 70
              ? LinearGradient(
                  colors: [AppColors.success, const Color(0xFF16A34A)],
                )
              : health > 40
                  ? LinearGradient(
                      colors: [AppColors.warning, const Color(0xFFEA580C)],
                    )
                  : LinearGradient(
                      colors: [AppColors.error, const Color(0xFFDC2626)],
                    ),
          isSmall: isSmall,
        ),
        _buildMetricCard(
          title: "Today's Sales",
          value: '₱${todaySales.toStringAsFixed(2)}',
          icon: PhosphorIcons.calendarCheck,
          gradient: const LinearGradient(
            colors: [AppColors.info, Color(0xFF2563EB)],
          ),
          isSmall: isSmall,
        ),
        _buildMetricCard(
          title: 'Total Revenue',
          value: '₱${revenue.toStringAsFixed(2)}',
          icon: PhosphorIcons.coin,
          gradient: const LinearGradient(
            colors: [Color(0xFF8B5CF6), Color(0xFF7C3AED)],
          ),
          isSmall: isSmall,
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Gradient gradient,
    required bool isSmall,
  }) {
    return Card(
      elevation: AppDimensions.elevationLow,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        padding: EdgeInsets.symmetric(
          horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
          vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.white.withValues(alpha: 0.8), size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium),
            const SizedBox(height: AppDimensions.sm),
            Text(
              value,
              style: AppTypography.headingMedium.copyWith(
                fontSize: isSmall ? 18 : 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: AppTypography.labelMedium.copyWith(
                fontSize: isSmall ? 11 : 12,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Sales Chart (Line) ─────────────────────────────────────────────
  Widget _buildSalesChart(List<Map<String, dynamic>> salesData, bool isSmall) {
    final spots = salesData.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value['sales'] as double);
    }).toList();

    final maxY = salesData.isNotEmpty
        ? (salesData.map((e) => e['sales'] as double).reduce((a, b) => a > b ? a : b) + 200.0)
        : 500.0;

    return Card(
      elevation: AppDimensions.elevationLow,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.4), width: 1),
      ),
      child: Padding(
        padding: EdgeInsets.all(isSmall ? AppDimensions.sm : AppDimensions.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(PhosphorIcons.chartLine, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  'Sales Overview (Last 7 Days)',
                  style: AppTypography.headingSmall.copyWith(
                    fontSize: isSmall ? 14 : 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),
            SizedBox(
              height: isSmall ? 120 : 150,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: false),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index >= 0 && index < salesData.length) {
                            return Text(
                              salesData[index]['day'],
                              style: AppTypography.caption.copyWith(
                                fontSize: isSmall ? 8 : 9,
                                color: AppColors.textSecondary,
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
                      spots: spots,
                      isCurved: true,
                      color: AppColors.info,
                      barWidth: 2,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppColors.info.withValues(alpha: 0.15),
                      ),
                    ),
                  ],
                  minX: 0,
                  maxX: (salesData.length - 1).toDouble(),
                  minY: 0,
                  maxY: maxY,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Category Pie Chart ────────────────────────────────────────────
  Widget _buildCategoryPieChart(List<PieChartSectionData> pieData, Map<String, int> categoryMap, bool isSmall) {
    return Card(
      elevation: AppDimensions.elevationLow,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.4), width: 1),
      ),
      child: Padding(
        padding: EdgeInsets.all(isSmall ? AppDimensions.sm : AppDimensions.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(PhosphorIcons.folder, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  'Category Distribution',
                  style: AppTypography.headingSmall.copyWith(
                    fontSize: isSmall ? 14 : 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),
            if (pieData.isNotEmpty)
              SizedBox(
                height: isSmall ? 100 : 120,
                child: PieChart(
                  PieChartData(
                    sections: pieData,
                    sectionsSpace: 1,
                    centerSpaceRadius: isSmall ? 10 : 15,
                    startDegreeOffset: -90,
                  ),
                ),
              )
            else
              Center(
                child: Text(
                  'No categories',
                  style: AppTypography.bodyMedium.copyWith(
                    fontSize: isSmall ? 12 : 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            const SizedBox(height: AppDimensions.sm),
            // Legend
            Wrap(
              spacing: 4,
              runSpacing: 2,
              children: categoryMap.keys.map((cat) {
                final index = categoryMap.keys.toList().indexOf(cat);
                final colors = const [
                  Color(0xFF3B82F6),
                  Color(0xFF8B5CF6),
                  Color(0xFFF97316),
                  Color(0xFF22C55E),
                  Color(0xFFEF4444),
                  Color(0xFFF59E0B),
                  Color(0xFF06B6D4),
                  Color(0xFFEC4899),
                ];
                final color = colors[index % colors.length];
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: isSmall ? 6 : 8,
                      height: isSmall ? 6 : 8,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      cat,
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: isSmall ? 9 : 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Sales by Day Bar Chart ────────────────────────────────────────
  Widget _buildSalesByDayBarChart(List<String> dayNames, List<double> daySales, bool isSmall) {
    final maxY = daySales.isNotEmpty
        ? daySales.reduce((a, b) => a > b ? a : b) * 1.2 + 50
        : 300.0;

    final barGroups = dayNames.asMap().entries.map((entry) {
      final index = entry.key;
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: daySales[index],
            color: AppColors.info,
            width: isSmall ? 12 : 16,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
          ),
        ],
      );
    }).toList();

    return Card(
      elevation: AppDimensions.elevationLow,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.4), width: 1),
      ),
      child: Padding(
        padding: EdgeInsets.all(isSmall ? AppDimensions.sm : AppDimensions.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(PhosphorIcons.chartBar, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  'Sales by Day (This Week)',
                  style: AppTypography.headingSmall.copyWith(
                    fontSize: isSmall ? 14 : 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),
            SizedBox(
              height: isSmall ? 120 : 150,
              child: BarChart(
                BarChartData(
                  barGroups: barGroups,
                  gridData: const FlGridData(show: false),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index >= 0 && index < dayNames.length) {
                            return Text(
                              dayNames[index],
                              style: AppTypography.caption.copyWith(
                                fontSize: isSmall ? 8 : 9,
                                color: AppColors.textSecondary,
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
                  minY: 0,
                  maxY: maxY,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Payment Method Pie Chart ──────────────────────────────────────
  Widget _buildPaymentMethodPieChart(List<PieChartSectionData> pieData, Map<String, int> paymentMap, bool isSmall) {
    return Card(
      elevation: AppDimensions.elevationLow,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.4), width: 1),
      ),
      child: Padding(
        padding: EdgeInsets.all(isSmall ? AppDimensions.sm : AppDimensions.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(PhosphorIcons.creditCard, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  'Payment Methods',
                  style: AppTypography.headingSmall.copyWith(
                    fontSize: isSmall ? 14 : 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),
            if (pieData.isNotEmpty)
              SizedBox(
                height: isSmall ? 100 : 120,
                child: PieChart(
                  PieChartData(
                    sections: pieData,
                    sectionsSpace: 1,
                    centerSpaceRadius: isSmall ? 10 : 15,
                    startDegreeOffset: -90,
                  ),
                ),
              )
            else
              Center(
                child: Text(
                  'No sales yet',
                  style: AppTypography.bodyMedium.copyWith(
                    fontSize: isSmall ? 12 : 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            const SizedBox(height: AppDimensions.sm),
            // Legend
            Wrap(
              spacing: 4,
              runSpacing: 2,
              children: paymentMap.keys.map((method) {
                final index = paymentMap.keys.toList().indexOf(method);
                final colors = [
                  AppColors.success,
                  AppColors.info,
                  AppColors.warning,
                ];
                final color = colors[index % colors.length];
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: isSmall ? 6 : 8,
                      height: isSmall ? 6 : 8,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      method.toUpperCase(),
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: isSmall ? 9 : 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Recent Events ──────────────────────────────────────────────────
  Widget _buildRecentEvents(List<Map<String, dynamic>> events, bool isSmall) {
    return Card(
      elevation: AppDimensions.elevationLow,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.4), width: 1),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
          vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(PhosphorIcons.clock, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium),
                const SizedBox(width: AppDimensions.xs),
                Text(
                  'Recent Activity',
                  style: AppTypography.headingSmall.copyWith(
                    fontSize: isSmall ? 14 : 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    // Navigate to Sales or Stock tab
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'View All',
                    style: AppTypography.labelMedium.copyWith(
                      fontSize: isSmall ? 11 : 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.info,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),
            if (events.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppDimensions.md),
                  child: Text(
                    'No recent activity',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              )
            else
              ...events.map((event) {
                return Padding(
                  padding: EdgeInsets.only(bottom: isSmall ? AppDimensions.xs : AppDimensions.sm),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: event['color'].withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          event['icon'],
                          size: isSmall ? 14 : 16,
                          color: event['color'],
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event['title'],
                              style: AppTypography.bodyMedium.copyWith(
                                fontSize: isSmall ? 12 : 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              event['subtitle'],
                              style: AppTypography.bodySmall.copyWith(
                                fontSize: isSmall ? 11 : 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        event['time'],
                        style: AppTypography.caption.copyWith(
                          fontSize: isSmall ? 10 : 11,
                          color: AppColors.textMuted,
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

  // ─── Quick Actions ──────────────────────────────────────────────────
  Widget _buildQuickActions(bool isSmall) {
    return Card(
      elevation: AppDimensions.elevationLow,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.4), width: 1),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
          vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quick Actions',
              style: AppTypography.headingSmall.copyWith(
                fontSize: isSmall ? 14 : 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            Wrap(
              spacing: AppDimensions.md,
              runSpacing: AppDimensions.sm,
              children: [
                _buildActionButton(
                  icon: PhosphorIcons.plus,
                  label: 'Add Product',
                  onTap: () {
                    // Open ProductFormDialog
                  },
                  color: AppColors.primary,
                  isSmall: isSmall,
                ),
                _buildActionButton(
                  icon: PhosphorIcons.receipt,
                  label: 'View Sales',
                  onTap: () {
                    // Navigate to Sales tab
                  },
                  color: AppColors.info,
                  isSmall: isSmall,
                ),
                _buildActionButton(
                  icon: PhosphorIcons.truck,
                  label: 'Restock',
                  onTap: () {
                    // Navigate to Stock tab
                  },
                  color: AppColors.success,
                  isSmall: isSmall,
                ),
                _buildActionButton(
                  icon: PhosphorIcons.users,
                  label: 'Manage Users',
                  onTap: () {
                    // Navigate to Users tab
                  },
                  color: const Color(0xFF8B5CF6),
                  isSmall: isSmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Color color,
    required bool isSmall,
  }) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: isSmall ? 16 : 18),
      label: Text(
        label,
        style: AppTypography.labelMedium.copyWith(
          fontSize: isSmall ? 12 : 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: EdgeInsets.symmetric(
          horizontal: isSmall ? AppDimensions.md : AppDimensions.lg,
          vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        ),
      ),
    );
  }

  // ─── Help Center ────────────────────────────────────────────────────
  Widget _buildHelpCenter(bool isSmall) {
    return Card(
      elevation: AppDimensions.elevationLow,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.4), width: 1),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
          vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
        ),
        child: Row(
          children: [
            Icon(PhosphorIcons.question, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium),
            const SizedBox(width: AppDimensions.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Need Help?',
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: isSmall ? 13 : 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    'Check our documentation or contact support.',
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: isSmall ? 11 : 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () {},
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Visit',
                style: AppTypography.labelMedium.copyWith(
                  fontSize: isSmall ? 12 : 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.info,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Responsive Grid ──────────────────────────────────────────────
class ResponsiveGrid extends StatelessWidget {
  final List<Widget> children;
  const ResponsiveGrid({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    int crossAxisCount = 4;
    if (screenWidth < 1200) crossAxisCount = 4;
    if (screenWidth < 1000) crossAxisCount = 3;
    if (screenWidth < 700) crossAxisCount = 2;
    if (screenWidth < 450) crossAxisCount = 1;

    return LayoutBuilder(
      builder: (context, constraints) {
        return Wrap(
          spacing: AppDimensions.md,
          runSpacing: AppDimensions.md,
          children: children.map((child) {
            final width = (constraints.maxWidth - (crossAxisCount - 1) * AppDimensions.md) / crossAxisCount;
            return SizedBox(
              width: width,
              child: child,
            );
          }).toList(),
        );
      },
    );
  }
}