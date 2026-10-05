// lib/providers/sales_provider.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/sale_service.dart';
import '../models/sale.dart';
import '../utils/logger.dart';

class SalesProvider extends ChangeNotifier {
  final SaleService _service = SaleService();
  List<Sale> _sales = [];
  List<Map<String, dynamic>> _salesDetails = [];
  bool _isLoading = false;
  String? _error;
  RealtimeChannel? _channel;
  Timer? _debounceTimer;
  String _currentSalesHash = '';
  static const _debounceDuration = Duration(milliseconds: 300); // NEW: debounce
  static const _loadingTimeout = Duration(seconds: 30);

  List<Sale> get sales => _sales;
  List<Map<String, dynamic>> get salesDetails => _salesDetails;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // ─── Loading state helpers ────────────────────────────────────────
  bool get isFirstLoad => _isLoading && _sales.isEmpty;
  bool get isRefreshing => _isLoading && _sales.isNotEmpty;
  bool get hasData => _sales.isNotEmpty;
  bool get isEmpty => !_isLoading && _sales.isEmpty;

  double get totalRevenue => _sales.fold(0.0, (sum, sale) => sum + sale.total);

  double get todaySales {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return _sales
        .where((sale) => sale.createdAt.isAfter(today) || sale.createdAt.isAtSameMomentAs(today))
        .fold(0.0, (sum, sale) => sum + sale.total);
  }

  List<Map<String, dynamic>> get last7DaysSales {
    final now = DateTime.now();
    final sevenDaysAgo = now.subtract(const Duration(days: 6));
    final days = <String, double>{};
    for (int i = 0; i < 7; i++) {
      final day = now.subtract(Duration(days: i));
      final key = '${day.month}/${day.day}';
      days[key] = 0.0;
    }
    for (final sale in _sales) {
      if (sale.createdAt.isAfter(sevenDaysAgo) || sale.createdAt.isAtSameMomentAs(sevenDaysAgo)) {
        final key = '${sale.createdAt.month}/${sale.createdAt.day}';
        if (days.containsKey(key)) {
          days[key] = (days[key] ?? 0) + sale.total;
        }
      }
    }
    final sortedKeys = days.keys.toList()..sort((a, b) {
      final aParts = a.split('/').map(int.parse).toList();
      final bParts = b.split('/').map(int.parse).toList();
      if (aParts[0] != bParts[0]) return aParts[0].compareTo(bParts[0]);
      return aParts[1].compareTo(bParts[1]);
    });
    return sortedKeys.map((key) => {'day': key, 'sales': days[key]!}).toList();
  }

  SalesProvider() {
    loadSales(forceRefresh: true);
    _subscribeToRealtime();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _channel?.unsubscribe();
    super.dispose();
  }

  String _computeSalesHash(List<Sale> sales) {
    final ids = sales.map((s) => s.id).toList()..sort();
    return ids.join(',');
  }

  void _subscribeToRealtime() {
    final supabase = Supabase.instance.client;
    _channel = supabase
        .channel('public:sales_and_items')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'sales',
          callback: (payload) {
            _scheduleRefresh();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'sale_items',
          callback: (payload) {
            _scheduleRefresh();
          },
        )
        .subscribe((status, [error]) {
          if (error != null) {
            Future.delayed(const Duration(seconds: 5), () {
              if (_channel != null) {
                _channel?.subscribe();
              }
            });
          }
        });
  }

  // ─── NEW: Debounced refresh ──────────────────────────────────────
  void _scheduleRefresh() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, _handleRealtimeEvent);
  }

  /// Handle real‑time events – always reload and notify, but debounced.
  Future<void> _handleRealtimeEvent() async {
    try {
      await _loadSales(forceRefresh: true, showLoading: false);
      await _loadSalesWithDetails(forceRefresh: true, showLoading: false);
      _currentSalesHash = _computeSalesHash(_sales);
    } catch (e) {
      // silent
    } finally {
      notifyListeners();
    }
  }

  // ─── Load basic sales ──────────────────────────────────────────────
  Future<void> loadSales({bool forceRefresh = false}) async {
    await _loadSales(forceRefresh: forceRefresh);
  }

  Future<void> _loadSales({bool forceRefresh = false, bool showLoading = true}) async {
    if (!forceRefresh && _sales.isNotEmpty) {
      return;
    }

    if (showLoading) _setLoading(true);
    try {
      _sales = await _service.fetchAllSales().timeout(_loadingTimeout, onTimeout: () {
        return <Sale>[];
      });
      _currentSalesHash = _computeSalesHash(_sales);
      _error = null;
    } catch (e) {
      _error = e.toString();
      _sales = [];
    } finally {
      if (showLoading) _setLoading(false);
    }
  }

  // ─── Load sales with details ──────────────────────────────────────
  Future<void> loadSalesWithDetails({bool forceRefresh = false}) async {
    await _loadSalesWithDetails(forceRefresh: forceRefresh);
  }

  Future<void> _loadSalesWithDetails({bool forceRefresh = false, bool showLoading = true}) async {
    if (!forceRefresh && _salesDetails.isNotEmpty) {
      return;
    }

    if (showLoading) _setLoading(true);
    try {
      _salesDetails = await _service.fetchSalesWithDetails().timeout(_loadingTimeout, onTimeout: () {
        return <Map<String, dynamic>>[];
      });
      _error = null;
      _sales = _salesDetails.map((data) => data['sale'] as Sale).toList();
      _currentSalesHash = _computeSalesHash(_sales);
    } catch (e) {
      _error = e.toString();
      _salesDetails = [];
      _sales = [];
    } finally {
      if (showLoading) _setLoading(false);
    }
  }

  // ─── User‑triggered refresh ──────────────────────────────────────
  Future<void> refreshSales() async {
    await loadSales(forceRefresh: true);
    if (_salesDetails.isNotEmpty) {
      await loadSalesWithDetails(forceRefresh: true);
    }
    _currentSalesHash = _computeSalesHash(_sales);
    notifyListeners();
  }

  // ─── Filters ──────────────────────────────────────────────────────
  List<Sale> getSalesForDateRange(DateTime from, DateTime to) {
    final endOfDay = DateTime(to.year, to.month, to.day, 23, 59, 59);
    return _sales.where((sale) {
      return sale.createdAt.isAfter(from) && sale.createdAt.isBefore(endOfDay);
    }).toList();
  }

  List<Sale> getSalesByCashier(String cashierId) {
    return _sales.where((sale) => sale.cashierId == cashierId).toList();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    if (_isLoading != value) {
      _isLoading = value;
      notifyListeners();
    }
  }
}