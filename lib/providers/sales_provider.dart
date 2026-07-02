import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/sale_service.dart';
import '../models/sale.dart';

class SalesProvider extends ChangeNotifier {
  final SaleService _service = SaleService();
  List<Sale> _sales = [];
  bool _isLoading = false;
  String? _error;
  RealtimeChannel? _channel;

  List<Sale> get sales => _sales;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Total revenue (all sales)
  double get totalRevenue => _sales.fold(0.0, (sum, sale) => sum + sale.total);

  /// Today's sales (based on local date)
  double get todaySales {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return _sales
        .where((sale) => sale.createdAt.isAfter(today) || sale.createdAt.isAtSameMomentAs(today))
        .fold(0.0, (sum, sale) => sum + sale.total);
  }

  /// Sales for the last 7 days (for chart)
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
    // Return as list in chronological order (oldest to newest)
    final sortedKeys = days.keys.toList()..sort((a, b) {
      final aParts = a.split('/').map(int.parse).toList();
      final bParts = b.split('/').map(int.parse).toList();
      if (aParts[0] != bParts[0]) return aParts[0].compareTo(bParts[0]);
      return aParts[1].compareTo(bParts[1]);
    });
    return sortedKeys.map((key) {
      return {'day': key, 'sales': days[key]!};
    }).toList();
  }

  SalesProvider() {
    _loadSales();
    _subscribeToRealtime();
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }

  Future<void> _loadSales() async {
    _setLoading(true);
    try {
      _sales = await _service.fetchAllSales();
      _error = null;
    } catch (e) {
      _error = e.toString();
      _sales = [];
    } finally {
      _setLoading(false);
    }
  }

  Future<void> refreshSales() => _loadSales();

  void _subscribeToRealtime() {
    final supabase = Supabase.instance.client;
    _channel = supabase
        .channel('public:sales')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'sales',
          callback: (payload) {
            debugPrint('🔄 Sales Realtime event received: ${payload.eventType}');
            _loadSales(); // Reload all sales to keep state consistent
          },
        )
        .subscribe((status, [error]) {
          if (error != null) {
            debugPrint('❌ Sales Realtime subscription error: $error');
          } else {
            debugPrint('✅ Sales Realtime subscribed');
          }
        });
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}