// lib/screens/admin/tabs/CASHIER_STATUS/WIDGETS/cashier_status_controller.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:retail_pos/models/cashier_session_status.dart';
import 'package:retail_pos/services/status_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CashierStatusController extends ChangeNotifier {
  final StatusService _service = StatusService();

  // Single source of truth – all cashiers (unfiltered)
  List<CashierSessionStatus> _statuses = [];

  bool _loading = false;
  String? _error;
  DateTime _selectedDate = DateTime.now();
  String _searchQuery = '';
  String _statusFilter = 'All';
  bool _showActiveOnly = false;
  String _sortColumn = 'name';
  bool _sortAscending = true;

  // Expanded rows tracking
  final Set<String> _expandedRows = {};

  // Realtime
  RealtimeChannel? _channel;
  Timer? _debounceTimer;
  static const _debounceDuration = Duration(milliseconds: 500);
  String _currentHash = '';

  DateTime? _lastUpdated;
  DateTime? get lastUpdated => _lastUpdated;

  // ─── Getters ──────────────────────────────────────────────────────
  /// Raw (unfiltered) list – used to determine if any cashiers exist.
  List<CashierSessionStatus> get rawStatuses => _statuses;

  /// Filtered and sorted list – used for display in the table.
  List<CashierSessionStatus> get statuses => _filteredAndSorted();

  bool get loading => _loading;
  String? get error => _error;
  DateTime get selectedDate => _selectedDate;
  String get searchQuery => _searchQuery;
  String get statusFilter => _statusFilter;
  bool get showActiveOnly => _showActiveOnly;
  String get sortColumn => _sortColumn;
  bool get sortAscending => _sortAscending;
  Set<String> get expandedRows => _expandedRows;

  // ─── Analytics (computed from raw _statuses) ──────────────────────
  int get totalCashiers => _statuses.length;
  int get onlineCashiers => _statuses.where((s) => s.statusLabel == 'Online').length;
  int get idleCashiers => _statuses.where((s) => s.statusLabel == 'Idle').length;
  int get offlineCashiers =>
      _statuses.where((s) => s.statusLabel == 'Offline' || s.statusLabel == 'Logged Out' || s.statusLabel == 'Never logged in').length;
  double get totalRevenue => _statuses.fold(0.0, (sum, s) => sum + s.todayRevenue);
  int get totalSales => _statuses.fold(0, (sum, s) => sum + s.todaySalesCount);

  Duration get totalWorkingHours {
    Duration total = Duration.zero;
    for (var s in _statuses) {
      if (s.sessionStart != null) {
        final end = s.sessionEnd ?? DateTime.now();
        total += end.difference(s.sessionStart!);
      }
    }
    return total;
  }

  // ─── Constructor ──────────────────────────────────────────────────
  CashierStatusController() {
    _loadStatuses(forceRefresh: true);
    _subscribeRealtime();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _channel?.unsubscribe();
    super.dispose();
  }

  // ─── Internal filtering & sorting ──────────────────────────────────
  List<CashierSessionStatus> _filteredAndSorted() {
    var list = _statuses;

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list.where((s) =>
          s.displayName.toLowerCase().contains(q) ||
          (s.email?.toLowerCase().contains(q) ?? false)).toList();
    }

    if (_statusFilter != 'All') {
      list = list.where((s) => s.statusLabel == _statusFilter).toList();
    }

    if (_showActiveOnly) {
      list = list.where((s) => s.statusLabel == 'Online' || s.statusLabel == 'Idle').toList();
    }

    list.sort((a, b) {
      int compare;
      switch (_sortColumn) {
        case 'name':
          compare = a.displayName.compareTo(b.displayName);
          break;
        case 'status':
          compare = a.statusLabel.compareTo(b.statusLabel);
          break;
        case 'sales':
          compare = a.todaySalesCount.compareTo(b.todaySalesCount);
          break;
        case 'revenue':
          compare = a.todayRevenue.compareTo(b.todayRevenue);
          break;
        case 'lastActivity':
          if (a.lastActivity == null && b.lastActivity == null) compare = 0;
          else if (a.lastActivity == null) compare = 1;
          else if (b.lastActivity == null) compare = -1;
          else compare = a.lastActivity!.compareTo(b.lastActivity!);
          break;
        case 'sessionDuration':
          if (a.sessionStart == null && b.sessionStart == null) compare = 0;
          else if (a.sessionStart == null) compare = 1;
          else if (b.sessionStart == null) compare = -1;
          else {
            final durA = a.sessionDuration ?? DateTime.now().difference(a.sessionStart!);
            final durB = b.sessionDuration ?? DateTime.now().difference(b.sessionStart!);
            compare = durA.compareTo(durB);
          }
          break;
        default:
          compare = 0;
      }
      return _sortAscending ? compare : -compare;
    });

    return list;
  }

  // ─── Data loading ──────────────────────────────────────────────────
  Future<void> _loadStatuses({bool forceRefresh = false, bool showLoading = true}) async {
    if (!forceRefresh && _statuses.isNotEmpty) return;
    if (showLoading) {
      _loading = true;
      notifyListeners();
    }

    try {
      final fresh = await _service.fetchCashierSessionStatus(selectedDate: _selectedDate);
      final newHash = _computeHash(fresh);
      if (newHash == _currentHash && !forceRefresh) {
        if (showLoading) {
          _loading = false;
          notifyListeners();
        }
        return;
      }
      _statuses = fresh;
      _currentHash = newHash;
      _error = null;
      _lastUpdated = DateTime.now();
    } catch (e) {
      _error = e.toString();
      _statuses = [];
    } finally {
      if (showLoading) {
        _loading = false;
      }
      notifyListeners();
    }
  }

  String _computeHash(List<CashierSessionStatus> list) {
    final ids = list.map((s) => s.id).toList()..sort();
    return ids.join(',');
  }

  // ─── Realtime subscription ────────────────────────────────────────
  void _subscribeRealtime() {
    final supabase = Supabase.instance.client;
    _channel = supabase
        .channel('public:cashier_status')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'sales',
          callback: (_) => _scheduleRefresh(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'profiles',
          callback: (_) => _scheduleRefresh(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'cashier_sessions',
          callback: (_) => _scheduleRefresh(),
        )
        .subscribe((status, [error]) {
          if (error != null) {
            Future.delayed(const Duration(seconds: 5), () {
              if (status != 'closed') _channel?.subscribe();
            });
          }
        });
  }

  void _scheduleRefresh() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, () {
      _loadStatuses(forceRefresh: true, showLoading: false);
    });
  }

  // ─── Public API ────────────────────────────────────────────────────
  void setDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    if (_selectedDate == normalized) return;
    _selectedDate = normalized;
    _loadStatuses(forceRefresh: true);
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setStatusFilter(String filter) {
    _statusFilter = filter;
    notifyListeners();
  }

  void toggleActiveOnly() {
    _showActiveOnly = !_showActiveOnly;
    notifyListeners();
  }

  void setSort(String column, bool ascending) {
    _sortColumn = column;
    _sortAscending = ascending;
    notifyListeners();
  }

  void toggleExpanded(String id) {
    if (_expandedRows.contains(id)) {
      _expandedRows.remove(id);
    } else {
      _expandedRows.add(id);
    }
    notifyListeners();
  }

  Future<void> refresh() => _loadStatuses(forceRefresh: true, showLoading: true);

  void clearError() {
    _error = null;
    notifyListeners();
  }
}