// lib/screens/admin/tabs/cashier_status_tab.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Theme
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';
import '../../../models/cashier_status.dart';
import '../../../services/status_service.dart';

class CashierStatusTab extends StatefulWidget {
  const CashierStatusTab({super.key});

  @override
  State<CashierStatusTab> createState() => _CashierStatusTabState();
}

class _CashierStatusTabState extends State<CashierStatusTab> {
  final StatusService _service = StatusService();
  List<CashierStatus> _statuses = [];
  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  bool _isInitialized = false;
  RealtimeChannel? _channel;
  Timer? _debounceTimer;
  String _currentHash = '';
  static const _debounceDuration = Duration(milliseconds: 500);

  // Date filter state
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    if (!_isInitialized) {
      _isInitialized = true;
      _loadStatuses(forceRefresh: true);
      _subscribeToRealtime();
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _channel?.unsubscribe();
    super.dispose();
  }

  // ─── Helper: Compute hash for change detection ──────────────────
  String _computeHash(List<CashierStatus> statuses) {
    final ids = statuses.map((s) => s.id).toList()..sort();
    return ids.join(',');
  }

  // ─── Real-time subscription with debounce ──────────────────────
  void _subscribeToRealtime() {
    final supabase = Supabase.instance.client;
    _channel = supabase
        .channel('public:cashier_status')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'sales',
          callback: (payload) {
            debugPrint('🔄 Cashier status: new sale event');
            _scheduleRefresh();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'profiles',
          callback: (payload) {
            debugPrint('🔄 Cashier status: profile updated (last_login_at / last_activity_at)');
            _scheduleRefresh();
          },
        )
        .subscribe((status, [error]) {
          if (error != null) {
            debugPrint('❌ Cashier status subscription error: $error');
            Future.delayed(const Duration(seconds: 5), () {
              if (mounted && _channel != null) {
                _channel?.subscribe();
              }
            });
          } else {
            debugPrint('✅ Subscribed to sales and profiles for cashier status');
          }
        });
  }

