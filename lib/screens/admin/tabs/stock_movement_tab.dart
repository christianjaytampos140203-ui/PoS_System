// lib/screens/admin/tabs/stock_movement_tab.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';

// Theme
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';

// Models & Services
import '../../../models/stock_movement.dart';
import '../../../services/stock_movement_service.dart';
import '../../../services/user_service.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/notification_provider.dart';

class StockMovementsTab extends StatefulWidget {
  const StockMovementsTab({super.key});

  @override
  StockMovementsTabState createState() => StockMovementsTabState();
}

class StockMovementsTabState extends State<StockMovementsTab> {
  final StockMovementService _service = StockMovementService();
  List<StockMovement> _allMovements = [];
  List<StockMovement> _filteredMovements = [];
  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  bool _isInitialized = false;
  bool _hasUpdatedViewTimestamp = false;
  final TextEditingController _searchController = TextEditingController();

  DateTime? _startDate;
  DateTime? _endDate;
  String? _selectedType;

  RealtimeChannel? _realtimeChannel;
  bool _realtimeSubscribed = false;
  Timer? _debounceTimer;
  String _currentHash = '';
  static const _debounceDuration = Duration(milliseconds: 500);

  final List<String> _movementTypes = [
    'created',
    'restock',
    'sale',
    'return',
    'adjustment',
    'archive',
    'unarchive',
  ];

  // ─── Date formatters ───────────────────────────────────────────────
  static final DateFormat _dateTimeFormatter = DateFormat('MMM dd, yyyy h:mm a');
  static final DateFormat _timeFormatter = DateFormat('MMM dd, h:mm a');
  static final DateFormat _dayFormatter = DateFormat('MMM dd, yyyy');

  @override
  void initState() {
    super.initState();
    if (!_isInitialized) {
      _isInitialized = true;
      _loadMovements(showLoading: true, forceRefresh: true);
      _subscribeToRealtime();
    }
  }

  // ─── Public method for parent to call when tab is selected ──────────
  void onTabSelected() {
    _updateViewTimestampAndResetBadge();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _realtimeChannel?.unsubscribe();
    _searchController.dispose();
    super.dispose();
  }

  // ─── Helper: Compute hash for change detection ──────────────────
  String _computeHash(List<StockMovement> movements) {
    final ids = movements.map((m) => m.id).toList()..sort();
    return ids.join(',');
  }

