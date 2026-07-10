// lib/screens/admin/tabs/sales_tab.dart
import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:intl/intl.dart';

// Theme
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';

// Providers & Models
import '../../../providers/sales_provider.dart';
import '../../../models/sale.dart';
import '../../../models/cashier_status.dart';
import '../../../services/status_service.dart';

class SalesTab extends StatefulWidget {
  const SalesTab({super.key});

  @override
  State<SalesTab> createState() => _SalesTabState();
}

class _SalesTabState extends State<SalesTab> {
  bool _isInitialized = false;

  DateTime? _fromDate;
  DateTime? _toDate;
  final TextEditingController _searchController = TextEditingController();
  String? _selectedCashierId; // null = all cashiers

  List<CashierStatus> _cashiers = [];
  bool _loadingCashiers = true;

  final StatusService _statusService = StatusService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isInitialized) {
        _isInitialized = true;
        _loadSales(forceRefresh: true);
        _loadCashiers();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSales({bool forceRefresh = false}) async {
    final provider = Provider.of<SalesProvider>(context, listen: false);
    await provider.loadSalesWithDetails(forceRefresh: forceRefresh);
  }

  Future<void> _loadCashiers() async {
    try {
      final cashiers = await _statusService.fetchCashierStatus();
      if (mounted) {
        setState(() {
          _cashiers = cashiers;
          _loadingCashiers = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingCashiers = false;
          _cashiers = [];
        });
      }
    }
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _fromDate = null;
      _toDate = null;
      _selectedCashierId = null;
    });
  }

  List<Map<String, dynamic>> _getFilteredData(List<Map<String, dynamic>> allData) {
    final query = _searchController.text.toLowerCase();
    return allData.where((data) {
      final sale = data['sale'] as Sale;
      if (query.isNotEmpty && !sale.id.toLowerCase().contains(query)) return false;
      if (_fromDate != null && sale.createdAt.isBefore(_fromDate!)) return false;
      if (_toDate != null) {
        final endOfDay = _toDate!.add(const Duration(days: 1));
        if (sale.createdAt.isAfter(endOfDay)) return false;
      }
      if (_selectedCashierId != null && sale.cashierId != _selectedCashierId) return false;
      return true;
    }).toList();
  }

  // ─── Dialog ──────────────────────────────────────────────────────────
  void _showSaleDetails(Map<String, dynamic> data) {
    final sale = data['sale'] as Sale;
    final cashierName = data['cashier_display_name'] ?? data['cashier_email'] ?? 'Unknown';
    final items = data['items'] as List<Map<String, dynamic>>;

    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
        ),
        elevation: AppDimensions.elevationHigh,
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
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                        ),
                        child: Icon(
                          PhosphorIcons.receipt,
                          color: AppColors.primary,
                          size: AppDimensions.iconMedium,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Text(
                        'Order #${sale.id.substring(0, 8).toUpperCase()}',
                        style: AppTypography.headingMedium.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: Icon(PhosphorIcons.x, size: AppDimensions.iconMedium, color: AppColors.textSecondary),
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
              const SizedBox(height: AppDimensions.sm),
              Row(
                children: [
                  Icon(PhosphorIcons.list, color: AppColors.primary, size: AppDimensions.iconSmall),
                  const SizedBox(width: AppDimensions.sm),
                  Text(
                    'Items (${items.length})',
                    style: AppTypography.labelLarge.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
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
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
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
                              style: AppTypography.bodyMedium.copyWith(
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary,
                              ),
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
              const SizedBox(height: AppDimensions.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Grand Total',
                    style: AppTypography.headingSmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '₱${sale.total.toStringAsFixed(2)}',
                    style: AppTypography.headingSmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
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

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 600;
    final padding = AppDimensions.responsivePadding(context);

    return Consumer<SalesProvider>(
      builder: (context, salesProvider, child) {
        final isLoading = salesProvider.isLoading;
        final error = salesProvider.error;
        final allData = salesProvider.salesDetails;

        final filteredData = _getFilteredData(allData);

        final totalSales = filteredData.length;
        final totalRevenue = filteredData.fold(0.0, (sum, data) {
          final sale = data['sale'] as Sale;
          return sum + sale.total;
        });
        final averageOrder = totalSales > 0 ? totalRevenue / totalSales : 0.0;
        final totalItems = filteredData.fold(0, (sum, data) {
          final items = data['items'] as List<Map<String, dynamic>>;
          return sum + items.fold(0, (s, item) => s + (item['quantity'] as int));
        });

        // ─── Build the main content ──────────────────────────────────────
        Widget content = Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(isSmall),
              const SizedBox(height: AppDimensions.md),

              // Summary Cards
              Wrap(
                spacing: AppDimensions.sm,
                runSpacing: AppDimensions.xs,
                children: [
                  _buildSummaryCard('Total Orders', '$totalSales', PhosphorIcons.receipt, AppColors.primaryGradient, isSmall),
                  _buildSummaryCard('Revenue', '₱${totalRevenue.toStringAsFixed(2)}', PhosphorIcons.coin, AppColors.infoGradient, isSmall),
                  _buildSummaryCard('Avg Order', '₱${averageOrder.toStringAsFixed(2)}', PhosphorIcons.trendUp, AppColors.successGradient, isSmall),
                  _buildSummaryCard('Items Sold', '$totalItems', PhosphorIcons.shoppingCart, AppColors.purpleGradient, isSmall),
                ],
              ),
              const SizedBox(height: AppDimensions.md),

              // Filter Bar
              _buildFilterBar(isSmall),
              const SizedBox(height: AppDimensions.md),

              // List or placeholder
              Expanded(
                child: error != null
                    ? _buildErrorState(error)
                    : (filteredData.isEmpty && !isLoading)
                        ? _buildEmptyState()
                        : RefreshIndicator(
                            onRefresh: () => _loadSales(forceRefresh: true),
                            color: AppColors.primary,
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
                              itemCount: filteredData.length,
                              itemBuilder: (context, index) {
                                final data = filteredData[index];
                                final sale = data['sale'] as Sale;
                                final cashierName = data['cashier_display_name'] ?? data['cashier_email'] ?? 'Unknown';
                                final items = data['items'] as List<Map<String, dynamic>>;
                                return _buildSaleCard(
                                  sale,
                                  cashierName,
                                  items.length,
                                  isSmall,
                                  onTap: () => _showSaleDetails(data),
                                );
                              },
                            ),
                          ),
              ),
            ],
          ),
        );

        // ─── ✅ Wrap with Skeletonizer for ALL loading states ──────────
        return Skeletonizer(
          enabled: isLoading,
          child: content,
        );
      },
    );
  }

  // ─── Header ──────────────────────────────────────────────────────────
  Widget _buildHeader(bool isSmall) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.primaryGradient,
              ),
              child: Icon(
                PhosphorIcons.receipt,
                size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Sales History',
              style: AppTypography.headingLarge.copyWith(
                fontSize: isSmall ? 18 : 24,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        IconButton(
          icon: Icon(
            PhosphorIcons.arrowsClockwise,
            size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
            color: AppColors.textSecondary,
          ),
          onPressed: () => _loadSales(forceRefresh: true),
          tooltip: 'Refresh',
        ),
      ],
    );
  }

  // ─── Summary Card ────────────────────────────────────────────────────
  Widget _buildSummaryCard(String title, String value, IconData icon, Gradient gradient, bool isSmall) {
    return SizedBox(
      width: isSmall ? 145 : 200,
      child: Card(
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
          padding: const EdgeInsets.symmetric(
            vertical: AppDimensions.xs,
            horizontal: AppDimensions.sm,
          ),
          child: Row(
            children: [
              Icon(icon, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium, color: Colors.white.withValues(alpha: 0.8)),
              const SizedBox(width: AppDimensions.xs),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.labelMedium.copyWith(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: isSmall ? 9 : 12,
                    ),
                  ),
                  Text(
                    value,
                    style: AppTypography.headingSmall.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      fontSize: isSmall ? 14 : 18,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Filter Bar ──────────────────────────────────────────────────────
  Widget _buildFilterBar(bool isSmall) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
        vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.3)),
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
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                  ),
                  child: _buildSearchField(isSmall),
                ),
                const SizedBox(height: AppDimensions.xs),
                Row(
                  children: [
                    Expanded(child: _buildCashierDropdown(isSmall)),
                    const SizedBox(width: AppDimensions.sm),
                    Expanded(child: _buildDateRangeButton(isSmall)),
                    if (_fromDate != null || _selectedCashierId != null)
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
                flex: 2,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                  ),
                  child: _buildSearchField(isSmall),
                ),
              ),
              const SizedBox(width: AppDimensions.md),
              _buildCashierDropdown(isSmall),
              const SizedBox(width: AppDimensions.md),
              _buildDateRangeButton(isSmall),
              if (_fromDate != null || _selectedCashierId != null)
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
                onPressed: _clearFilters,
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
          color: AppColors.textMuted,
        ),
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _buildCashierDropdown(bool isSmall) {
    if (_loadingCashiers) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        ),
        child: const Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    final cashiers = _cashiers;
    final allOption = CashierStatus(
      id: '',
      displayName: 'All Cashiers',
      avatarUrl: null,
      lastActivity: null,
      todaySalesCount: 0,
      todayRevenue: 0,
    );
    final items = [allOption, ...cashiers];

    return Container(
      padding: EdgeInsets.symmetric(horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.3)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedCashierId ?? '',
          items: items.map((cashier) {
            final isActive = cashier.isActive;
            final label = cashier.id.isEmpty
                ? 'All Cashiers'
                : cashier.displayName;
            return DropdownMenuItem<String>(
              value: cashier.id,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (cashier.id.isNotEmpty)
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        color: isActive ? AppColors.success : AppColors.border,
                        shape: BoxShape.circle,
                      ),
                    ),
                  Text(
                    label,
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: isSmall ? 12 : 13,
                      color: AppColors.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (cashier.id.isNotEmpty)
                    Text(
                      isActive ? ' ●' : ' ○',
                      style: AppTypography.bodySmall.copyWith(
                        color: isActive ? AppColors.success : AppColors.textMuted,
                      ),
                    ),
                ],
              ),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedCashierId = value!.isEmpty ? null : value;
            });
          },
          icon: Icon(PhosphorIcons.caretDown, size: isSmall ? 14 : 16, color: AppColors.textSecondary),
          style: AppTypography.bodyMedium.copyWith(
            fontSize: isSmall ? 12 : 13,
            color: AppColors.textPrimary,
          ),
          dropdownColor: AppColors.surface,
          elevation: AppDimensions.elevationLow.toInt(),
          borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
        ),
      ),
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
          color: AppColors.textSecondary,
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

  // ─── Error State ─────────────────────────────────────────────────────
  Widget _buildErrorState(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(PhosphorIcons.warning, size: 48, color: AppColors.error),
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            'Failed to load sales',
            style: AppTypography.headingMedium.copyWith(
              color: AppColors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            error,
            style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppDimensions.md),
          ElevatedButton(
            onPressed: () => _loadSales(forceRefresh: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  // ─── Empty State ─────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    final hasFilters = _searchController.text.isNotEmpty ||
        _fromDate != null ||
        _selectedCashierId != null;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.borderLight.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: Icon(
              PhosphorIcons.receipt,
              size: 80,
              color: AppColors.textMuted.withValues(alpha: 0.4),
            ),
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            hasFilters ? 'No sales match your filters.' : 'No sales recorded yet.',
            style: AppTypography.headingMedium.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            hasFilters
                ? 'Try adjusting your search, date range, or cashier filter.'
                : 'Sales will appear here once orders are placed.',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          if (hasFilters)
            TextButton.icon(
              onPressed: _clearFilters,
              icon: Icon(PhosphorIcons.x, size: 16, color: AppColors.primary),
              label: Text(
                'Clear Filters',
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.primary,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
              ),
            ),
        ],
      ),
    );
  }

  // ─── Sale Card ──────────────────────────────────────────────────────
  Widget _buildSaleCard(
    Sale sale,
    String cashierName,
    int itemCount,
    bool isSmall, {
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: AppDimensions.elevationLow,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
      margin: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.3)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.md,
            vertical: AppDimensions.sm,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  PhosphorIcons.receipt,
                  size: isSmall ? 14 : 18,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#${sale.id.substring(0, 8).toUpperCase()}',
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: isSmall ? 13 : 14,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${DateFormat('MMM dd, HH:mm').format(sale.createdAt.toLocal())} · $cashierName',
                      style: AppTypography.caption.copyWith(
                        fontSize: isSmall ? 10 : 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                ),
                child: Text(
                  '$itemCount items',
                  style: AppTypography.labelSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.info,
                    fontSize: isSmall ? 9 : 10,
                  ),
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Text(
                '₱${sale.total.toStringAsFixed(2)}',
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                  fontSize: isSmall ? 14 : 16,
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Icon(
                PhosphorIcons.caretRight,
                size: isSmall ? 14 : 18,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}