  void _scheduleRefresh() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, () {
      if (mounted) {
        _loadStatuses(forceRefresh: true, showLoading: false, checkHash: true);
      }
    });
  }

  Future<void> _loadStatuses({
    bool forceRefresh = false,
    bool showLoading = true,
    bool checkHash = false,
  }) async {
    if (!forceRefresh && _statuses.isNotEmpty) {
      debugPrint('⏭️ Skipping cashier status load – data already exists');
      return;
    }

    if (!mounted) return;
    if (showLoading) {
      setState(() => _loading = true);
    } else {
      setState(() => _refreshing = true);
    }

    try {
      final fresh = await _service.fetchCashierStatus(selectedDate: _selectedDate);
      final newHash = _computeHash(fresh);

      if (checkHash && _currentHash == newHash) {
        debugPrint('⏭️ No changes in cashier status – skipping rebuild');
        if (mounted) {
          setState(() {
            _loading = false;
            _refreshing = false;
          });
        }
        return;
      }

      _statuses = fresh;
      _currentHash = newHash;
      _error = null;
    } catch (e) {
      debugPrint('❌ Failed to load cashier status: $e');
      _error = e.toString();
      _statuses = [];
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _refreshing = false;
        });
      }
    }
  }

  // ─── Date picker ──────────────────────────────────────────────────
  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      helpText: 'Select Date',
      cancelText: 'Cancel',
      confirmText: 'OK',
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
      _loadStatuses(forceRefresh: true, showLoading: true);
    }
  }

  void _resetToToday() {
    final now = DateTime.now();
    if (_selectedDate != now) {
      setState(() {
        _selectedDate = now;
      });
      _loadStatuses(forceRefresh: true, showLoading: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < AppDimensions.breakpointMobile;
    final padding = AppDimensions.responsivePadding(context);

    final totalCashiers = _statuses.length;
    final activeCashiers = _statuses.where((s) => s.isActive).length;
    final totalRevenueToday = _statuses.fold(0.0, (sum, s) => sum + s.todayRevenue);
    final totalSalesToday = _statuses.fold(0, (sum, s) => sum + s.todaySalesCount);

    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ─── Header with date filter ──────────────────────────────────
          _buildHeader(isSmall),
          const SizedBox(height: AppDimensions.md),

          // ─── Date selector row ──────────────────────────────────────
          _buildDateSelector(isSmall),
          const SizedBox(height: AppDimensions.md),

          // ─── Summary Cards ──────────────────────────────────────────
          _buildSummaryRow(
            context,
            totalCashiers,
            activeCashiers,
            totalSalesToday,
            totalRevenueToday,
            isSmall,
          ),
          const SizedBox(height: AppDimensions.lg),

          // ─── Content ──────────────────────────────────────────────────
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? _buildErrorState()
                    : _statuses.isEmpty
                        ? _buildEmptyState()
                        : RefreshIndicator(
                            onRefresh: () => _loadStatuses(forceRefresh: true, showLoading: false),
                            color: AppColors.primary,
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
                              itemCount: _statuses.length,
                              itemBuilder: (context, index) {
                                final status = _statuses[index];
                                return _buildStatusCard(status, isSmall);
                              },
                            ),
                          ),
          ),
        ],
      ),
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
              padding: const EdgeInsets.all(AppDimensions.sm),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.primaryGradient,
              ),
              child: Icon(
                PhosphorIcons.userList,
                size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Cashier Status',
              style: AppTypography.headingLarge.copyWith(
                fontSize: isSmall ? 18 : 24,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (_statuses.isNotEmpty) ...[
              const SizedBox(width: AppDimensions.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.sm,
                  vertical: AppDimensions.xxs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
                ),
                child: Text(
                  '${_statuses.length} cashiers',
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
        IconButton(
          icon: Icon(
            PhosphorIcons.arrowsClockwise,
            size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
            color: AppColors.textSecondary,
          ),
          onPressed: () => _loadStatuses(forceRefresh: true),
          tooltip: 'Refresh',
        ),
      ],
    );
  }

  // ─── Date Selector ──────────────────────────────────────────────────
  Widget _buildDateSelector(bool isSmall) {
    final dateFormat = DateFormat('EEEE, MMM d, yyyy');
    final isToday = _selectedDate.year == DateTime.now().year &&
        _selectedDate.month == DateTime.now().month &&
        _selectedDate.day == DateTime.now().day;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
        vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(
            PhosphorIcons.calendar,
            size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: AppDimensions.sm),
          Expanded(
            child: Text(
              dateFormat.format(_selectedDate),
              style: AppTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (!isToday)
            TextButton(
              onPressed: _resetToToday,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Today',
                style: AppTypography.labelMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          const SizedBox(width: AppDimensions.xs),
          IconButton(
            icon: Icon(
              PhosphorIcons.caretDown,
              size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
              color: AppColors.textSecondary,
            ),
            onPressed: _selectDate,
            tooltip: 'Select date',
            splashRadius: 20,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
        ],
      ),
    );
  }

  // ─── Summary Row ──────────────────────────────────────────────────
  Widget _buildSummaryRow(
    BuildContext context,
    int totalCashiers,
    int activeCashiers,
    int totalSalesToday,
    double totalRevenueToday,
    bool isSmall,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;
    final padding = AppDimensions.responsivePadding(context);
    final spacing = AppDimensions.md;
    int crossAxisCount;
    if (screenWidth >= AppDimensions.breakpointDesktop) {
      crossAxisCount = 4;
    } else if (screenWidth >= AppDimensions.breakpointTablet) {
      crossAxisCount = 3;
    } else if (screenWidth >= 450) {
      crossAxisCount = 2;
    } else {
      crossAxisCount = 1;
    }
    final availableWidth = screenWidth - padding.horizontal * 2;
    final cardWidth = (availableWidth - spacing * (crossAxisCount - 1)) / crossAxisCount;
    final cardWidthClamped = cardWidth.clamp(120.0, 300.0);

    final cards = [
      _buildSummaryCard(
        'Total Cashiers',
        '$totalCashiers',
        PhosphorIcons.users,
        AppColors.primaryGradient,
        isSmall,
        cardWidthClamped,
      ),
      _buildSummaryCard(
        'Active Now',
        '$activeCashiers',
        PhosphorIcons.userCircle,
        activeCashiers > 0 ? AppColors.successGradient : AppColors.neutralGradient,
        isSmall,
        cardWidthClamped,
      ),
      _buildSummaryCard(
        'Today\'s Sales',
        '$totalSalesToday',
        PhosphorIcons.shoppingCart,
        AppColors.infoGradient,
        isSmall,
        cardWidthClamped,
      ),
      _buildSummaryCard(
        'Today\'s Revenue',
        '₱${totalRevenueToday.toStringAsFixed(2)}',
        PhosphorIcons.coin,
        AppColors.purpleGradient,
        isSmall,
        cardWidthClamped,
      ),
    ];

    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      children: cards,
    );
  }

  // ─── Summary Card ──────────────────────────────────────────────────
  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon,
    Gradient gradient,
    bool isSmall,
    double width,
  ) {
    return SizedBox(
      width: width,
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
                color: Colors.white.withValues(alpha: 0.8),
              ),
              const SizedBox(width: AppDimensions.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.labelMedium.copyWith(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: isSmall ? 10 : 12,
                      ),
                    ),
                    Text(
                      value,
                      style: AppTypography.headingSmall.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: isSmall ? 14 : 18,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Error State ──────────────────────────────────────────────────
  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(AppDimensions.lg),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              PhosphorIcons.warning,
              size: AppDimensions.iconXLarge,
              color: AppColors.error,
            ),
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            'Failed to load status',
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
            onPressed: () => _loadStatuses(forceRefresh: true),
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

  // ─── Empty State ──────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(AppDimensions.lg),
            decoration: BoxDecoration(
              color: AppColors.borderLight.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: Icon(
              PhosphorIcons.userList,
              size: AppDimensions.iconXLarge * 2.5,
              color: AppColors.textMuted.withValues(alpha: 0.4),
            ),
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            'No cashiers found',
            style: AppTypography.headingMedium.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            'Cashier profiles will appear here once they exist.',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // ─── Status Card (ENHANCED) ──────────────────────────────────────
  Widget _buildStatusCard(CashierStatus status, bool isSmall) {
    final isActive = status.isActive;
    final salesCount = status.todaySalesCount;
    final revenue = status.todayRevenue;

    // ─── Status text with date and duration ──────────────────────────
    String statusText;
    Color statusColor;
    String? offlineDateText;
    String? onlineDurationText;

    if (isActive) {
      statusText = '🟢 Active now';
      statusColor = AppColors.success;
      // Show how long they've been online (since last login)
      if (status.lastLogin != null) {
        final duration = DateTime.now().difference(status.lastLogin!);
        onlineDurationText = 'Online for ${_formatDuration(duration)}';
      }
    } else if (status.lastActivity != null) {
      final lastActive = status.lastActivity!;
      // Use 12‑hour format for offline timestamp
      final formattedDate = DateFormat('MMM dd, yyyy h:mm a').format(lastActive);
      final duration = DateTime.now().difference(lastActive);
      offlineDateText = 'Offline since $formattedDate';
      statusText = '⏱️ Offline (${_formatDuration(duration)})';
      statusColor = AppColors.textMuted;
    } else {
      statusText = 'Never logged in';
      statusColor = AppColors.textMuted;
    }

    return Card(
      elevation: AppDimensions.elevationLow,
      shadowColor: AppColors.cardShadow.withValues(alpha: 0.04),
      margin: const EdgeInsets.symmetric(vertical: AppDimensions.xxs),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        side: BorderSide(
          color: isActive ? AppColors.success.withValues(alpha: 0.3) : AppColors.border.withValues(alpha: 0.3),
          width: isActive ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.md,
          vertical: AppDimensions.sm,
        ),
        child: Row(
          children: [
            // ─── Avatar ──────────────────────────────────────────────
            CircleAvatar(
              radius: isSmall ? 20 : 24,
              backgroundColor: AppColors.borderLight,
              backgroundImage: status.avatarUrl != null && status.avatarUrl!.isNotEmpty
                  ? NetworkImage(status.avatarUrl!)
                  : null,
              child: (status.avatarUrl == null || status.avatarUrl!.isEmpty)
                  ? Text(
                      status.displayName.isNotEmpty
                          ? status.displayName[0].toUpperCase()
                          : '?',
                      style: AppTypography.headingMedium.copyWith(
                        fontSize: isSmall ? 16 : 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: AppDimensions.md),

            // ─── Info ──────────────────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status.displayName,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: isSmall ? 14 : 16,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  // Status row with color indicator
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          statusText,
                          style: AppTypography.labelMedium.copyWith(
                            fontWeight: FontWeight.w500,
                            color: statusColor,
                            fontSize: isSmall ? 11 : 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  // ─── Show online duration if active ──────────────────
                  if (onlineDurationText != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      onlineDurationText,
                      style: AppTypography.caption.copyWith(
                        fontSize: isSmall ? 10 : 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                  // ─── Show offline date if available ──────────────────
                  if (offlineDateText != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      offlineDateText,
                      style: AppTypography.caption.copyWith(
                        fontSize: isSmall ? 10 : 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // ─── Metrics ──────────────────────────────────────────────
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.xs,
                      vertical: AppDimensions.xxs,
                    ),
                    decoration: BoxDecoration(
                      color: salesCount > 0
                          ? AppColors.info.withValues(alpha: 0.1)
                          : AppColors.borderLight,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                    ),
                    child: Text(
                      '$salesCount sale${salesCount != 1 ? 's' : ''}',
                      style: AppTypography.labelSmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: salesCount > 0 ? AppColors.info : AppColors.textMuted,
                        fontSize: isSmall ? 9 : 11,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '₱${revenue.toStringAsFixed(2)}',
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.bold,
                      color: revenue > 0 ? AppColors.textPrimary : AppColors.textMuted,
                      fontSize: isSmall ? 13 : 15,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Helper: format duration ──────────────────────────────────────
  String _formatDuration(Duration duration) {
    if (duration.inDays > 0) {
      return '${duration.inDays}d ${duration.inHours % 24}h';
    } else if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m ${duration.inSeconds % 60}s';
    } else {
      return '${duration.inSeconds}s';
    }
  }
}