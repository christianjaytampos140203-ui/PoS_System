import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:intl/intl.dart';

// Theme
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';

// Models & Services
import '../../../models/stock_movement.dart';
import '../../../services/stock_movement_service.dart';

class StockMovementsTab extends StatefulWidget {
  const StockMovementsTab({super.key});

  @override
  State<StockMovementsTab> createState() => _StockMovementsTabState();
}

class _StockMovementsTabState extends State<StockMovementsTab> {
  final StockMovementService _service = StockMovementService();
  List<StockMovement> _allMovements = [];
  List<StockMovement> _filteredMovements = [];
  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  final TextEditingController _searchController = TextEditingController();

  // ─── Filter state ──────────────────────────────────────────────
  DateTime? _startDate;
  DateTime? _endDate;
  String? _selectedType;

  final List<String> _movementTypes = [
    'created',
    'restock',
    'sale',
    'return',
    'adjustment',
    'archive',
    'unarchive',
  ];

  @override
  void initState() {
    super.initState();
    _loadMovements();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ─── Load, filter, etc. ────────────────────────────────────────────
  Future<void> _loadMovements({bool showLoading = true}) async {
    if (!mounted) return;
    if (showLoading) {
      setState(() => _loading = true);
    } else {
      setState(() => _refreshing = true);
    }
    try {
      _allMovements = await _service.fetchStockMovements();
      _error = null;
      _applyFilters();
    } catch (e) {
      debugPrint('❌ Error loading movements: $e');
      _error = e.toString();
      _allMovements = [];
      _filteredMovements = [];
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _refreshing = false;
        });
      }
    }
  }

  void _applyFilters() {
    try {
      final query = _searchController.text.toLowerCase().trim();
      final start = _startDate;
      final end = _endDate?.add(const Duration(days: 1));
      final type = _selectedType;

      _filteredMovements = _allMovements.where((m) {
        if (start != null || end != null) {
          if (start != null && m.createdAt.isBefore(start)) return false;
          if (end != null && m.createdAt.isAfter(end)) return false;
        }
        if (type != null && m.movementType.toLowerCase() != type) {
          return false;
        }
        if (query.isNotEmpty) {
          final product = m.productName.toLowerCase();
          final movType = m.movementType.toLowerCase();
          final notes = (m.notes ?? '').toLowerCase();
          final user = (m.userEmail ?? '').toLowerCase();
          if (!product.contains(query) &&
              !movType.contains(query) &&
              !notes.contains(query) &&
              !user.contains(query)) {
            return false;
          }
        }
        return true;
      }).toList();

      setState(() {});
    } catch (e) {
      debugPrint('❌ Error applying filters: $e');
      setState(() => _filteredMovements = []);
    }
  }

  void _clearFilters() {
    setState(() {
      _startDate = null;
      _endDate = null;
      _selectedType = null;
      _searchController.clear();
    });
    _applyFilters();
  }

  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
    );
    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      _applyFilters();
    }
  }

  // ─── Summary stats ─────────────────────────────────────────────
  Map<String, dynamic> _getSummaryStats(List<StockMovement> movements) {
    int additions = 0;
    int deductions = 0;
    int count = movements.length;
    for (final m in movements) {
      final change = m.quantityChange;
      if (change > 0) {
        additions += change;
      } else if (change < 0) deductions += change.abs();
    }
    return {
      'additions': additions,
      'deductions': deductions,
      'net': additions - deductions,
      'count': count,
    };
  }

  // ─── Group sale movements ──────────────────────────────────────
  List<Map<String, dynamic>> _groupSaleMovements(List<StockMovement> movements) {
    final sales = <StockMovement>[];
    final others = <StockMovement>[];

    for (final m in movements) {
      if (m.movementType.toLowerCase() == 'sale') {
        sales.add(m);
      } else {
        others.add(m);
      }
    }

    final groupedSales = <String, List<StockMovement>>{};

    for (final sale in sales) {
      String key;
      if (sale.referenceId != null && sale.referenceId!.isNotEmpty) {
        key = sale.referenceId!;
      } else {
        final minute = DateTime(
          sale.createdAt.year,
          sale.createdAt.month,
          sale.createdAt.day,
          sale.createdAt.hour,
          sale.createdAt.minute,
        );
        final user = sale.userEmail ?? 'unknown';
        key = '$user-${minute.millisecondsSinceEpoch}';
      }
      groupedSales.putIfAbsent(key, () => []).add(sale);
    }

    final result = <Map<String, dynamic>>[];

    for (final entry in groupedSales.entries) {
      final items = entry.value;
      final first = items.first;
      final orderId = first.referenceId?.isNotEmpty == true
          ? first.referenceId!
          : null;

      result.add({
        'isGrouped': true,
        'orderId': orderId,
        'movements': items,
        'date': first.createdAt,
        'userEmail': first.userEmail,
        'totalQuantity': items.fold(0, (sum, m) => sum + m.quantityChange.abs()),
        'productNames': items.map((m) => m.productName).join(', '),
        'details': items.map((m) => '${m.productName}: ${m.quantityChange.abs()}').join(', '),
      });
    }

    for (final m in others) {
      result.add({
        'isGrouped': false,
        'movement': m,
        'date': m.createdAt,
        'userEmail': m.userEmail,
      });
    }

    result.sort((a, b) => b['date'].compareTo(a['date']));

    return result;
  }

  // ─── Helper: extract variant name from notes ──────────────────────
  String? _extractVariantName(String? notes) {
    if (notes == null) return null;
    // Try to find "Variant: Name" or "variant Name"
    // Capture everything after the label until a comma or end of string
    final regex = RegExp(r'[Vv]ariant:?\s*([^,;]+)');
    final match = regex.firstMatch(notes);
    if (match != null) {
      return match.group(1)?.trim();
    }
    // Fallback: if notes contain "variant", return a generic label
    if (notes.toLowerCase().contains('variant')) {
      return 'Variant';
    }
    return null;
  }

  // ─── Build ──────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final stats = _getSummaryStats(_filteredMovements);
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 600;

    final groupedData = _groupSaleMovements(_filteredMovements);

    return Padding(
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ─── Header ──────────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    PhosphorIcons.clockCounterClockwise,
                    size: isSmall ? AppDimensions.iconMedium : AppDimensions.iconLarge,
                    color: AppColors.textPrimary.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Text(
                    'Stock Movements',
                    style: AppTypography.headingLarge.copyWith(
                      fontSize: isSmall ? 18 : 24,
                    ),
                  ),
                  if (groupedData.isNotEmpty) ...[
                    const SizedBox(width: AppDimensions.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.sm,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${groupedData.length} records',
                        style: AppTypography.labelMedium.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: isSmall ? 10 : 12,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              Row(
                children: [
                  IconButton(
                    icon: Icon(PhosphorIcons.arrowsClockwise, size: isSmall ? 18 : 24),
                    onPressed: () => _loadMovements(showLoading: false),
                    tooltip: 'Refresh',
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: AppDimensions.xs),
                  if (_startDate != null || _endDate != null || _selectedType != null)
                    TextButton.icon(
                      onPressed: _clearFilters,
                      icon: Icon(PhosphorIcons.x, size: isSmall ? 14 : 16),
                      label: Text(
                        'Clear',
                        style: AppTypography.labelMedium.copyWith(
                          fontSize: isSmall ? 11 : 13,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.error,
                        padding: EdgeInsets.symmetric(
                          horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm,
                          vertical: AppDimensions.xs,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.md),

          // ─── Summary Cards ─────────────────────────────────────────
          Wrap(
            spacing: AppDimensions.md,
            runSpacing: AppDimensions.md,
            children: [
              _buildSummaryCard(
                'Total Additions',
                '+${stats['additions']}',
                PhosphorIcons.plusCircle,
                AppColors.success,
                isSmall,
              ),
              _buildSummaryCard(
                'Total Deductions',
                '-${stats['deductions']}',
                PhosphorIcons.minusCircle,
                AppColors.error,
                isSmall,
              ),
              _buildSummaryCard(
                'Net Change',
                '${stats['net'] >= 0 ? '+' : ''}${stats['net']}',
                PhosphorIcons.arrowsLeftRight,
                stats['net'] >= 0 ? AppColors.info : AppColors.warning,
                isSmall,
              ),
              _buildSummaryCard(
                'Total Records',
                '${stats['count']}',
                PhosphorIcons.list,
                AppColors.textSecondary,
                isSmall,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.lg),

          // ─── Filter Bar ─────────────────────────────────────────────
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
              vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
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
                      const SizedBox(height: AppDimensions.sm),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTypeDropdown(isSmall),
                          ),
                          const SizedBox(width: AppDimensions.md),
                          Expanded(
                            child: _buildDateRangeButton(isSmall),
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
                    _buildTypeDropdown(isSmall),
                    const SizedBox(width: AppDimensions.md),
                    _buildDateRangeButton(isSmall),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: AppDimensions.lg),

          // ─── Content ────────────────────────────────────────────────
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? _buildErrorState()
                    : RefreshIndicator(
                        onRefresh: () => _loadMovements(showLoading: false),
                        color: AppColors.primary,
                        child: groupedData.isEmpty
                            ? _buildEmptyState()
                            : Container(
                                decoration: BoxDecoration(
                                  border: Border.all(color: AppColors.border, width: 1),
                                  borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                                  color: AppColors.surface,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.cardShadow.withValues(alpha: 0.04),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                                  child: _buildMovementsTable(groupedData),
                                ),
                              ),
                      ),
          ),
        ],
      ),
    );
  }

  // ─── Search Field ──────────────────────────────────────────────
  Widget _buildSearchField(bool isSmall) {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: isSmall ? 'Search...' : 'Search by product, type, user, notes...',
        prefixIcon: Icon(
          PhosphorIcons.magnifyingGlass,
          size: AppDimensions.iconSmall,
          color: AppColors.textSecondary,
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: Icon(PhosphorIcons.x, size: AppDimensions.iconSmall),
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

  // ─── Type Dropdown ─────────────────────────────────────────────
  Widget _buildTypeDropdown(bool isSmall) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm),
      decoration: BoxDecoration(
        color: AppColors.borderLight,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
      ),
      child: DropdownButton<String>(
        value: _selectedType,
        hint: Row(
          children: [
            Icon(PhosphorIcons.list, size: isSmall ? 14 : 16, color: AppColors.textSecondary),
            const SizedBox(width: 4),
            Text('Type', style: AppTypography.bodySmall.copyWith(fontSize: isSmall ? 11 : 12)),
          ],
        ),
        items: [
          const DropdownMenuItem(value: null, child: Text('All Types')),
          ..._movementTypes.map((t) => DropdownMenuItem(
                value: t,
                child: Text(t.toUpperCase()),
              )),
        ],
        onChanged: (value) {
          setState(() => _selectedType = value);
          _applyFilters();
        },
        underline: Container(),
        icon: Icon(PhosphorIcons.caretDown, size: isSmall ? 14 : 16),
        style: AppTypography.bodyMedium.copyWith(fontSize: isSmall ? 12 : 14),
        dropdownColor: AppColors.surface,
        elevation: AppDimensions.elevationLow.toInt(),
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
      ),
    );
  }

  // ─── Date Range Button ──────────────────────────────────────────
  Widget _buildDateRangeButton(bool isSmall) {
    return OutlinedButton.icon(
      onPressed: _selectDateRange,
      icon: Icon(
        PhosphorIcons.calendar,
        size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
        color: _startDate != null ? AppColors.primary : AppColors.textSecondary,
      ),
      label: Text(
        _startDate != null && _endDate != null
            ? '${_startDate!.toLocal().toString().substring(0, 10)} → ${_endDate!.toLocal().toString().substring(0, 10)}'
            : 'Date Range',
        style: AppTypography.bodyMedium.copyWith(
          fontSize: isSmall ? 11 : 13,
          color: _startDate != null ? AppColors.primary : AppColors.textSecondary,
        ),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textSecondary,
        side: BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        ),
        padding: EdgeInsets.symmetric(
          horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
          vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
        ),
      ),
    );
  }

  // ─── Error State ────────────────────────────────────────────────
  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            PhosphorIcons.warning,
            size: 48,
            color: AppColors.error,
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            'Failed to load: $_error',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.error,
            ),
          ),
          const SizedBox(height: AppDimensions.md),
          ElevatedButton(
            onPressed: () => _loadMovements(showLoading: true),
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

  // ─── Empty State ────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            PhosphorIcons.clockCounterClockwise,
            size: 80,
            color: AppColors.textMuted.withValues(alpha: 0.3),
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            _searchController.text.isNotEmpty ||
                    _startDate != null ||
                    _endDate != null ||
                    _selectedType != null
                ? 'No movements match your filters.'
                : 'No stock movements recorded.',
            style: AppTypography.headingSmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          if (_searchController.text.isEmpty &&
              _startDate == null &&
              _endDate == null &&
              _selectedType == null)
            Text(
              'Stock movements will appear here when products are added, sold, or adjusted.',
              style: AppTypography.bodyMedium,
            ),
          if (_searchController.text.isNotEmpty ||
              _startDate != null ||
              _endDate != null ||
              _selectedType != null)
            TextButton.icon(
              onPressed: _clearFilters,
              icon: const Icon(PhosphorIcons.x, size: 16),
              label: const Text('Clear Filters'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
              ),
            ),
        ],
      ),
    );
  }

  // ─── Summary Card ──────────────────────────────────────────────
  Widget _buildSummaryCard(String title, String value, IconData icon, Color color, bool isSmall) {
    return SizedBox(
      width: isSmall ? 150 : 200,
      child: Card(
        elevation: AppDimensions.elevationLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppDimensions.sm,
            horizontal: AppDimensions.sm,
          ),
          child: Row(
            children: [
              Icon(icon, size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium, color: color),
              const SizedBox(width: AppDimensions.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.labelMedium.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: isSmall ? 10 : 12,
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
    );
  }

  // ─── Table ──────────────────────────────────────────────────────
  Widget _buildMovementsTable(List<Map<String, dynamic>> groupedData) {
    final ScrollController horizontalScroll = ScrollController();
    final ScrollController verticalScroll = ScrollController();

    return Scrollbar(
      controller: verticalScroll,
      thumbVisibility: true,
      trackVisibility: true,
      child: Scrollbar(
        controller: horizontalScroll,
        thumbVisibility: true,
        trackVisibility: true,
        child: SingleChildScrollView(
          controller: verticalScroll,
          scrollDirection: Axis.vertical,
          child: SingleChildScrollView(
            controller: horizontalScroll,
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: 1000,
              ),
              child: Table(
                columnWidths: {
                  0: const FlexColumnWidth(2.0),
                  1: const FlexColumnWidth(1.0),
                  2: const FlexColumnWidth(0.8),
                  3: const FlexColumnWidth(1.2),
                  4: const FlexColumnWidth(1.5),
                  5: const FlexColumnWidth(0.6),
                },
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                border: TableBorder(
                  horizontalInside: BorderSide(
                    color: AppColors.border.withValues(alpha: 0.4),
                    width: 1,
                  ),
                ),
                children: [
                  // Header
                  TableRow(
                    decoration: const BoxDecoration(color: Color(0xFFF1F5F9)),
                    children: [
                      _headerCell('Product / Order', alignment: Alignment.centerLeft),
                      _headerCell('Type', alignment: Alignment.center),
                      _headerCell('Qty', alignment: Alignment.centerRight),
                      _headerCell('Date', alignment: Alignment.centerLeft),
                      _headerCell('User', alignment: Alignment.centerLeft),
                      _headerCell('', alignment: Alignment.center),
                    ],
                  ),
                  // Data rows
                  ...groupedData.asMap().entries.map((entry) {
                    final index = entry.key;
                    final data = entry.value;
                    final isEven = index % 2 == 0;

                    if (data['isGrouped'] == true) {
                      // ─── Grouped Sale Row ──────────────────────────
                      final orderId = data['orderId'];
                      final movements = data['movements'] as List<StockMovement>;
                      final totalQty = data['totalQuantity'];
                      final productNames = data['productNames'];
                      final date = data['date'];
                      final userEmail = data['userEmail'];

                      return TableRow(
                        decoration: BoxDecoration(
                          color: isEven ? AppColors.surface : const Color(0xFFF8FAFC),
                          border: const Border(
                            top: BorderSide(color: AppColors.border, width: 1),
                          ),
                        ),
                        children: [
                          // Product / Order
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.sm,
                              vertical: AppDimensions.sm,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  orderId != null
                                      ? 'Order #${orderId.substring(0, 8).toUpperCase()}'
                                      : 'Sale (grouped)',
                                  style: AppTypography.bodyMedium.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: orderId != null ? AppColors.primary : AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  productNames.length > 40
                                      ? '${productNames.substring(0, 40)}...'
                                      : productNames,
                                  style: AppTypography.caption.copyWith(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '${movements.length} item${movements.length > 1 ? 's' : ''}',
                                  style: AppTypography.caption.copyWith(
                                    fontSize: 10,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Type
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.sm,
                              vertical: AppDimensions.sm,
                            ),
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.error.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      PhosphorIcons.shoppingCart,
                                      size: 14,
                                      color: AppColors.error,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'SALE',
                                      style: AppTypography.labelSmall.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.error,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // Qty
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.sm,
                              vertical: AppDimensions.sm,
                            ),
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                '-$totalQty',
                                style: AppTypography.bodyMedium.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.error,
                                ),
                              ),
                            ),
                          ),
                          // Date
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.sm,
                              vertical: AppDimensions.sm,
                            ),
                            child: Text(
                              DateFormat('MMM dd, HH:mm').format(date.toLocal()),
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          // User
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.sm,
                              vertical: AppDimensions.sm,
                            ),
                            child: Tooltip(
                              message: userEmail ?? 'System',
                              child: Text(
                                userEmail ?? 'System',
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                          ),
                          // ─── View Button ────────────────────────────
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.xs,
                              vertical: AppDimensions.xs,
                            ),
                            child: IconButton(
                              icon: Icon(
                                PhosphorIcons.eye,
                                size: 18,
                                color: AppColors.info,
                              ),
                              onPressed: () {
                                _showSaleDetailsDialog(
                                  context,
                                  orderId,
                                  movements,
                                );
                              },
                              tooltip: 'View order details',
                              splashRadius: 20,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 28,
                                minHeight: 28,
                              ),
                            ),
                          ),
                        ],
                      );
                    } else {
                      // ─── Individual Row (non-sale) ────────────────────
                      final m = data['movement'] as StockMovement;
                      final isAddition = m.isAddition;
                      final typeColor = _getTypeColor(m.movementType);
                      final typeIcon = _getTypeIcon(m.movementType);
                      final variantName = _extractVariantName(m.notes);

                      String qtyText;
                      Color qtyColor;
                      if (m.movementType == 'adjustment' &&
                          m.quantityChange == 0 &&
                          (m.notes?.contains('Price:') ?? false)) {
                        final priceMatch = RegExp(r'Price: ₱([\d.]+) → ₱([\d.]+)').firstMatch(m.notes ?? '');
                        if (priceMatch != null) {
                          qtyText = '₱${priceMatch.group(1)} → ₱${priceMatch.group(2)}';
                          qtyColor = AppColors.info;
                        } else {
                          qtyText = '0';
                          qtyColor = AppColors.textMuted;
                        }
                      } else {
                        qtyText = '${isAddition ? '+' : ''}${m.quantityChange}';
                        qtyColor = isAddition ? AppColors.success : AppColors.error;
                      }

                      return TableRow(
                        decoration: BoxDecoration(
                          color: isEven ? AppColors.surface : const Color(0xFFF8FAFC),
                        ),
                        children: [
                          // ─── Product with Variant Name ───────────────
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.sm,
                              vertical: AppDimensions.sm,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Tooltip(
                                  message: m.productName,
                                  child: Text(
                                    m.productName,
                                    style: AppTypography.bodyMedium.copyWith(
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textPrimary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                                if (variantName != null)
                                  Text(
                                    '($variantName)',
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 11,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                          // Type
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.sm,
                              vertical: AppDimensions.sm,
                            ),
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: typeColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      typeIcon,
                                      size: 14,
                                      color: typeColor,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      m.typeDisplay,
                                      style: AppTypography.labelSmall.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: typeColor,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // Qty
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.sm,
                              vertical: AppDimensions.sm,
                            ),
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                qtyText,
                                style: AppTypography.bodyMedium.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: qtyColor,
                                ),
                              ),
                            ),
                          ),
                          // Date
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.sm,
                              vertical: AppDimensions.sm,
                            ),
                            child: Text(
                              DateFormat('MMM dd, HH:mm').format(m.createdAt.toLocal()),
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          // User
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.sm,
                              vertical: AppDimensions.sm,
                            ),
                            child: Tooltip(
                              message: m.userEmail ?? 'System',
                              child: Text(
                                m.userEmail ?? 'System',
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                          ),
                          // Empty cell for alignment
                          const SizedBox.shrink(),
                        ],
                      );
                    }
                  }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── Sale Details Dialog ──────────────────────────────────────
  void _showSaleDetailsDialog(
    BuildContext context,
    String? orderId,
    List<StockMovement> movements,
  ) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        child: Container(
          width: 500,
          padding: const EdgeInsets.all(AppDimensions.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        PhosphorIcons.shoppingCart,
                        color: AppColors.error,
                        size: AppDimensions.iconMedium,
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Text(
                        orderId != null
                            ? 'Order #${orderId.substring(0, 8).toUpperCase()}'
                            : 'Sale Details',
                        style: AppTypography.headingMedium,
                      ),
                    ],
                  ),
                  IconButton(
                    icon: Icon(PhosphorIcons.x, size: AppDimensions.iconMedium),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.md),

              // Info chips
              Wrap(
                spacing: AppDimensions.sm,
                runSpacing: AppDimensions.xs,
                children: [
                  _buildInfoChip(
                    'Items',
                    '${movements.length}',
                  ),
                  _buildInfoChip(
                    'Total Qty',
                    '${movements.fold(0, (sum, m) => sum + m.quantityChange.abs())}',
                  ),
                  _buildInfoChip(
                    'Date',
                    DateFormat('MMM dd, yyyy HH:mm').format(movements.first.createdAt.toLocal()),
                  ),
                  _buildInfoChip(
                    'User',
                    movements.first.userEmail ?? 'System',
                  ),
                ],
              ),
              const Divider(color: AppColors.border),

              // Products table
              Text(
                'Products',
                style: AppTypography.labelLarge.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppDimensions.sm),
              Flexible(
                child: SingleChildScrollView(
                  child: Table(
                    columnWidths: const {
                      0: FlexColumnWidth(3),
                      1: FixedColumnWidth(50),
                      2: FixedColumnWidth(60),
                    },
                    children: [
                      TableRow(
                        decoration: BoxDecoration(color: AppColors.borderLight),
                        children: [
                          _tableHeader('Product'),
                          _tableHeader('Qty', align: Alignment.center),
                          _tableHeader('Unit', align: Alignment.center),
                        ],
                      ),
                      ...movements.map((m) {
                        final variantName = _extractVariantName(m.notes);
                        return TableRow(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.productName,
                                    style: AppTypography.bodyMedium,
                                  ),
                                  if (variantName != null)
                                    Text(
                                      '($variantName)',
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
                              child: Align(
                                alignment: Alignment.center,
                                child: Text(
                                  '${m.quantityChange.abs()}',
                                  style: AppTypography.bodyMedium.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.error,
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                              child: Align(
                                alignment: Alignment.center,
                                child: Text(
                                  m.movementType.toUpperCase(),
                                  style: AppTypography.bodySmall,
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

  // ─── Type styling helpers ─────────────────────────────────────────────
  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'created':
        return AppColors.primary;
      case 'restock':
        return AppColors.success;
      case 'sale':
        return AppColors.error;
      case 'return':
        return AppColors.info;
      case 'adjustment':
        return AppColors.warning;
      case 'archive':
        return const Color(0xFF7C3AED); // purple
      case 'unarchive':
        return const Color(0xFF06B6D4); // teal/cyan
      default:
        return AppColors.textMuted;
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'created':
        return PhosphorIcons.package;
      case 'restock':
        return PhosphorIcons.plusCircle;
      case 'sale':
        return PhosphorIcons.shoppingCart;
      case 'return':
        return PhosphorIcons.arrowCounterClockwise;
      case 'adjustment':
        return PhosphorIcons.scales;
      case 'archive':
        return PhosphorIcons.archive;
      case 'unarchive':
        return PhosphorIcons.arrowCounterClockwise;
      default:
        return PhosphorIcons.circle;
    }
  }

  Widget _headerCell(String text, {Alignment alignment = Alignment.centerLeft}) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.md,
        vertical: AppDimensions.md,
      ),
      child: Align(
        alignment: alignment,
        child: Text(
          text,
          style: AppTypography.labelLarge.copyWith(
            fontWeight: FontWeight.w600,
            color: const Color(0xFF475569),
            fontSize: 12,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}