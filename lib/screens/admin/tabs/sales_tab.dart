import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:intl/intl.dart';

// Theme
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';

// Services & Models
import '../../../services/sale_service.dart';
import '../../../models/sale.dart';

class SalesTab extends StatefulWidget {
  const SalesTab({super.key});

  @override
  State<SalesTab> createState() => _SalesTabState();
}

class _SalesTabState extends State<SalesTab> with SingleTickerProviderStateMixin {
  final SaleService _saleService = SaleService();
  List<Map<String, dynamic>> _salesData = [];
  List<Map<String, dynamic>> _filteredData = [];
  bool _loading = true;
  bool _isFiltering = false;
  String? _error;

  DateTime? _fromDate;
  DateTime? _toDate;
  final TextEditingController _searchController = TextEditingController();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    );
    _loadSales();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadSales() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      _salesData = await _saleService.fetchSalesWithDetails();
      _applyFilters();
      _error = null;
      _animationController.forward(from: 0);
    } catch (e) {
      _error = e.toString();
      _salesData = [];
      _filteredData = [];
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyFilters() {
    if (!mounted) return;
    setState(() => _isFiltering = true);
    final query = _searchController.text.toLowerCase();
    _filteredData = _salesData.where((data) {
      final sale = data['sale'] as Sale;
      if (query.isNotEmpty && !sale.id.toLowerCase().contains(query)) return false;
      if (_fromDate != null && sale.createdAt.isBefore(_fromDate!)) return false;
      if (_toDate != null) {
        final endOfDay = _toDate!.add(const Duration(days: 1));
        if (sale.createdAt.isAfter(endOfDay)) return false;
      }
      return true;
    }).toList();
    setState(() => _isFiltering = false);
    _animationController.forward(from: 0);
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _fromDate = null;
      _toDate = null;
    });
    _applyFilters();
  }

  void _showSaleDetails(Map<String, dynamic> data) {
    final sale = data['sale'] as Sale;
    final cashierName = data['cashier_display_name'] ?? data['cashier_email'] ?? 'Unknown';
    final items = data['items'] as List<Map<String, dynamic>>;

    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        child: Container(
          width: 580,
          padding: const EdgeInsets.all(AppDimensions.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(PhosphorIcons.receipt, color: AppColors.primary),
                      const SizedBox(width: AppDimensions.sm),
                      Text(
                        'Order #${sale.id.substring(0, 8).toUpperCase()}',
                        style: AppTypography.headingMedium,
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(PhosphorIcons.x, size: AppDimensions.iconMedium),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.md),
              Wrap(
                spacing: AppDimensions.sm,
                runSpacing: AppDimensions.xs,
                children: [
                  _buildInfoChip('Date', DateFormat('MMM dd, yyyy HH:mm').format(sale.createdAt.toLocal())),
                  _buildInfoChip('Cashier', cashierName),
                  _buildInfoChip('Payment', sale.paymentMethod.toUpperCase()),
                  _buildInfoChip('Total', '₱${sale.total.toStringAsFixed(2)}'),
                  _buildInfoChip('Paid', '₱${(sale.paidAmount ?? 0).toStringAsFixed(2)}'),
                  _buildInfoChip('Change', '₱${(sale.changeAmount ?? 0).toStringAsFixed(2)}'),
                  if (sale.discountAmount != null && sale.discountAmount! > 0)
                    _buildInfoChip('Discount', '-₱${sale.discountAmount!.toStringAsFixed(2)}'),
                  if (sale.taxAmount != null && sale.taxAmount! > 0)
                    _buildInfoChip('Tax', '₱${sale.taxAmount!.toStringAsFixed(2)}'),
                ],
              ),
              const Divider(color: AppColors.border),
              Row(
                children: [
                  Icon(PhosphorIcons.list, color: AppColors.primary, size: AppDimensions.iconSmall),
                  const SizedBox(width: AppDimensions.sm),
                  Text(
                    'Items (${items.length})',
                    style: AppTypography.labelLarge.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.sm),
              Flexible(
                child: SingleChildScrollView(
                  child: Table(
                    columnWidths: const {
                      0: FlexColumnWidth(3),
                      1: FixedColumnWidth(50),
                      2: FixedColumnWidth(80),
                    },
                    children: [
                      TableRow(
                        decoration: BoxDecoration(color: AppColors.borderLight),
                        children: [
                          _tableHeader('Product'),
                          _tableHeader('Qty', align: Alignment.center),
                          _tableHeader('Total', align: Alignment.centerRight),
                        ],
                      ),
                      ...items.map((item) => TableRow(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item['product_name'] ?? 'Unknown', style: AppTypography.bodyMedium),
                                if (item['variant_name'] != null)
                                  Text(
                                    '(${item['variant_name']})',
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 11,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                            child: Text('× ${item['quantity']}', style: AppTypography.bodyMedium),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                            child: Text(
                              '₱${(item['unit_price'] * item['quantity']).toStringAsFixed(2)}',
                              style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w500),
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      )),
                    ],
                  ),
                ),
              ),
              const Divider(color: AppColors.border),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Grand Total', style: AppTypography.headingSmall),
                  Text(
                    '₱${sale.total.toStringAsFixed(2)}',
                    style: AppTypography.headingSmall.copyWith(color: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.md),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.borderLight,
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: AppTypography.labelMedium.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: AppTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tableHeader(String text, {Alignment align = Alignment.centerLeft}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: Align(
        alignment: align,
        child: Text(
          text,
          style: AppTypography.caption.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Map<DateTime, double> _getDailySales() {
    final map = <DateTime, double>{};
    for (final data in _filteredData) {
      final sale = data['sale'] as Sale;
      final day = DateTime(sale.createdAt.year, sale.createdAt.month, sale.createdAt.day);
      map[day] = (map[day] ?? 0) + sale.total;
    }
    return map;
  }

  Map<String, int> _getPaymentMethodBreakdown() {
    final map = <String, int>{};
    for (final data in _filteredData) {
      final sale = data['sale'] as Sale;
      map[sale.paymentMethod] = (map[sale.paymentMethod] ?? 0) + 1;
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 600;
    final padding = isSmall ? AppDimensions.md : AppDimensions.lg;

    final totalSales = _filteredData.length;
    final totalRevenue = _filteredData.fold(0.0, (sum, data) {
      final sale = data['sale'] as Sale;
      return sum + sale.total;
    });
    final averageOrder = totalSales > 0 ? totalRevenue / totalSales : 0.0;
    final totalItems = _filteredData.fold(0, (sum, data) {
      final items = data['items'] as List<Map<String, dynamic>>;
      return sum + items.fold(0, (s, item) => s + (item['quantity'] as int));
    });

    final dailySales = _getDailySales();
    final sortedDays = dailySales.keys.toList()..sort();
    final maxDaily = dailySales.values.isEmpty ? 100.0 : dailySales.values.reduce((a, b) => a > b ? a : b);

    final paymentBreakdown = _getPaymentMethodBreakdown();
    final paymentColors = [
      AppColors.success,
      AppColors.info,
      AppColors.warning,
      AppColors.primary,
    ];

    return Padding(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    PhosphorIcons.receipt,
                    size: isSmall ? AppDimensions.iconMedium : AppDimensions.iconLarge,
                    color: AppColors.textPrimary.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Text(
                    'Sales History',
                    style: AppTypography.headingLarge.copyWith(
                      fontSize: isSmall ? 18 : 24,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: Icon(
                  PhosphorIcons.arrowsClockwise,
                  size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                ),
                onPressed: _loadSales,
                tooltip: 'Refresh',
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.xs),

          FadeTransition(
            opacity: _fadeAnimation,
            child: Wrap(
              spacing: AppDimensions.sm,
              runSpacing: AppDimensions.xs,
              children: [
                _buildAnimatedSummaryCard('Total Orders', '$totalSales', PhosphorIcons.receipt, AppColors.primary, 0, isSmall),
                _buildAnimatedSummaryCard('Revenue', '₱${totalRevenue.toStringAsFixed(2)}', PhosphorIcons.coin, AppColors.info, 1, isSmall),
                _buildAnimatedSummaryCard('Avg Order', '₱${averageOrder.toStringAsFixed(2)}', PhosphorIcons.trendUp, AppColors.success, 2, isSmall),
                _buildAnimatedSummaryCard('Items Sold', '$totalItems', PhosphorIcons.shoppingCart, AppColors.warning, 3, isSmall),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.xs),

          if (dailySales.isNotEmpty || paymentBreakdown.isNotEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (dailySales.isNotEmpty)
                  Expanded(
                    flex: 2,
                    child: _buildDailySalesChart(dailySales, sortedDays, maxDaily, isSmall),
                  ),
                if (dailySales.isNotEmpty && paymentBreakdown.isNotEmpty)
                  const SizedBox(width: AppDimensions.md),
                if (paymentBreakdown.isNotEmpty)
                  Expanded(
                    flex: 1,
                    child: _buildPaymentMethodChart(paymentBreakdown, paymentColors, isSmall),
                  ),
              ],
            ),
          if (dailySales.isNotEmpty || paymentBreakdown.isNotEmpty)
            const SizedBox(height: AppDimensions.xs),

          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
              vertical: AppDimensions.xs,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              border: Border.all(color: AppColors.border),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 700;
                if (isNarrow) {
                  return Column(
                    children: [
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: AppColors.borderLight,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                        ),
                        child: _buildSearchField(isSmall),
                      ),
                      const SizedBox(height: AppDimensions.xs),
                      Row(
                        children: [
                          Expanded(
                            child: _buildDateRangeButton(isSmall),
                          ),
                          if (_fromDate != null)
                            IconButton(
                              icon: Icon(PhosphorIcons.xCircle, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium),
                              onPressed: _clearFilters,
                              tooltip: 'Clear filters',
                              color: AppColors.textMuted,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                            ),
                        ],
                      ),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.borderLight,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                        ),
                        child: _buildSearchField(isSmall),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.md),
                    _buildDateRangeButton(isSmall),
                    if (_fromDate != null)
                      IconButton(
                        icon: Icon(PhosphorIcons.xCircle, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium),
                        onPressed: _clearFilters,
                        tooltip: 'Clear filters',
                        color: AppColors.textMuted,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: AppDimensions.xs),

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(PhosphorIcons.warning, size: 48, color: AppColors.error),
                            const SizedBox(height: AppDimensions.sm),
                            Text(
                              'Failed to load sales: $_error',
                              style: AppTypography.bodyMedium.copyWith(color: AppColors.error),
                            ),
                            const SizedBox(height: AppDimensions.md),
                            ElevatedButton(
                              onPressed: _loadSales,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _filteredData.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  PhosphorIcons.receipt,
                                  size: 80,
                                  color: AppColors.textMuted.withValues(alpha: 0.3),
                                ),
                                const SizedBox(height: AppDimensions.md),
                                Text(
                                  _searchController.text.isNotEmpty || _fromDate != null
                                      ? 'No sales match your filters.'
                                      : 'No sales recorded yet.',
                                  style: AppTypography.headingSmall.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: AppDimensions.sm),
                                if (_searchController.text.isEmpty && _fromDate == null)
                                  Text(
                                    'Sales will appear here once orders are placed.',
                                    style: AppTypography.bodyMedium,
                                  ),
                              ],
                            ),
                          )
                        : Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: AppColors.border, width: 1),
                              borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                              color: AppColors.surface,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                              child: _buildSalesTable(_filteredData, isSmall),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailySalesChart(
    Map<DateTime, double> dailySales,
    List<DateTime> sortedDays,
    double maxDaily,
    bool isSmall,
  ) {
    return Card(
      elevation: AppDimensions.elevationLow,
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
                  'Daily Sales',
                  style: AppTypography.headingSmall.copyWith(fontSize: isSmall ? 13 : 15),
                ),
                const Spacer(),
                Text(
                  '${dailySales.length} days',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                    fontSize: isSmall ? 10 : 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),
            SizedBox(
              height: isSmall ? 60 : 80,
              child: BarChart(
                BarChartData(
                  barGroups: sortedDays.asMap().entries.map((entry) {
                    final index = entry.key;
                    final day = entry.value;
                    final value = dailySales[day]!;
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: value,
                          color: AppColors.info,
                          width: isSmall ? 6 : 10,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
                        ),
                      ],
                    );
                  }).toList(),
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
                          if (index >= 0 && index < sortedDays.length) {
                            final day = sortedDays[index];
                            return Text(
                              '${day.day}/${day.month}',
                              style: AppTypography.caption.copyWith(
                                fontSize: isSmall ? 7 : 9,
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
                  maxY: maxDaily * 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethodChart(
    Map<String, int> paymentBreakdown,
    List<Color> colors,
    bool isSmall,
  ) {
    final total = paymentBreakdown.values.fold(0, (sum, val) => sum + val);

    return Card(
      elevation: AppDimensions.elevationLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.4), width: 1),
      ),
      child: Padding(
        padding: EdgeInsets.all(isSmall ? AppDimensions.sm : AppDimensions.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Payment Methods',
              style: AppTypography.headingSmall.copyWith(fontSize: isSmall ? 13 : 15),
            ),
            const SizedBox(height: AppDimensions.sm),
            SizedBox(
              height: isSmall ? 60 : 80,
              child: PieChart(
                PieChartData(
                  sections: paymentBreakdown.entries.map((entry) {
                    final index = paymentBreakdown.keys.toList().indexOf(entry.key);
                    return PieChartSectionData(
                      value: entry.value.toDouble(),
                      title: '${entry.value}',
                      color: colors[index % colors.length],
                      radius: 30,
                      titleStyle: AppTypography.labelSmall.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    );
                  }).toList(),
                  sectionsSpace: 1,
                  centerSpaceRadius: 15,
                  startDegreeOffset: -90,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 2,
              children: paymentBreakdown.keys.map((method) {
                final index = paymentBreakdown.keys.toList().indexOf(method);
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: colors[index % colors.length],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '$method (${((paymentBreakdown[method]! / total) * 100).toInt()}%)',
                      style: AppTypography.caption.copyWith(
                        fontSize: isSmall ? 8 : 10,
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

  Widget _buildSearchField(bool isSmall) {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: isSmall ? 'Search Order ID...' : 'Search by Order ID...',
        prefixIcon: Icon(
          PhosphorIcons.magnifyingGlass,
          size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
          color: AppColors.textSecondary,
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: Icon(PhosphorIcons.x, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium),
                onPressed: () {
                  _searchController.clear();
                  _applyFilters();
                },
                splashRadius: 20,
              )
            : null,
        border: InputBorder.none,
        contentPadding: EdgeInsets.symmetric(
          horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
          vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
        ),
        hintStyle: AppTypography.bodyMedium.copyWith(
          fontSize: isSmall ? 12 : 14,
        ),
      ),
      onChanged: (_) => _applyFilters(),
    );
  }

  Widget _buildDateRangeButton(bool isSmall) {
    return OutlinedButton.icon(
      onPressed: () async {
        final from = await showDatePicker(
          context: context,
          initialDate: _fromDate ?? DateTime.now().subtract(const Duration(days: 30)),
          firstDate: DateTime(2020),
          lastDate: DateTime.now(),
        );
        if (from != null) {
          final to = await showDatePicker(
            context: context,
            initialDate: _toDate ?? from,
            firstDate: from,
            lastDate: DateTime.now(),
          );
          setState(() {
            _fromDate = from;
            _toDate = to ?? from;
          });
          _applyFilters();
        }
      },
      icon: Icon(
        PhosphorIcons.calendar,
        size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
      ),
      label: Text(
        (_fromDate != null && _toDate != null)
            ? '${_fromDate!.day}/${_fromDate!.month} - ${_toDate!.day}/${_toDate!.month}'
            : 'Select Date Range',
        style: AppTypography.labelMedium.copyWith(
          fontSize: isSmall ? 11 : 13,
        ),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        padding: EdgeInsets.symmetric(
          horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
          vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          side: BorderSide(color: AppColors.border),
        ),
      ),
    );
  }

  // ─── TABLE WITH FIXED COLUMN WIDTHS & ALIGNMENT ───────────────────
  Widget _buildSalesTable(List<Map<String, dynamic>> sales, bool isSmall) {
    final fontSize = isSmall ? 11.0 : 13.0;
    final headerFontSize = isSmall ? 11.0 : 13.0;
    final minTableWidth = 1000.0; // ✅ wider to avoid clipping

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: minTableWidth,
              child: Table(
                columnWidths: {
                  0: const FlexColumnWidth(1.0),
                  1: const FlexColumnWidth(1.8),
                  2: const FlexColumnWidth(1.6), // ✅ wider for display name
                  3: const FlexColumnWidth(0.6),
                  4: const FlexColumnWidth(1.0),
                  5: const FlexColumnWidth(1.0),
                  6: const FlexColumnWidth(0.8),
                  7: const FlexColumnWidth(0.5),
                },
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                border: TableBorder(
                  horizontalInside: BorderSide(
                    color: AppColors.border.withValues(alpha: 0.4),
                    width: 1,
                  ),
                ),
                children: [
                  // ─── Header ──────────────────────────────────────────
                  TableRow(
                    decoration: const BoxDecoration(color: Color(0xFFF1F5F9)),
                    children: [
                      _headerCell('Order ID', align: Alignment.centerLeft, fontSize: headerFontSize),
                      _headerCell('Date & Time', align: Alignment.centerLeft, fontSize: headerFontSize),
                      _headerCell('Cashier', align: Alignment.centerLeft, fontSize: headerFontSize),
                      _headerCell('Items', align: Alignment.center, fontSize: headerFontSize),
                      _headerCell('Total', align: Alignment.centerRight, fontSize: headerFontSize),
                      _headerCell('Paid', align: Alignment.centerRight, fontSize: headerFontSize),
                      _headerCell('Payment', align: Alignment.center, fontSize: headerFontSize),
                      _headerCell('', align: Alignment.center, fontSize: headerFontSize),
                    ],
                  ),
                  // ─── Data rows ──────────────────────────────────────
                  ...sales.asMap().entries.map((entry) {
                    final index = entry.key;
                    final data = entry.value;
                    final sale = data['sale'] as Sale;
                    final cashierName = data['cashier_display_name'] ?? data['cashier_email'] ?? 'Unknown';
                    final items = data['items'] as List<Map<String, dynamic>>;
                    final isEven = index % 2 == 0;

                    return TableRow(
                      decoration: BoxDecoration(
                        color: isEven ? AppColors.surface : const Color(0xFFF8FAFC),
                      ),
                      children: [
                        // Order ID
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                          ),
                          child: Text(
                            '#${sale.id.substring(0, 8).toUpperCase()}',
                            style: AppTypography.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                              fontSize: fontSize,
                            ),
                          ),
                        ),
                        // Date & Time
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                          ),
                          child: Text(
                            DateFormat('MMM dd, HH:mm').format(sale.createdAt.toLocal()),
                            style: AppTypography.bodyMedium.copyWith(fontSize: fontSize),
                          ),
                        ),
                        // Cashier
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                          ),
                          child: Text(
                            cashierName,
                            style: AppTypography.bodyMedium.copyWith(fontSize: fontSize),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                        // Items
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                          ),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: AppColors.info.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${items.length}',
                                style: AppTypography.labelSmall.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.info,
                                  fontSize: isSmall ? 9 : 11,
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Total
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                          ),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              '₱${sale.total.toStringAsFixed(2)}',
                              style: AppTypography.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                                fontSize: fontSize,
                              ),
                            ),
                          ),
                        ),
                        // Paid
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                          ),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              '₱${(sale.paidAmount ?? 0).toStringAsFixed(2)}',
                              style: AppTypography.bodyMedium.copyWith(
                                fontSize: fontSize,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        // Payment
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                            vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                          ),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: sale.paymentMethod == 'cash'
                                    ? AppColors.success.withValues(alpha: 0.15)
                                    : AppColors.info.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                sale.paymentMethod.toUpperCase(),
                                style: AppTypography.labelSmall.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: sale.paymentMethod == 'cash' ? AppColors.success : AppColors.info,
                                  fontSize: isSmall ? 9 : 11,
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Action (View)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.xs,
                            vertical: 2,
                          ),
                          child: IconButton(
                            icon: Icon(
                              PhosphorIcons.eye,
                              size: isSmall ? 14 : AppDimensions.iconSmall,
                              color: AppColors.info,
                            ),
                            onPressed: () => _showSaleDetails(data),
                            splashRadius: 18,
                            tooltip: 'View Details',
                            padding: EdgeInsets.zero,
                            constraints: BoxConstraints(
                              minWidth: isSmall ? 24 : 32,
                              minHeight: isSmall ? 24 : 32,
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _headerCell(
    String text, {
    Alignment align = Alignment.centerLeft,
    double fontSize = 13,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.md,
        vertical: AppDimensions.md,
      ),
      child: Align(
        alignment: align,
        child: Text(
          text,
          style: AppTypography.labelLarge.copyWith(
            fontWeight: FontWeight.w600,
            color: const Color(0xFF475569),
            fontSize: fontSize,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedSummaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
    int delayIndex,
    bool isSmall,
  ) {
    return SizedBox(
      width: isSmall ? 145 : 200,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(
            CurvedAnimation(
              parent: _animationController,
              curve: Interval(delayIndex / 6, 1.0, curve: Curves.easeOutCubic),
            ),
          ),
          child: Card(
            elevation: AppDimensions.elevationLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppDimensions.xs,
                horizontal: AppDimensions.sm,
              ),
              child: Row(
                children: [
                  Icon(icon, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium, color: color),
                  const SizedBox(width: AppDimensions.xs),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.labelMedium.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: isSmall ? 9 : 12,
                        ),
                      ),
                      Text(
                        value,
                        style: AppTypography.headingSmall.copyWith(
                          fontWeight: FontWeight.bold,
                          color: color,
                          fontSize: isSmall ? 14 : 18,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}