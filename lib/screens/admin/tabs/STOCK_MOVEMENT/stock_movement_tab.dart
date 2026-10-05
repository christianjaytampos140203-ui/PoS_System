// lib/screens/admin/tabs/STOCK_MOVEMENT/stock_movement_tab.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Theme
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';
import '../../../../theme/app_dimensions.dart';

// Models & Services
import '../../../../models/stock_movement.dart';
import '../../../../models/movement_group.dart';
import '../../../../services/stock_movement_service.dart';
import '../../../../services/user_service.dart';
import '../../../../providers/auth_provider.dart';
import '../../../../providers/notification_provider.dart';

// Widgets
import 'widgets/movement_card.dart';
import 'widgets/movement_detail_dialog.dart';
import 'widgets/movement_skeleton.dart';
import 'widgets/movement_filter_bar.dart';

class StockMovementsTab extends StatefulWidget {
  const StockMovementsTab({super.key});

  @override
  StockMovementsTabState createState() => StockMovementsTabState();
}

class StockMovementsTabState extends State<StockMovementsTab> {
  final StockMovementService _service = StockMovementService();
  List<MovementGroup> _allGroups = [];
  List<MovementGroup> _filteredGroups = [];
  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  bool _isInitialized = false;
  bool _hasUpdatedViewTimestamp = false;

  // ─── Filter state (managed by MovementFilterBar) ──────────────────
  MovementFilterState _filterState = const MovementFilterState();

  // ─── Summary collapse state ──────────────────────────────────────────
  bool _showSummary = true;

  // Expansion state: keyed by group index
  final Set<int> _expandedGroups = {};

  RealtimeChannel? _realtimeChannel;
  Timer? _debounceTimer;
  String _currentHash = '';
  static const _debounceDuration = Duration(milliseconds: 500);

  // ─── Timeline cache for dialogs ───────────────────────────────────
  final Map<String, List<StockMovement>> _timelineCache = {};
  final Map<String, bool> _timelineLoading = {};

  @override
  void initState() {
    super.initState();
    if (!_isInitialized) {
      _isInitialized = true;
      _loadGroups(showLoading: true, forceRefresh: true);
      _subscribeToRealtime();
    }
  }

  // ─── Public method for parent to call when tab is selected ──────
  void onTabSelected() {
    _updateViewTimestampAndResetBadge();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _realtimeChannel?.unsubscribe();
    super.dispose();
  }

  // ─── Helper: Compute hash for change detection ──────────────────
  String _computeHash(List<MovementGroup> groups) {
    final ids = groups.expand((g) => g.movements.map((m) => m.id)).toList()..sort();
    return ids.join(',');
  }