  // ─── Real-time subscription with debounce ────────────────────────────
  void _subscribeToRealtime() {
    final supabase = Supabase.instance.client;
    _realtimeChannel = supabase
        .channel('public:stock_movements')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'stock_movements',
          callback: (payload) {
            debugPrint('🔄 Stock movement real-time event: ${payload.eventType}');
            _scheduleRefresh();
          },
        )
        .subscribe((status, [error]) {
          if (error != null) {
            debugPrint('❌ Stock movements real-time error: $error');
            _realtimeSubscribed = false;
            Future.delayed(const Duration(seconds: 5), () {
              if (mounted && _realtimeChannel != null) {
                debugPrint('🔄 Retrying real-time subscription...');
                _realtimeChannel?.subscribe();
              }
            });
          } else {
            debugPrint('✅ Subscribed to stock_movements real-time');
            _realtimeSubscribed = true;
          }
        });
  }

  void _scheduleRefresh() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, () {
      if (mounted) {
        _loadMovements(showLoading: false, forceRefresh: true, checkHash: true);
      }
    });
  }

  // ─── Update view timestamp and reset badge ──────────────────────────
  Future<void> _updateViewTimestampAndResetBadge() async {
    if (_hasUpdatedViewTimestamp) return;
    _hasUpdatedViewTimestamp = true;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.user;
    if (user == null) return;

    final userService = UserService();
    await userService.updateLastViewedStockMovements(user.id);

    final notificationProvider = Provider.of<NotificationProvider>(context, listen: false);
    notificationProvider.reset('Stock');

    // FIX: Use a service instance with the provider to refresh the badge
    final movementService = StockMovementService(notificationProvider);
    await movementService.refreshBadgeForCurrentUser();
  }

  Future<void> _loadMovements({
    bool showLoading = true,
    bool forceRefresh = false,
    bool checkHash = false,
  }) async {
    if (!forceRefresh && _allMovements.isNotEmpty) {
      debugPrint('⏭️ Skipping movements load – data already exists');
      return;
    }

    if (!mounted) return;
    if (showLoading) {
      setState(() => _loading = true);
    } else {
      setState(() => _refreshing = true);
    }

    try {
      final fresh = await _service.fetchStockMovements();

      if (checkHash) {
        final newHash = _computeHash(fresh);
        if (_currentHash == newHash) {
          debugPrint('⏭️ No changes in stock movements – skipping reload');
          if (mounted) {
            setState(() {
              _loading = false;
              _refreshing = false;
            });
          }
          return;
        }
        _currentHash = newHash;
      }

      _allMovements = fresh;
      _currentHash = _computeHash(fresh);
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

  // ─── Group sales by reference_id ──────────────────────────────────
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
      final key = (sale.referenceId != null && sale.referenceId!.isNotEmpty)
          ? sale.referenceId!
          : 'sale-${sale.id}';
      groupedSales.putIfAbsent(key, () => []).add(sale);
    }

    final result = <Map<String, dynamic>>[];

    for (final entry in groupedSales.entries) {
      final items = entry.value;
      final first = items.first;
      final orderId = first.referenceId?.isNotEmpty == true
          ? first.referenceId!
          : null;

      String orderLabel;
      if (orderId != null) {
        final shortId = orderId.length >= 8 ? orderId.substring(0, 8).toUpperCase() : orderId.toUpperCase();
        orderLabel = 'Order #$shortId';
      } else {
        final shortId = first.id.length >= 8 ? first.id.substring(0, 8).toUpperCase() : first.id.toUpperCase();
        orderLabel = 'Sale #$shortId';
      }

      result.add({
        'isGrouped': true,
        'orderLabel': orderLabel,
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
      if (m.movementType.toLowerCase() == 'sale') continue;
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

  String? _extractVariantName(String? notes) {
    if (notes == null) return null;
    final regex = RegExp(r'[Vv]ariant:?\s*([^,;]+)');
    final match = regex.firstMatch(notes);
    if (match != null) {
      return match.group(1)?.trim();
    }
    if (notes.toLowerCase().contains('variant')) {
      return 'Variant';
    }
    return null;
  }

  // ─── UI Helpers ──────────────────────────────────────────────────────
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
        return AppColors.primaryLight;
      case 'unarchive':
        return AppColors.info;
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

  // ─── Build ────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final stats = _getSummaryStats(_filteredMovements);
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < AppDimensions.breakpointMobile;

    final groupedData = _groupSaleMovements(_filteredMovements);

    return Padding(
      padding: AppDimensions.responsivePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(isSmall, groupedData),
          const SizedBox(height: AppDimensions.md),
          _buildSummaryCards(stats, isSmall),
          const SizedBox(height: AppDimensions.lg),
          _buildFilterBar(isSmall),
          const SizedBox(height: AppDimensions.lg),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? _buildErrorState()
                    : Stack(
                        children: [
                          RefreshIndicator(
                            onRefresh: () => _loadMovements(showLoading: false, forceRefresh: true),
                            color: AppColors.primary,
                            child: groupedData.isEmpty
                                ? _buildEmptyState()
                                : ListView.builder(
                                    padding: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
                                    itemCount: groupedData.length,
                                    itemBuilder: (context, index) {
                                      final data = groupedData[index];
                                      if (data['isGrouped'] == true) {
                                        return _buildGroupedSaleCard(data, isSmall);
                                      } else {
                                        final movement = data['movement'] as StockMovement;
                                        return _buildMovementCard(movement, isSmall);
                                      }
                                    },
                                  ),
                          ),
                          if (_refreshing)
                            const Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              child: LinearProgressIndicator(
                                backgroundColor: Colors.transparent,
                                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                                minHeight: 3,
                              ),
                            ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  // ─── Header ──────────────────────────────────────────────────────────
  Widget _buildHeader(bool isSmall, List<Map<String, dynamic>> groupedData) {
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
                PhosphorIcons.clockCounterClockwise,
                size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                color: AppColors.textLight,
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Stock Movements',
                  style: AppTypography.headingLarge.copyWith(
                    fontSize: isSmall ? 18 : 24,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (groupedData.isNotEmpty)
                  Text(
                    '${groupedData.length} records',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: isSmall ? 11 : 13,
                    ),
                  ),
              ],
            ),
          ],
        ),
        Row(
          children: [
            IconButton(
              icon: Icon(
                PhosphorIcons.arrowsClockwise,
                size: isSmall ? 18 : 24,
                color: AppColors.textSecondary,
              ),
              onPressed: () => _loadMovements(showLoading: false, forceRefresh: true),
              tooltip: 'Refresh',
            ),
            if (_startDate != null || _endDate != null || _selectedType != null)
              TextButton.icon(
                onPressed: _clearFilters,
                icon: Icon(PhosphorIcons.x, size: isSmall ? 14 : 16, color: AppColors.error),
                label: Text(
                  'Clear',
                  style: AppTypography.labelMedium.copyWith(
                    fontSize: isSmall ? 11 : 13,
                    color: AppColors.error,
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
    );
  }

  // ─── Summary Cards ─────────────────────────────────────────────────
  Widget _buildSummaryCards(Map<String, dynamic> stats, bool isSmall) {
    return Wrap(
      spacing: AppDimensions.md,
      runSpacing: AppDimensions.md,
      children: [
        _buildSummaryCard(
          'Total Additions',
          '+${stats['additions']}',
          PhosphorIcons.plusCircle,
          AppColors.successGradient,
          isSmall,
        ),
        _buildSummaryCard(
          'Total Deductions',
          '-${stats['deductions']}',
          PhosphorIcons.minusCircle,
          AppColors.errorGradient,
          isSmall,
        ),
        _buildSummaryCard(
          'Net Change',
          '${stats['net'] >= 0 ? '+' : ''}${stats['net']}',
          PhosphorIcons.arrowsLeftRight,
          stats['net'] >= 0 ? AppColors.infoGradient : AppColors.warningGradient,
          isSmall,
        ),
        _buildSummaryCard(
          'Total Records',
          '${stats['count']}',
          PhosphorIcons.list,
          AppColors.purpleGradient,
          isSmall,
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Gradient gradient, bool isSmall) {
    return SizedBox(
      width: isSmall ? 150 : 200,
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
            vertical: AppDimensions.sm,
            horizontal: AppDimensions.sm,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                color: AppColors.textLight.withValues(alpha: 0.8),
              ),
              const SizedBox(width: AppDimensions.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.labelMedium.copyWith(
                      color: AppColors.textLight.withValues(alpha: 0.7),
                      fontSize: isSmall ? 10 : 12,
                    ),
                  ),
                  Text(
                    value,
                    style: AppTypography.headingSmall.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textLight,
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

  // ─── Filter Bar ─────────────────────────────────────────────────────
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
                const SizedBox(height: AppDimensions.sm),
                Row(
                  children: [
                    Expanded(child: _buildTypeDropdown(isSmall)),
                    const SizedBox(width: AppDimensions.md),
                    Expanded(child: _buildDateRangeButton(isSmall)),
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
                    color: AppColors.surfaceVariant,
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
    );
  }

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
                icon: Icon(PhosphorIcons.x, size: AppDimensions.iconSmall, color: AppColors.textMuted),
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
          color: AppColors.textMuted,
        ),
      ),
      onChanged: (_) => _applyFilters(),
    );
  }

  Widget _buildTypeDropdown(bool isSmall) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.3)),
      ),
      child: DropdownButton<String>(
        value: _selectedType,
        hint: Row(
          children: [
            Icon(PhosphorIcons.list, size: isSmall ? 14 : 16, color: AppColors.textSecondary),
            const SizedBox(width: 4),
            Text(
              'Type',
              style: AppTypography.bodySmall.copyWith(
                fontSize: isSmall ? 11 : 12,
                color: AppColors.textSecondary,
              ),
            ),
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
        icon: Icon(PhosphorIcons.caretDown, size: isSmall ? 14 : 16, color: AppColors.textSecondary),
        style: AppTypography.bodyMedium.copyWith(
          fontSize: isSmall ? 12 : 14,
          color: AppColors.textPrimary,
        ),
        dropdownColor: AppColors.surface,
        elevation: AppDimensions.elevationLow.toInt(),
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
      ),
    );
  }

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
            ? '${_dayFormatter.format(_startDate!)} → ${_dayFormatter.format(_endDate!)}'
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

  // ─── Error State ────────────────────────────────────────────────────
  Widget _buildErrorState() {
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
            'Failed to load movements',
            style: AppTypography.headingMedium.copyWith(
              color: AppColors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            _error ?? 'Unknown error',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppDimensions.md),
          ElevatedButton(
            onPressed: () => _loadMovements(showLoading: true, forceRefresh: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textLight,
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  // ─── Empty State ────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    final hasFilters = _searchController.text.isNotEmpty ||
        _startDate != null ||
        _endDate != null ||
        _selectedType != null;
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
              PhosphorIcons.clockCounterClockwise,
              size: 80,
              color: AppColors.textMuted.withValues(alpha: 0.4),
            ),
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            hasFilters ? 'No movements match your filters.' : 'No stock movements recorded.',
            style: AppTypography.headingMedium.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            hasFilters
                ? 'Try adjusting your search or filters.'
                : 'Stock movements will appear here when products are added, sold, or adjusted.',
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

  // ─── Movement Card (Individual) ────────────────────────────────────
  Widget _buildMovementCard(StockMovement movement, bool isSmall) {
    final isAddition = movement.isAddition;
    final typeColor = _getTypeColor(movement.movementType);
    final typeIcon = _getTypeIcon(movement.movementType);
    final variantName = _extractVariantName(movement.notes);

    String qtyText;
    Color qtyColor;
    if (movement.movementType == 'adjustment' &&
        movement.quantityChange == 0 &&
        (movement.notes?.contains('Price:') ?? false)) {
      final priceMatch = RegExp(r'Price: ₱([\d.]+) → ₱([\d.]+)').firstMatch(movement.notes ?? '');
      if (priceMatch != null) {
        qtyText = '₱${priceMatch.group(1)} → ₱${priceMatch.group(2)}';
        qtyColor = AppColors.info;
      } else {
        qtyText = '0';
        qtyColor = AppColors.textMuted;
      }
    } else {
      qtyText = '${isAddition ? '+' : ''}${movement.quantityChange}';
      qtyColor = isAddition ? AppColors.success : AppColors.error;
    }

    return Card(
      elevation: AppDimensions.elevationLow,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
      margin: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.md,
          vertical: AppDimensions.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: typeColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    typeIcon,
                    size: isSmall ? 14 : 18,
                    color: typeColor,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        movement.productName,
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: isSmall ? 13 : 14,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (variantName != null)
                        Text(
                          '($variantName)',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w500,
                            fontSize: isSmall ? 10 : 11,
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: typeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                  ),
                  child: Text(
                    movement.typeDisplay,
                    style: AppTypography.labelSmall.copyWith(
                      fontWeight: FontWeight.w600,
                      color: typeColor,
                      fontSize: isSmall ? 9 : 10,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  qtyText,
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: qtyColor,
                    fontSize: isSmall ? 14 : 16,
                  ),
                ),
                Row(
                  children: [
                    Text(
                      _timeFormatter.format(movement.createdAt.toLocal()),
                      style: AppTypography.caption.copyWith(
                        fontSize: isSmall ? 10 : 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Tooltip(
                      message: movement.userEmail ?? 'System',
                      child: Text(
                        movement.userEmail ?? 'System',
                        style: AppTypography.caption.copyWith(
                          fontSize: isSmall ? 10 : 11,
                          color: AppColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── Grouped Sale Card ─────────────────────────────────────────────
  Widget _buildGroupedSaleCard(Map<String, dynamic> data, bool isSmall) {
    final orderLabel = data['orderLabel'];
    final movements = data['movements'] as List<StockMovement>;
    final totalQty = data['totalQuantity'];
    final date = data['date'];
    final userEmail = data['userEmail'];
    final productNames = data['productNames'];

    return Card(
      elevation: AppDimensions.elevationLow,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
      margin: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        side: BorderSide(
          color: AppColors.error.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.md,
          vertical: AppDimensions.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    PhosphorIcons.shoppingCart,
                    size: 18,
                    color: AppColors.error,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: Text(
                    orderLabel,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: isSmall ? 13 : 14,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                  ),
                  child: Text(
                    'SALE',
                    style: AppTypography.labelSmall.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.error,
                      fontSize: isSmall ? 9 : 10,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    productNames,
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: isSmall ? 11 : 12,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '-$totalQty',
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.error,
                    fontSize: isSmall ? 14 : 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Text(
                  _timeFormatter.format(date.toLocal()),
                  style: AppTypography.caption.copyWith(
                    fontSize: isSmall ? 10 : 11,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Tooltip(
                  message: userEmail ?? 'System',
                  child: Text(
                    userEmail ?? 'System',
                    style: AppTypography.caption.copyWith(
                      fontSize: isSmall ? 10 : 11,
                      color: AppColors.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
                const Spacer(),
                Text(
                  '${movements.length} item${movements.length > 1 ? 's' : ''}',
                  style: AppTypography.caption.copyWith(
                    fontSize: isSmall ? 10 : 11,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                IconButton(
                  icon: Icon(
                    PhosphorIcons.eye,
                    size: isSmall ? 16 : 18,
                    color: AppColors.info,
                  ),
                  onPressed: () {
                    _showSaleDetailsDialog(context, orderLabel, movements);
                  },
                  tooltip: 'View order details',
                  splashRadius: 18,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── Sale Details Dialog ──────────────────────────────────────────
  void _showSaleDetailsDialog(
    BuildContext context,
    String orderLabel,
    List<StockMovement> movements,
  ) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
        ),
        child: Container(
          width: 500,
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
                      Icon(
                        PhosphorIcons.shoppingCart,
                        color: AppColors.error,
                        size: AppDimensions.iconMedium,
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Text(
                        orderLabel,
                        style: AppTypography.headingMedium.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: Icon(PhosphorIcons.x, size: AppDimensions.iconMedium, color: AppColors.textSecondary),
                    onPressed: () => Navigator.pop(context),
                    tooltip: 'Close',
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.md),
              Wrap(
                spacing: AppDimensions.sm,
                runSpacing: AppDimensions.xs,
                children: [
                  _buildInfoChip('Items', '${movements.length}'),
                  _buildInfoChip(
                    'Total Qty',
                    '${movements.fold(0, (sum, m) => sum + m.quantityChange.abs())}',
                  ),
                  _buildInfoChip(
                    'Date',
                    _dateTimeFormatter.format(movements.first.createdAt.toLocal()),
                  ),
                  _buildInfoChip('User', movements.first.userEmail ?? 'System'),
                ],
              ),
              const Divider(color: AppColors.border),
              const SizedBox(height: AppDimensions.sm),
              Text(
                'Products',
                style: AppTypography.labelLarge.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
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
                        decoration: BoxDecoration(color: AppColors.surfaceVariant),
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

  // ─── Helper Widgets ──────────────────────────────────────────────────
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
}