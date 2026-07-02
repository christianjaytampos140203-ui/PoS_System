class StockMovement {
  final String id;
  final String productId;
  final int quantityChange;
  final String movementType;
  final String? referenceId;
  final String? notes;
  final DateTime createdAt;
  final String? createdBy;
  final String productName;
  final String? userEmail;

  StockMovement({
    required this.id,
    required this.productId,
    required this.quantityChange,
    required this.movementType,
    this.referenceId,
    this.notes,
    required this.createdAt,
    this.createdBy,
    required this.productName,
    this.userEmail,
  });

  factory StockMovement.fromJson(Map<String, dynamic> json, {String productName = 'Unknown', String? userEmail}) {
    return StockMovement(
      id: json['id'] as String,
      productId: json['product_id'] as String,
      quantityChange: json['quantity_change'] as int,
      movementType: json['movement_type'] as String,
      referenceId: json['reference_id'] as String?,
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      createdBy: json['created_by'] as String?,
      productName: productName,
      userEmail: userEmail,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'product_id': productId,
    'quantity_change': quantityChange,
    'movement_type': movementType,
    'reference_id': referenceId,
    'notes': notes,
    'created_at': createdAt.toIso8601String(),
    'created_by': createdBy,
  };

  // ─── Convenience getters ──────────────────────────────────────

  bool get isAddition => quantityChange > 0;
  bool get isDeduction => quantityChange < 0;

  /// Display‑friendly movement type name.
  String get typeDisplay {
    switch (movementType.toLowerCase()) {
      case 'created': return 'Created';
      case 'restock': return 'Restock';
      case 'sale': return 'Sale';
      case 'return': return 'Return';
      case 'adjustment': return _adjustmentDisplay;
      case 'archive': return 'Archived';
      case 'unarchive': return 'Unarchived';
      default: return movementType;
    }
  }

  /// For 'adjustment', show "Price Change", "Stock", or "Adjustment".
  String get _adjustmentDisplay {
    if (notes?.contains('Price:') ?? false) {
      return 'Price Change';
    } else if (notes?.contains('Stock:') ?? false) {
      return 'Stock'; // ✅ Simplified to just "Stock"
    }
    return 'Adjustment';
  }

  /// Phosphor icon name (for reference, used in UI).
  String get typeIcon {
    switch (movementType.toLowerCase()) {
      case 'created': return 'package';
      case 'restock': return 'plus_circle';
      case 'sale': return 'shopping_cart';
      case 'return': return 'arrow_counter_clockwise';
      case 'adjustment': return 'scales';
      case 'archive': return 'archive';
      case 'unarchive': return 'archive';
      default: return 'circle';
    }
  }

  /// Color key (used with AppColors).
  String get typeColor {
    switch (movementType.toLowerCase()) {
      case 'created': return 'primary';
      case 'restock': return 'success';
      case 'sale': return 'error';
      case 'return': return 'info';
      case 'adjustment': return 'warning';
      case 'archive': return 'purple';
      case 'unarchive': return 'teal';
      default: return 'text_muted';
    }
  }

  /// Short date format: "28 Jun 21:33".
  String get shortDate {
    return '${createdAt.day} ${_shortMonth(createdAt.month)} ${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}';
  }

  String _shortMonth(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }
}