// lib/screens/admin/tabs/stock_movement/models/movement_expansion_state.dart
import 'package:retail_pos/models/stock_movement.dart';

class MovementExpansionState {
  final String? expandedMovementId;
  final Map<String, List<StockMovement>> timelineCache;
  final Map<String, bool> timelineLoading;

  const MovementExpansionState({
    this.expandedMovementId,
    this.timelineCache = const {},
    this.timelineLoading = const {},
  });

  MovementExpansionState copyWith({
    String? expandedMovementId,
    Map<String, List<StockMovement>>? timelineCache,
    Map<String, bool>? timelineLoading,
  }) {
    return MovementExpansionState(
      expandedMovementId: expandedMovementId ?? this.expandedMovementId,
      timelineCache: timelineCache ?? this.timelineCache,
      timelineLoading: timelineLoading ?? this.timelineLoading,
    );
  }
}