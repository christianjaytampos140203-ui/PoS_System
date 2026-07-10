// lib/screens/admin/tabs/overview_tab.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart' hide ShimmerEffect;
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:intl/intl.dart';
import 'package:skeletonizer/skeletonizer.dart';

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
  bool _isInitialized = false;

  // ─── Chart color palette ──────────────────────────────────────────
  static const List<Color> _categoryColors = [
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
    Color(0xFFF97316),
    Color(0xFF22C55E),
    Color(0xFFEF4444),
    Color(0xFFF59E0B),
    Color(0xFF06B6D4),
    Color(0xFFEC4899),
  ];

  static const List<Color> _paymentColors = [
    AppColors.success,
    AppColors.info,
    AppColors.warning,
  ];

  @override
  void initState() {
    super.initState();
    if (!_isInitialized) {
      _isInitialized = true;
      _loadRecentMovements();
    }
  }

  Future<void> _loadRecentMovements() async {
    try {
      final movements = await _stockService.fetchStockMovements();
      if (mounted) {
        setState(() {
          _recentMovements = movements.take(5).toList();
        });
      }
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
      productProvider.loadProducts(includeArchived: false, forceRefresh: true),
      salesProvider.refreshSales(),
      categoryProvider.loadCategories(forceRefresh: true),
      _loadRecentMovements(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final productProvider = Provider.of<ProductProvider>(context);
    final salesProvider = Provider.of<SalesProvider>(context);
    final categoryProvider = Provider.of<CategoryProvider>(context);

    final isLoading = productProvider.isLoading ||
        salesProvider.isLoading ||
        categoryProvider.isLoading;

    final user = authProvider.user;
    final userEmail = user?.email;
    final displayName = user?.displayName ?? (userEmail != null ? userEmail.split('@').first : 'Admin');

    // ─── Metrics ──────────────────────────────────────────────────────
    final totalProducts = productProvider.products.length;

    final activeProducts = productProvider.products.where((p) => !p.isArchived).toList();
    int lowStockCount = 0;
    int outOfStockCount = 0;
    for (final product in activeProducts) {
      final totalStock = product.totalStock;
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

    final pieData = categoryMap.entries
        .map((e) => PieChartSectionData(
              value: e.value.toDouble(),
              title: '${e.value}',
              color: _categoryColors[categoryMap.keys.toList().indexOf(e.key) % _categoryColors.length],
              radius: 40,
              titleStyle: AppTypography.labelSmall.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ))
        .toList();

    final paymentPieData = paymentMap.entries
        .map((e) => PieChartSectionData(
              value: e.value.toDouble(),
              title: '${e.value}',
              color: _paymentColors[paymentMap.keys.toList().indexOf(e.key) % _paymentColors.length],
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
    final padding = AppDimensions.responsivePadding(context);

    return RefreshIndicator(
      onRefresh: () => _refreshAllData(productProvider, salesProvider, categoryProvider),
      color: AppColors.primary,
      child: SingleChildScrollView(
        padding: padding,
        child: Skeletonizer(
          enabled: isLoading,
          ignoreContainers: true,
          effect: ShimmerEffect(
            baseColor: AppColors.surfaceVariant,
            highlightColor: AppColors.surface,
          ),
          child: _buildContent(
            displayName: displayName,
            isSmallScreen: isSmallScreen,
            totalProducts: totalProducts,
            lowStockCount: lowStockCount,
            outOfStockCount: outOfStockCount,
            inventoryHealth: inventoryHealth,
            todaySales: todaySales,
            totalRevenue: totalRevenue,
            salesData: salesData,
            pieData: pieData,
            categoryMap: categoryMap,
            dayNames: dayNames,
            daySales: daySales,
            paymentPieData: paymentPieData,
            paymentMap: paymentMap,
            recentEvents: recentEvents,
            isLoading: isLoading,
            onRefresh: () => _refreshAllData(productProvider, salesProvider, categoryProvider),
          ),
        ),
      ),
    );
  }

  Widget _buildContent({
    required String displayName,
    required bool isSmallScreen,
    required int totalProducts,
    required int lowStockCount,
    required int outOfStockCount,
    required int inventoryHealth,
    required double todaySales,
    required double totalRevenue,
    required List<Map<String, dynamic>> salesData,
    required List<PieChartSectionData> pieData,
    required Map<String, int> categoryMap,
    required List<String> dayNames,
    required List<double> daySales,
    required List<PieChartSectionData> paymentPieData,
    required Map<String, int> paymentMap,
    required List<Map<String, dynamic>> recentEvents,
    required bool isLoading,
    required VoidCallback onRefresh,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ─── Header ──────────────────────────────────────────────
        _buildHeader(
          displayName,
          isSmallScreen,
          onRefresh: onRefresh,
        ).animate().fadeIn(duration: 400.ms).slideY(
          begin: 0.05,
          end: 0,
          curve: Curves.easeOutCubic,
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
          isLoading,
        ),
        const SizedBox(height: AppDimensions.lg),

        // ─── Charts Row 1 ────────────────────────────────────────
        _buildChartsRow1(
          salesData,
          pieData,
          categoryMap,
          isSmallScreen,
          isLoading,
        ),
        const SizedBox(height: AppDimensions.lg),

        // ─── Charts Row 2 ────────────────────────────────────────
        _buildChartsRow2(
          dayNames,
          daySales,
          paymentPieData,
          paymentMap,
          isSmallScreen,
          isLoading,
        ),
        const SizedBox(height: AppDimensions.lg),

        // ─── Recent Events ──────────────────────────────────────
        _buildRecentEvents(
          recentEvents,
          isSmallScreen,
          isLoading,
        ),
        const SizedBox(height: AppDimensions.lg),

        // ─── Quick Actions ──────────────────────────────────────
        _buildQuickActions(isSmallScreen),
        const SizedBox(height: AppDimensions.lg),
      ],
    );
  }

  // ─── Header ──────────────────────────────────────────────────────────
  Widget _buildHeader(String displayName, bool isSmall, {required VoidCallback onRefresh}) {
    return Container(
      padding: EdgeInsets.all(isSmall ? AppDimensions.md : AppDimensions.lg),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back, $displayName!',
                  style: (isSmall ? AppTypography.headlineSmall : AppTypography.headingMedium).copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Here's what's happening with your store today.",
                  style: AppTypography.bodyMedium.copyWith(
                    fontSize: isSmall ? 12 : 14,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(PhosphorIcons.arrowsClockwise, color: Colors.white),
                onPressed: onRefresh,
                tooltip: 'Refresh data',
              ),
              if (!isSmall)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.sm,
                    vertical: AppDimensions.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                  ),
                  child: Text(
                    'Updated: ${DateFormat('MMM dd, HH:mm').format(DateTime.now())}',
                    style: AppTypography.caption.copyWith(
                      fontSize: 10,
                      color: Colors.white70,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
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
    bool isLoading,
  ) {
    final metrics = [
      _MetricItem(
        title: 'Total Products',
        value: '$totalProducts',
        icon: PhosphorIcons.package,
        color: AppColors.primary,
      ),
      _MetricItem(
        title: 'Low Stock',
        value: '$lowStock',
        icon: PhosphorIcons.warning,
        color: lowStock > 0 ? AppColors.warning : AppColors.success,
      ),
      _MetricItem(
        title: 'Out of Stock',
        value: '$outOfStock',
        icon: PhosphorIcons.xCircle,
        color: outOfStock > 0 ? AppColors.error : AppColors.success,
      ),
      _MetricItem(
        title: 'Inventory Health',
        value: '$health%',
        icon: PhosphorIcons.heart,
        color: health > 70
            ? AppColors.success
            : health > 40
                ? AppColors.warning
                : AppColors.error,
      ),
      _MetricItem(
        title: "Today's Sales",
        value: '₱${todaySales.toStringAsFixed(2)}',
        icon: PhosphorIcons.calendarCheck,
        color: AppColors.info,
      ),
      _MetricItem(
        title: 'Total Revenue',
        value: '₱${revenue.toStringAsFixed(2)}',
        icon: PhosphorIcons.coin,
        color: AppColors.primaryLight,
      ),
    ];

    return _ResponsiveGrid(
      crossAxisCount: isSmall ? 2 : 4,
      spacing: AppDimensions.md,
      runSpacing: AppDimensions.md,
      children: metrics.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value;
        return _buildMetricCard(item, isSmall).animate(
          delay: (50 * index).ms,
        ).fadeIn(
          duration: 400.ms,
          curve: Curves.easeOutCubic,
        ).slideY(
          begin: 0.1,
          end: 0,
          curve: Curves.easeOutCubic,
        );
      }).toList(),
    );
  }

  Widget _buildMetricCard(_MetricItem item, bool isSmall) {
    return Card(
      elevation: 0,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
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
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: item.color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    item.icon,
                    size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                    color: item.color,
                  ),
                ),
                const Spacer(),
                if (item.title == 'Inventory Health')
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: item.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Good',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: item.color,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.value,
              style: (isSmall ? AppTypography.displaySmall : AppTypography.headingMedium).copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                fontSize: isSmall ? 20 : 24,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              item.title,
              style: AppTypography.labelMedium.copyWith(
                fontSize: isSmall ? 11 : 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Charts Row 1 ──────────────────────────────────────────────────
  Widget _buildChartsRow1(
    List<Map<String, dynamic>> salesData,
    List<PieChartSectionData> pieData,
    Map<String, int> categoryMap,
    bool isSmall,
    bool isLoading,
  ) {
    if (isSmall) {
      return Column(
        children: [
          _buildSalesChart(salesData, isSmall, isLoading)
              .animate(delay: 200.ms)
              .fadeIn(duration: 400.ms)
              .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
          const SizedBox(height: AppDimensions.md),
          _buildCategoryPieChart(pieData, categoryMap, isSmall, isLoading)
              .animate(delay: 250.ms)
              .fadeIn(duration: 400.ms)
              .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
        ],
      );
    } else {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: _buildSalesChart(salesData, isSmall, isLoading)
                .animate(delay: 200.ms)
                .fadeIn(duration: 400.ms)
                .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
          ),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            flex: 1,
            child: _buildCategoryPieChart(pieData, categoryMap, isSmall, isLoading)
                .animate(delay: 250.ms)
                .fadeIn(duration: 400.ms)
                .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
          ),
        ],
      );
    }
  }

  // ─── Charts Row 2 ──────────────────────────────────────────────────
  Widget _buildChartsRow2(
    List<String> dayNames,
    List<double> daySales,
    List<PieChartSectionData> paymentPieData,
    Map<String, int> paymentMap,
    bool isSmall,
    bool isLoading,
  ) {
    if (isSmall) {
      return Column(
        children: [
          _buildSalesByDayBarChart(dayNames, daySales, isSmall, isLoading)
              .animate(delay: 300.ms)
              .fadeIn(duration: 400.ms)
              .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
          const SizedBox(height: AppDimensions.md),
          _buildPaymentMethodPieChart(paymentPieData, paymentMap, isSmall, isLoading)
              .animate(delay: 350.ms)
              .fadeIn(duration: 400.ms)
              .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
        ],
      );
    } else {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: _buildSalesByDayBarChart(dayNames, daySales, isSmall, isLoading)
                .animate(delay: 300.ms)
                .fadeIn(duration: 400.ms)
                .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
          ),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            flex: 1,
            child: _buildPaymentMethodPieChart(paymentPieData, paymentMap, isSmall, isLoading)
                .animate(delay: 350.ms)
                .fadeIn(duration: 400.ms)
                .slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
          ),
        ],
      );
    }
  }

  // ─── Sales Chart (Line) ─────────────────────────────────────────────
  Widget _buildSalesChart(List<Map<String, dynamic>> salesData, bool isSmall, bool isLoading) {
    if (isLoading) {
      return _buildPlaceholderChartCard(
        title: 'Sales Overview',
        subtitle: 'Last 7 days',
        icon: PhosphorIcons.chartLine,
        iconColor: AppColors.info,
        isSmall: isSmall,
      );
    }

    final spots = salesData.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value['sales'] as double);
    }).toList();

    final maxY = salesData.isNotEmpty
        ? (salesData.map((e) => e['sales'] as double).reduce((a, b) => a > b ? a : b) + 200.0)
        : 500.0;

    return _ChartCard(
      title: 'Sales Overview',
      subtitle: 'Last 7 days',
      icon: PhosphorIcons.chartLine,
      iconColor: AppColors.info,
      isSmall: isSmall,
      child: SizedBox(
        height: isSmall ? 120 : 150,
        child: LineChart(
          LineChartData(
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: maxY / 4,
              getDrawingHorizontalLine: (value) {
                return FlLine(
                  color: AppColors.border.withValues(alpha: 0.2),
                  strokeWidth: 1,
                );
              },
            ),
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
                          color: AppColors.textMuted,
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
                barWidth: 3,
                dotData: const FlDotData(show: false),
                belowBarData: BarAreaData(
                  show: true,
                  color: AppColors.info.withValues(alpha: 0.1),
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
    );
  }

  // ─── Category Pie Chart ────────────────────────────────────────────
  Widget _buildCategoryPieChart(List<PieChartSectionData> pieData, Map<String, int> categoryMap, bool isSmall, bool isLoading) {
    if (isLoading) {
      return _buildPlaceholderChartCard(
        title: 'Category Distribution',
        subtitle: '${categoryMap.length} categories',
        icon: PhosphorIcons.folder,
        iconColor: AppColors.primary,
        isSmall: isSmall,
      );
    }

    return _ChartCard(
      title: 'Category Distribution',
      subtitle: '${categoryMap.length} categories',
      icon: PhosphorIcons.folder,
      iconColor: AppColors.primary,
      isSmall: isSmall,
      child: Column(
        children: [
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
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppDimensions.sm),
              child: Text(
                'No categories',
                style: AppTypography.bodyMedium.copyWith(
                  fontSize: isSmall ? 12 : 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          const SizedBox(height: AppDimensions.sm),
          Wrap(
            spacing: 4,
            runSpacing: 2,
            children: categoryMap.keys.map((cat) {
              final index = categoryMap.keys.toList().indexOf(cat);
              final color = _categoryColors[index % _categoryColors.length];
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
                    style: AppTypography.caption.copyWith(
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
    );
  }

  // ─── Sales by Day Bar Chart ────────────────────────────────────────
  Widget _buildSalesByDayBarChart(List<String> dayNames, List<double> daySales, bool isSmall, bool isLoading) {
    if (isLoading) {
      return _buildPlaceholderChartCard(
        title: 'Weekly Sales',
        subtitle: 'This week',
        icon: PhosphorIcons.chartBar,
        iconColor: AppColors.info,
        isSmall: isSmall,
      );
    }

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
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      );
    }).toList();

    return _ChartCard(
      title: 'Weekly Sales',
      subtitle: 'This week',
      icon: PhosphorIcons.chartBar,
      iconColor: AppColors.info,
      isSmall: isSmall,
      child: SizedBox(
        height: isSmall ? 120 : 150,
        child: BarChart(
          BarChartData(
            barGroups: barGroups,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: maxY / 4,
              getDrawingHorizontalLine: (value) {
                return FlLine(
                  color: AppColors.border.withValues(alpha: 0.2),
                  strokeWidth: 1,
                );
              },
            ),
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
                          color: AppColors.textMuted,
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
    );
  }

  // ─── Payment Method Pie Chart ──────────────────────────────────────
  Widget _buildPaymentMethodPieChart(List<PieChartSectionData> pieData, Map<String, int> paymentMap, bool isSmall, bool isLoading) {
    if (isLoading) {
      return _buildPlaceholderChartCard(
        title: 'Payment Methods',
        subtitle: '${paymentMap.length} types',
        icon: PhosphorIcons.creditCard,
        iconColor: AppColors.primary,
        isSmall: isSmall,
      );
    }

    return _ChartCard(
      title: 'Payment Methods',
      subtitle: '${paymentMap.length} types',
      icon: PhosphorIcons.creditCard,
      iconColor: AppColors.primary,
      isSmall: isSmall,
      child: Column(
        children: [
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
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppDimensions.sm),
              child: Text(
                'No sales yet',
                style: AppTypography.bodyMedium.copyWith(
                  fontSize: isSmall ? 12 : 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          const SizedBox(height: AppDimensions.sm),
          Wrap(
            spacing: 4,
            runSpacing: 2,
            children: paymentMap.keys.map((method) {
              final index = paymentMap.keys.toList().indexOf(method);
              final color = _paymentColors[index % _paymentColors.length];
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
                    style: AppTypography.caption.copyWith(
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
    );
  }

  // ─── Placeholder Chart Card ────────────────────────────────────────
  Widget _buildPlaceholderChartCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required bool isSmall,
  }) {
    return _ChartCard(
      title: title,
      subtitle: subtitle,
      icon: icon,
      iconColor: iconColor,
      isSmall: isSmall,
      child: Container(
        height: isSmall ? 120 : 150,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        ),
        child: Center(
          child: Text(
            'Loading chart...',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textMuted,
              fontSize: isSmall ? 12 : 14,
            ),
          ),
        ),
      ),
    );
  }

  // ─── Recent Events ──────────────────────────────────────────────────
  Widget _buildRecentEvents(List<Map<String, dynamic>> events, bool isSmall, bool isLoading) {
    return Card(
      elevation: 0,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.3), width: 1),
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
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    PhosphorIcons.clock,
                    size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  'Recent Activity',
                  style: isSmall
                      ? AppTypography.titleSmall.copyWith(fontSize: 14, fontWeight: FontWeight.w600)
                      : AppTypography.headlineSmall,
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    // Navigate to Sales or Stock tab - preserved as no-op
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
            if (events.isEmpty && !isLoading)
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
              ...events.asMap().entries.map((entry) {
                final index = entry.key;
                final event = entry.value;
                return Padding(
                  padding: EdgeInsets.only(bottom: isSmall ? AppDimensions.xs : AppDimensions.sm),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: event['color'].withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          event['icon'],
                          size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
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
                ).animate(
                  delay: (50 * index).ms,
                ).fadeIn(
                  duration: 300.ms,
                  curve: Curves.easeOutCubic,
                ).slideX(
                  begin: 0.05,
                  end: 0,
                  curve: Curves.easeOutCubic,
                );
              }),
          ],
        ),
      ),
    );
  }

  // ─── Quick Actions ──────────────────────────────────────────────────
  Widget _buildQuickActions(bool isSmall) {
    final actions = [
      _ActionItem(
        icon: PhosphorIcons.plus,
        label: 'Add Product',
        color: AppColors.primary,
        onTap: () {
          // Open ProductFormDialog - preserved
        },
      ),
      _ActionItem(
        icon: PhosphorIcons.receipt,
        label: 'View Sales',
        color: AppColors.info,
        onTap: () {
          // Navigate to Sales tab - preserved
        },
      ),
      _ActionItem(
        icon: PhosphorIcons.truck,
        label: 'Restock',
        color: AppColors.success,
        onTap: () {
          // Navigate to Stock tab - preserved
        },
      ),
      _ActionItem(
        icon: PhosphorIcons.users,
        label: 'Manage Users',
        color: AppColors.primaryLight,
        onTap: () {
          // Navigate to Users tab - preserved
        },
      ),
    ];

    return Card(
      elevation: 0,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.3), width: 1),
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
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    PhosphorIcons.lightning,
                    size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  'Quick Actions',
                  style: isSmall
                      ? AppTypography.titleSmall.copyWith(fontSize: 14, fontWeight: FontWeight.w600)
                      : AppTypography.headlineSmall,
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),
            Wrap(
              spacing: AppDimensions.md,
              runSpacing: AppDimensions.sm,
              children: actions.asMap().entries.map((entry) {
                final index = entry.key;
                final action = entry.value;
                return _buildActionButton(
                  icon: action.icon,
                  label: action.label,
                  onTap: action.onTap,
                  color: action.color,
                  isSmall: isSmall,
                ).animate(
                  delay: (50 * index).ms,
                ).fadeIn(
                  duration: 350.ms,
                  curve: Curves.easeOutCubic,
                ).scale(
                  begin: const Offset(0.95, 0.95),
                  end: const Offset(1, 1),
                  curve: Curves.easeOutCubic,
                );
              }).toList(),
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
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium, color: color),
      label: Text(
        label,
        style: AppTypography.labelMedium.copyWith(
          fontSize: isSmall ? 12 : 13,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color.withValues(alpha: 0.3), width: 1.5),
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
}

// ─── Helper Models ────────────────────────────────────────────────────
class _MetricItem {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  const _MetricItem({required this.title, required this.value, required this.icon, required this.color});
}

class _ActionItem {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionItem({required this.icon, required this.label, required this.color, required this.onTap});
}

// ─── Responsive Grid ──────────────────────────────────────────────────
class _ResponsiveGrid extends StatelessWidget {
  final int crossAxisCount;
  final double spacing;
  final double runSpacing;
  final List<Widget> children;
  const _ResponsiveGrid({required this.crossAxisCount, required this.spacing, required this.runSpacing, required this.children});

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

// ─── Reusable Chart Card ─────────────────────────────────────────────
class _ChartCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final bool isSmall;
  final Widget child;

  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.isSmall,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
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
                    color: iconColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                    color: iconColor,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: isSmall
                            ? AppTypography.titleSmall.copyWith(fontSize: 14, fontWeight: FontWeight.w600)
                            : AppTypography.headlineSmall,
                      ),
                      Text(
                        subtitle,
                        style: AppTypography.caption.copyWith(
                          fontSize: isSmall ? 10 : 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),
            child,
          ],
        ),
      ),
    );
  }
}