// lib/screens/admin/tabs/stock_movement/providers/movement_expansion_provider.dart
import 'package:flutter/material.dart';
import '../../../../models/stock_movement.dart';
import '../../../../services/stock_movement_service.dart';

class MovementExpansionProvider extends ChangeNotifier {
  final StockMovementService _service = StockMovementService();

  String? _expandedMovementId;
  final Map<String, List<StockMovement>> _timelineCache = {};
  final Map<String, bool> _timelineLoading = {};

  String? get expandedMovementId => _expandedMovementId;

  bool isExpanded(String movementId) => _expandedMovementId == movementId;

  List<StockMovement> getTimeline(String productId) =>
      _timelineCache[productId] ?? [];

  bool isLoadingTimeline(String productId) =>
      _timelineLoading[productId] ?? false;

  void toggleExpansion(String movementId, String productId) {
    if (_expandedMovementId == movementId) {
      _expandedMovementId = null;
    } else {
      _expandedMovementId = movementId;
      if (!_timelineCache.containsKey(productId) &&
          !_timelineLoading.containsKey(productId)) {
        _loadTimeline(productId);
      }
    }
    notifyListeners();
  }

  Future<void> _loadTimeline(String productId) async {
    if (_timelineLoading.containsKey(productId)) return;
    _timelineLoading[productId] = true;
    notifyListeners();
    try {
      final movements = await _service.fetchProductMovements(productId);
      _timelineCache[productId] = movements;
    } catch (e) {
      _timelineCache[productId] = [];
      debugPrint('❌ Error loading timeline: $e');
    } finally {
      _timelineLoading[productId] = false;
      notifyListeners();
    }
  }

  void clearExpansion() {
    _expandedMovementId = null;
    notifyListeners();
  }

  void reset() {
    _expandedMovementId = null;
    _timelineCache.clear();
    _timelineLoading.clear();
    notifyListeners();
  }
}