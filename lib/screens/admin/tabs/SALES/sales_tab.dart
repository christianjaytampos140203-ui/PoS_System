// lib/screens/admin/tabs/sales_tab.dart
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:provider/provider.dart';
import 'package:retail_pos/models/cashier_status.dart';
import 'package:retail_pos/screens/admin/tabs/SALES/WIDGETS/sales_analytics_dashboard.dart';
import 'package:retail_pos/screens/admin/tabs/SALES/WIDGETS/sales_detail_dialog.dart';
import 'package:retail_pos/screens/admin/tabs/SALES/WIDGETS/sales_filter_bar.dart';
import 'package:retail_pos/screens/admin/tabs/SALES/WIDGETS/sales_summary_card.dart';
import 'package:retail_pos/screens/admin/tabs/SALES/WIDGETS/sales_transaction_list.dart';
import 'package:skeletonizer/skeletonizer.dart';

// Theme
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';
import '../../../../theme/app_dimensions.dart';

// Providers & Models
import '../../../../providers/sales_provider.dart';
import '../../../../models/sale.dart';
import '../../../../services/status_service.dart';

class SalesTab extends StatefulWidget {
  const SalesTab({super.key});

  @override
  State<SalesTab> createState() => _SalesTabState();
}

class _SalesTabState extends State<SalesTab> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // ─── Filter state ────────────────────────────────────────────────────
  final TextEditingController _searchController = TextEditingController();
  String? _selectedCashierId;
  DateTime? _fromDate;
  DateTime? _toDate;

  // Advanced filters
  String? _selectedCategory;
  double? _minAmount;
  double? _maxAmount;
  bool? _onlyDiscounted;
  bool? _onlyTaxApplied;
  bool? _highValue;

  // Date preset – now defaults to 'Today'
  String _selectedPreset = 'Today';

  bool _isInitialized = false;
  bool _loadingCashiers = true;
  List<CashierStatus> _cashiers = [];
  final StatusService _statusService = StatusService();

  // ─── Summary collapse state ──────────────────────────────────────────
  bool _showSummary = true;

  // ─── Expanded mode ──────────────────────────────────────────────────
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isInitialized) {
        _isInitialized = true;
        // Set default date filter to Today
        _setDefaultDateFilter();
        _loadSales(forceRefresh: true);
        _loadCashiers();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _setDefaultDateFilter() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _fromDate = today;
    _toDate = today;
    _selectedPreset = 'Today';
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
      _selectedCategory = null;
      _minAmount = null;
      _maxAmount = null;
      _onlyDiscounted = null;
      _onlyTaxApplied = null;
      _highValue = null;
      _selectedPreset = ''; // Reset to empty (no preselection)
    });
  }

  // ─── Expose filter state to children ──────────────────────────────
  Map<String, dynamic> get _filterState => {
        'searchQuery': _searchController.text,
        'cashierId': _selectedCashierId,
        'fromDate': _fromDate,
        'toDate': _toDate,
        'category': _selectedCategory,
        'minAmount': _minAmount,
        'maxAmount': _maxAmount,
        'onlyDiscounted': _onlyDiscounted,
        'onlyTaxApplied': _onlyTaxApplied,
        'highValue': _highValue,
      };

  // ─── Date range helper (moved from filter bar) ─────────────────────
  (DateTime?, DateTime?) _getDateRangeForPreset(String preset) {
    final now = DateTime.now();
    switch (preset) {
      case 'Today':
        final today = DateTime(now.year, now.month, now.day);
        return (today, today);
      case 'Yesterday':
        final yesterday = now.subtract(const Duration(days: 1));
        final day = DateTime(yesterday.year, yesterday.month, yesterday.day);
        return (day, day);
      case 'This Week':
        final start = now.subtract(Duration(days: now.weekday - 1));
        final startDay = DateTime(start.year, start.month, start.day);
        return (startDay, now);
      case 'Last Week':
        final start = now.subtract(Duration(days: now.weekday - 1 + 7));
        final end = now.subtract(Duration(days: now.weekday));
        return (start, end);
      case 'This Month':
        final start = DateTime(now.year, now.month, 1);
        return (start, now);
      case 'Last Month':
        final lastMonth = now.month == 1
            ? DateTime(now.year - 1, 12, 1)
            : DateTime(now.year, now.month - 1, 1);
        final end = DateTime(now.year, now.month, 1).subtract(const Duration(days: 1));
        return (lastMonth, end);
      case 'This Year':
        final start = DateTime(now.year, 1, 1);
        return (start, now);
      default:
        return (null, null);
    }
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

        // ─── Apply filters to get filtered data for transactions ────
        final filteredData = _getFilteredData(allData);

        // ─── Build the main content ────────────────────────────────
        Widget content = Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ─── Header: Icon + "Sales" + controls ──────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        PhosphorIcons.shoppingCart,
                        size: isSmall ? AppDimensions.iconMedium : AppDimensions.iconLarge,
                        color: AppColors.textPrimary,
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Text(
                        'Sales',
                        style: AppTypography.headingLarge.copyWith(
                          fontSize: isSmall ? 18 : 24,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      // ─── Toggle summary button (hidden when expanded) ──
                      if (!_isExpanded)
                        IconButton(
                          icon: Icon(
                            _showSummary ? PhosphorIcons.eye : PhosphorIcons.eyeSlash,
                            size: isSmall ? AppDimensions.iconMedium : AppDimensions.iconLarge,
                            color: AppColors.primary,
                          ),
                          onPressed: () => setState(() => _showSummary = !_showSummary),
                          tooltip: _showSummary ? 'Hide Summary' : 'Show Summary',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                          splashRadius: 20,
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  Row(
                    children: [
                      // ─── Expand / Collapse button ──────────────────
                      IconButton(
                        icon: Icon(
                          _isExpanded ? PhosphorIcons.arrowsIn : PhosphorIcons.arrowsOut,
                          size: isSmall ? AppDimensions.iconMedium : AppDimensions.iconLarge,
                          color: AppColors.textSecondary,
                        ),
                        onPressed: () => setState(() {
                          _isExpanded = !_isExpanded;
                          if (_isExpanded) _showSummary = false;
                        }),
                        tooltip: _isExpanded ? 'Collapse' : 'Expand',
                      ),
                      // ─── Refresh & Export (hidden when expanded) ──
                      if (!_isExpanded) ...[
                        IconButton(
                          icon: Icon(
                            PhosphorIcons.arrowsClockwise,
                            size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () => _loadSales(forceRefresh: true),
                          tooltip: 'Refresh',
                        ),
                        IconButton(
                          icon: Icon(
                            PhosphorIcons.download,
                            size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () => _exportData(filteredData),
                          tooltip: 'Export',
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.md),

              // ─── Collapsible Summary Cards ──────────────────────────
              if (!_isExpanded)
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: _showSummary ? 1.0 : 0.0,
                    child: _showSummary
                        ? SalesSummaryCards(
                            sales: filteredData.map((d) => d['sale'] as Sale).toList(),
                            itemsList: filteredData.map((d) => d['items'] as List<Map<String, dynamic>>).toList(),
                            isSmall: isSmall,
                            selectedPreset: _selectedPreset,
                            fromDate: _fromDate,
                            toDate: _toDate,
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              if (!_isExpanded && _showSummary) const SizedBox(height: AppDimensions.md),

              // ─── Filter Bar (hidden when expanded) ──────────────────
              if (!_isExpanded)
                SalesFilterBar(
                  searchController: _searchController,
                  selectedCashierId: _selectedCashierId,
                  cashiers: _cashiers,
                  loadingCashiers: _loadingCashiers,
                  fromDate: _fromDate,
                  toDate: _toDate,
                  selectedPreset: _selectedPreset,
                  onCashierChanged: (id) => setState(() => _selectedCashierId = id),
                  onDatePresetChanged: (preset, from, to) {
                    setState(() {
                      _selectedPreset = preset;
                      _fromDate = from;
                      _toDate = to;
                    });
                  },
                  onAdvancedFilters: () => _showAdvancedFilters(),
                  onClearFilters: _clearFilters,
                  hasFilters: _hasFilters(),
                  isSmall: isSmall,
                ),
              if (!_isExpanded) const SizedBox(height: AppDimensions.md),

              // ─── TabBar: Dashboard | Transactions ──────────────────
              Expanded(
                child: Column(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(AppDimensions.radiusMedium),
                        ),
                        border: Border(
                          bottom: BorderSide(
                            color: AppColors.border.withValues(alpha: 0.3),
                          ),
                        ),
                      ),
                      child: TabBar(
                        controller: _tabController,
                        labelColor: AppColors.primary,
                        unselectedLabelColor: AppColors.textSecondary,
                        indicatorColor: AppColors.primary,
                        indicatorSize: TabBarIndicatorSize.label,
                        labelStyle: AppTypography.labelLarge.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        unselectedLabelStyle: AppTypography.labelMedium,
                        tabs: const [
                          Tab(text: 'Dashboard'),
                          Tab(text: 'Transactions'),
                        ],
                      ),
                    ),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          // Dashboard tab
                          error != null
                              ? _buildErrorState(error)
                              : SalesAnalyticsDashboard(
                                  salesData: allData,
                                  filters: _filterState,
                                  isLoading: isLoading,
                                ),
                          // Transactions tab
                          error != null
                              ? _buildErrorState(error)
                              : SalesTransactionsList(
                                  filteredData: filteredData,
                                  isLoading: isLoading,
                                  onRefresh: () => _loadSales(forceRefresh: true),
                                  onTapSale: _showSaleDetails,
                                  isSmall: isSmall,
                                ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

        // Wrap with Skeletonizer for loading
        return Skeletonizer(
          enabled: isLoading,
          child: content,
        );
      },
    );
  }

  // ─── Filter logic ──────────────────────────────────────────────────────

  List<Map<String, dynamic>> _getFilteredData(List<Map<String, dynamic>> allData) {
    final query = _searchController.text.toLowerCase().trim();
    return allData.where((data) {
      final sale = data['sale'] as Sale;
      if (query.isNotEmpty && !sale.id.toLowerCase().contains(query)) return false;
      if (_fromDate != null && sale.createdAt.isBefore(_fromDate!)) return false;
      if (_toDate != null) {
        final endOfDay = _toDate!.add(const Duration(days: 1));
        if (sale.createdAt.isAfter(endOfDay)) return false;
      }
      if (_selectedCashierId != null && sale.cashierId != _selectedCashierId) return false;
      if (_selectedCategory != null) {
        // Category filter would need product categories; keep as placeholder.
        return false;
      }
      if (_minAmount != null && sale.total < _minAmount!) return false;
      if (_maxAmount != null && sale.total > _maxAmount!) return false;
      if (_onlyDiscounted == true && (sale.discountAmount ?? 0) <= 0) return false;
      if (_onlyTaxApplied == true && (sale.taxAmount ?? 0) <= 0) return false;
      if (_highValue == true && sale.total < 1000) return false;
      return true;
    }).toList();
  }

  bool _hasFilters() {
    return _searchController.text.isNotEmpty ||
        _selectedCashierId != null ||
        _fromDate != null ||
        _selectedCategory != null ||
        _minAmount != null ||
        _maxAmount != null ||
        _onlyDiscounted != null ||
        _onlyTaxApplied != null ||
        _highValue != null;
  }

  void _showAdvancedFilters() {
    // Placeholder – can be enhanced later.
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Advanced Filters'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Category, amount range, etc.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _exportData(List<Map<String, dynamic>> filteredData) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Export coming soon!')),
    );
  }

  // ─── Dialog ──────────────────────────────────────────────────────────
  void _showSaleDetails(Map<String, dynamic> data) {
    showDialog(
      context: context,
      builder: (_) => SalesDetailDialog(data: data),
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
}