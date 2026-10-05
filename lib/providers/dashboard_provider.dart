// providers/dashboard_provider.dart
import 'package:flutter/material.dart';
import 'package:retail_pos/models/dashboard_data.dart';
import 'package:retail_pos/models/stock_movement.dart';
import 'package:retail_pos/providers/auth_provider.dart';
import 'package:retail_pos/providers/category_provider.dart';
import 'package:retail_pos/providers/product_provider.dart';
import 'package:retail_pos/providers/sales_provider.dart';
import 'package:retail_pos/services/dashboard_service.dart';
import 'package:retail_pos/services/stock_movement_service.dart';

class DashboardProvider extends ChangeNotifier {
  final DashboardService _service = DashboardService();
  final StockMovementService _stockService = StockMovementService();

  DashboardData? _data;
  bool _isLoading = false;
  String? _error;
  List<StockMovement> _recentMovements = [];

  DashboardData? get data => _data;
  bool get isLoading => _isLoading;
  String? get error => _error;
  List<StockMovement> get recentMovements => _recentMovements;

  Future<void> loadDashboard({
    required AuthProvider auth,
    required ProductProvider productProvider,
    required SalesProvider salesProvider,
    required CategoryProvider categoryProvider,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _data != null) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Fetch recent movements (only if needed)
      if (_recentMovements.isEmpty || forceRefresh) {
        _recentMovements = await _stockService.fetchStockMovements();
        _recentMovements = _recentMovements.take(10).toList();
      }

      _data = await _service.fetchDashboardData(
        auth: auth,
        productProvider: productProvider,
        salesProvider: salesProvider,
        categoryProvider: categoryProvider,
        recentMovements: _recentMovements,
      );
      _error = null;
    } catch (e) {
      _error = e.toString();
      _data = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void refreshMovements() async {
    try {
      final movements = await _stockService.fetchStockMovements();
      _recentMovements = movements.take(10).toList();
      // Recompute data if already loaded
      if (_data != null) {
        // We need to recompute with new movements – call loadDashboard with forceRefresh
        // but we can't recompute here without providers. We'll rely on parent to refresh.
      }
      notifyListeners();
    } catch (_) {}
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}