  // ─── Real-time subscription with debounce ──────────────────────
  void _subscribeToRealtime() {
    final supabase = Supabase.instance.client;
    _realtimeChannel = supabase
        .channel('public:stock_movements')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'stock_movements',
          callback: (_) => _scheduleRefresh(),
        )
        .subscribe((status, [error]) {
          if (error != null) {
            Future.delayed(const Duration(seconds: 5), () {
              if (mounted && _realtimeChannel != null) {
                _realtimeChannel?.subscribe();
              }
            });
          }
        });
  }

  void _scheduleRefresh() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, () {
      if (mounted) {
        _loadGroups(showLoading: false, forceRefresh: true, checkHash: true);
      }
    });
  }

  // ─── Update view timestamp and reset badge ──────────────────────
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

    await _service.refreshBadgeForCurrentUser();
  }

  // ─── Load grouped movements ─────────────────────────────────────
  Future<void> _loadGroups({
    bool showLoading = true,
    bool forceRefresh = false,
    bool checkHash = false,
  }) async {
    if (!forceRefresh && _allGroups.isNotEmpty) {
      return;
    }

    if (!mounted) return;
    if (showLoading) {
      setState(() => _loading = true);
    } else {
      setState(() => _refreshing = true);
    }

    try {
      final fresh = await _service.fetchGroupedMovements();

      if (checkHash) {
        final newHash = _computeHash(fresh);
        if (_currentHash == newHash) {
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

      _allGroups = fresh;
      _error = null;
      _applyFilters();
    } catch (e) {
      _error = e.toString();
      _allGroups = [];
      _filteredGroups = [];
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _refreshing = false;
        });
      }
    }
  }

  // ─── Apply filters using the MovementFilterState ────────────────
  void _applyFilters() {
    final query = _filterState.searchQuery.trim();
    final type = _filterState.movementType;
    final from = _filterState.startDate;
    final to = _filterState.endDate;
    final sign = _filterState.quantitySign;

    _filteredGroups = _allGroups.where((group) {
      return group.matchesFilter(
        searchQuery: query.isEmpty ? null : query,
        movementType: type,
        fromDate: from,
        toDate: to,
        quantitySign: sign,
        hasNotes: false,
      );
    }).toList();

    setState(() {});
  }

  // ─── Called when filter bar changes ─────────────────────────────
  void _onFilterChanged(MovementFilterState newState) {
    setState(() {
      _filterState = newState;
    });
    _applyFilters();
  }

  void _clearFilters() {
    setState(() {
      _filterState = const MovementFilterState();
      _expandedGroups.clear();
    });
    _applyFilters();
  }

  // ─── Summary stats from filtered groups ──────────────────────────
  Map<String, dynamic> _getSummaryStats(List<MovementGroup> groups) {
    int additions = 0;
    int deductions = 0;
    int count = 0;
    int adjustments = 0;
    int archives = 0;
    for (final group in groups) {
      for (final m in group.movements) {
        count++;
        final change = m.quantityChange;
        if (change > 0) additions += change;
        else if (change < 0) deductions += change.abs();
        if (m.movementType == 'adjustment') adjustments++;
        if (m.movementType == 'archive') archives++;
      }
    }
    return {
      'additions': additions,
      'deductions': deductions,
      'net': additions - deductions,
      'count': count,
      'adjustments': adjustments,
      'archives': archives,
    };
  }

  // ─── Timeline fetching ──────────────────────────────────────────
  Future<void> _loadTimeline(String productId) async {
    if (_timelineCache.containsKey(productId)) return;
    setState(() {
      _timelineLoading[productId] = true;
    });
    try {
      final movements = await _service.fetchProductMovements(productId);
      setState(() {
        _timelineCache[productId] = movements;
        _timelineLoading[productId] = false;
      });
    } catch (e) {
      setState(() {
        _timelineCache[productId] = [];
        _timelineLoading[productId] = false;
      });
    }
  }

  // ─── Open Detail Dialog ─────────────────────────────────────────
  Future<void> _openMovementDetail(StockMovement movement) async {
    final productId = movement.productId;
    if (!_timelineCache.containsKey(productId)) {
      await _loadTimeline(productId);
    }
    final timeline = _timelineCache[productId] ?? [];
    final isLoading = _timelineLoading[productId] ?? false;

    showDialog(
      context: context,
      builder: (context) => MovementDetailDialog(
        movement: movement,
        timelineMovements: timeline,
        isLoadingTimeline: isLoading,
      ),
    );
  }

  // ─── Build ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < AppDimensions.breakpointMobile;
    final stats = _getSummaryStats(_filteredGroups);

    return Padding(
      padding: AppDimensions.responsivePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(isSmall),
          const SizedBox(height: AppDimensions.md),

          // ─── Collapsible Summary Section ──────────────────────────
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: _showSummary ? 1.0 : 0.0,
              child: _showSummary
                  ? _buildSummarySection(stats, isSmall)
                  : const SizedBox.shrink(),
            ),
          ),
          if (_showSummary) const SizedBox(height: AppDimensions.md),

          // ─── Filter Bar ──────────────────────────────────────────────
          MovementFilterBar(
            initialFilter: _filterState,
            onFilterChanged: _onFilterChanged,
            onClear: _clearFilters,
          ),
          const SizedBox(height: AppDimensions.md),

          Expanded(
            child: _loading
                ? _buildLoadingState(isSmall)
                : _error != null
                    ? _buildErrorState()
                    : Stack(
                        children: [
                          RefreshIndicator(
                            onRefresh: () => _loadGroups(showLoading: false, forceRefresh: true),
                            color: AppColors.primary,
                            child: _filteredGroups.isEmpty
                                ? _buildEmptyState()
                                : ListView.builder(
                                    padding: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
                                    itemCount: _filteredGroups.length,
                                    itemBuilder: (context, index) {
                                      final group = _filteredGroups[index];
                                      final isExpanded = _expandedGroups.contains(index);
                                      return _buildGroupCard(
                                        group,
                                        index,
                                        isExpanded,
                                        isSmall,
                                        onToggle: () => _toggleGroup(index),
                                      );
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

  // ─── Group toggle ────────────────────────────────────────────────
  void _toggleGroup(int index) {
    setState(() {
      if (_expandedGroups.contains(index)) {
        _expandedGroups.remove(index);
      } else {
        _expandedGroups.add(index);
      }
    });
  }

  // ─── Build a single group card ──────────────────────────────────
  Widget _buildGroupCard(MovementGroup group, int index, bool isExpanded, bool isSmall, {required VoidCallback onToggle}) {
    final borderColor = group.referenceId != null ? AppColors.primary : AppColors.textMuted;
    final itemCount = group.totalItemCount;

    return Card(
      elevation: isExpanded ? AppDimensions.elevationLow : 0,
      margin: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        side: BorderSide(
          color: isExpanded ? AppColors.primary.withValues(alpha: 0.3) : AppColors.border.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          // ─── Header ──────────────────────────────────────────────
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
                vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                border: Border(
                  left: BorderSide(color: borderColor, width: 4),
                ),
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
                      size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          group.displayTitle,
                          style: AppTypography.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: isSmall ? 14 : 16,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Row(
                          children: [
                            Text(
                              'Cashier: ${group.cashierName}',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: isSmall ? 10 : 12,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (group.saleDate != null)
                              Text(
                                DateFormat('MMM dd, HH:mm').format(group.saleDate!),
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: isSmall ? 10 : 12,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.info.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$itemCount items',
                      style: AppTypography.labelSmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.info,
                        fontSize: isSmall ? 10 : 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  if (group.saleTotal != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text(
                        '₱${group.saleTotal!.toStringAsFixed(2)}',
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                          fontSize: isSmall ? 14 : 16,
                        ),
                      ),
                    ),
                  AnimatedRotation(
                    duration: const Duration(milliseconds: 250),
                    turns: isExpanded ? 0.5 : 0,
                    child: Icon(
                      PhosphorIcons.caretDown,
                      size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // ─── Expanded content ──────────────────────────────────
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            child: isExpanded
                ? Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
                      vertical: AppDimensions.sm,
                    ),
                    child: Column(
                      children: group.movements.map((movement) {
                        return MovementCard(
                          movement: movement,
                          onTap: () => _openMovementDetail(movement),
                          compact: true,
                        );
                      }).toList(),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  // ─── Header ────────────────────────────────────────────────────────
  Widget _buildHeader(bool isSmall) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Left: Icon + Title + Eye Toggle
        Row(
          children: [
            Icon(
              PhosphorIcons.clock,
              size: isSmall ? AppDimensions.iconMedium : AppDimensions.iconLarge,
              color: AppColors.textPrimary,
            ),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Stock',
              style: AppTypography.headingLarge.copyWith(
                fontSize: isSmall ? 18 : 24,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            // ─── Eye toggle button ──────────────────────────────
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
        // Right: Refresh only
        Row(
          children: [
            IconButton(
              icon: Icon(
                PhosphorIcons.arrowsClockwise,
                size: isSmall ? 18 : 24,
                color: AppColors.textSecondary,
              ),
              onPressed: () => _loadGroups(showLoading: false, forceRefresh: true),
              tooltip: 'Refresh',
            ),
          ],
        ),
      ],
    );
  }

  // ─── Summary Section (single horizontal line) ────────────────────
  Widget _buildSummarySection(Map<String, dynamic> stats, bool isSmall) {
    final net = stats['net'] as int;
    final netColor = net > 0 ? AppColors.success : (net < 0 ? AppColors.error : AppColors.textMuted);

    final items = [
      _SummaryItem(
        title: 'Total Changes',
        value: '${stats['count']}',
        icon: PhosphorIcons.list,
        color: AppColors.primary,
      ),
      _SummaryItem(
        title: 'Stock Added',
        value: '+${stats['additions']}',
        icon: PhosphorIcons.plusCircle,
        color: AppColors.success,
      ),
      _SummaryItem(
        title: 'Stock Removed',
        value: '-${stats['deductions']}',
        icon: PhosphorIcons.minusCircle,
        color: AppColors.error,
      ),
      _SummaryItem(
        title: 'Net Stock',
        value: '${net >= 0 ? '+' : ''}$net',
        icon: PhosphorIcons.arrowsLeftRight,
        color: netColor,
      ),
      _SummaryItem(
        title: 'Adjustments',
        value: '${stats['adjustments']}',
        icon: PhosphorIcons.scales,
        color: AppColors.warning,
      ),
      _SummaryItem(
        title: 'Archived',
        value: '${stats['archives']}',
        icon: PhosphorIcons.archive,
        color: AppColors.primaryLight,
      ),
    ];

    // Determine card width based on screen size
    final cardWidth = isSmall ? 130.0 : 160.0;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: items.map((item) {
          return Padding(
            padding: const EdgeInsets.only(right: AppDimensions.sm),
            child: SizedBox(
              width: cardWidth,
              child: _buildSummaryCard(item, isSmall),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── Summary Card ──────────────────────────────────────────────────
  Widget _buildSummaryCard(_SummaryItem item, bool isSmall) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.4), width: 0.5),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
          horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(
              item.icon,
              size: isSmall ? AppDimensions.iconSmall : 20,
              color: item.color.withValues(alpha: 0.6),
            ),
            const SizedBox(width: AppDimensions.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.value,
                    style: AppTypography.headingSmall.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: isSmall ? 16 : 20,
                      color: AppColors.textPrimary,
                      height: 1.1,
                    ),
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                  ),
                  Text(
                    item.title,
                    style: AppTypography.labelMedium.copyWith(
                      fontSize: isSmall ? 9 : 11,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Loading State ──────────────────────────────────────────────
  Widget _buildLoadingState(bool isSmall) {
    return const MovementSkeleton();
  }

  // ─── Error State ──────────────────────────────────────────────────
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
            onPressed: () => _loadGroups(showLoading: true, forceRefresh: true),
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

  // ─── Empty State ──────────────────────────────────────────────────
  Widget _buildEmptyState() {
    final hasFilters = !_filterState.isDefault;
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
}

// ─── Helper class for summary items ────────────────────────────────
class _SummaryItem {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  _SummaryItem({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });
}