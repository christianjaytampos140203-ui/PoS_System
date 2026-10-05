// lib/models/movement_group.dart
import 'package:retail_pos/models/stock_movement.dart';
import 'package:retail_pos/models/sale.dart';

/// A group of stock movements that belong to the same sale (reference_id)
/// or a standalone movement (no reference_id).
class MovementGroup {
  final String? referenceId;        // sale.id or dummy 'standalone_...' for standalone
  final Sale? sale;                 // non‑null only for real sales
  final String cashierName;
  final DateTime? saleDate;
  final double? saleTotal;
  final List<StockMovement> movements;

  MovementGroup({
    this.referenceId,
    this.sale,
    required this.cashierName,
    this.saleDate,
    this.saleTotal,
    required this.movements,
  });

  /// Total items in this group (sum of quantities)
  int get totalItemCount => movements.fold(0, (sum, m) => sum + m.quantityChange.abs());

  /// Display title for the group header
  String get displayTitle {
    if (sale != null) {
      return 'Order #${sale!.id.substring(0, 8).toUpperCase()}';
    }
    // Standalone movement: show type and product name
    if (referenceId != null && referenceId!.startsWith('standalone_')) {
      if (movements.isNotEmpty) {
        final m = movements.first;
        return '${m.typeDisplay} - ${m.productName}';
      }
      return 'Movement';
    }
    // Fallback (should not happen)
    return 'Other Movements';
  }

  /// Checks if this group matches the given filter.
  bool matchesFilter({
    String? searchQuery,
    String? movementType,
    DateTime? fromDate,
    DateTime? toDate,
    String? quantitySign,
    bool hasNotes = false,
    String? referenceIdFilter,
  }) {
    // If referenceIdFilter is provided, it must match this group's referenceId.
    if (referenceIdFilter != null && referenceIdFilter.isNotEmpty) {
      if (referenceId == null) return false;
      if (!referenceId!.contains(referenceIdFilter)) return false;
    }

    // If search query is provided, check the cashier name or sale ID.
    if (searchQuery != null && searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      final matchesHeader = cashierName.toLowerCase().contains(q) ||
          (sale?.id.toLowerCase().contains(q) ?? false) ||
          (referenceId?.toLowerCase().contains(q) ?? false);
      if (!matchesHeader) {
        // If header doesn't match, check if any movement matches the search.
        final movementMatches = movements.any((m) =>
            m.productName.toLowerCase().contains(q) ||
            (m.notes?.toLowerCase().contains(q) ?? false) ||
            (m.userEmail?.toLowerCase().contains(q) ?? false) ||
            m.movementType.toLowerCase().contains(q));
        if (!movementMatches) return false;
      }
    }

    // Now filter movements based on type, date, quantity sign, hasNotes.
    final filteredMovements = movements.where((m) {
      if (movementType != null && m.movementType != movementType) return false;
      if (fromDate != null && m.createdAt.isBefore(fromDate)) return false;
      if (toDate != null) {
        final end = toDate.add(const Duration(days: 1));
        if (m.createdAt.isAfter(end)) return false;
      }
      if (quantitySign != null) {
        if (quantitySign == 'positive' && m.quantityChange <= 0) return false;
        if (quantitySign == 'negative' && m.quantityChange >= 0) return false;
      }
      if (hasNotes && (m.notes == null || m.notes!.isEmpty)) return false;
      return true;
    }).toList();

    return filteredMovements.isNotEmpty;
  }
}