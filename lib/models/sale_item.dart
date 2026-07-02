class SaleItem {
  final String id;
  final String saleId;
  final String productId;
  final String? variantId; // Added: references product_variants.id (nullable)
  final int quantity;
  final double unitPrice;
  final double total;

  SaleItem({
    required this.id,
    required this.saleId,
    required this.productId,
    this.variantId,
    required this.quantity,
    required this.unitPrice,
    required this.total,
  });

  factory SaleItem.fromJson(Map<String, dynamic> json) => SaleItem(
        id: json['id'] as String,
        saleId: json['sale_id'] as String,
        productId: json['product_id'] as String,
        variantId: json['variant_id'] as String?, // handle null
        quantity: json['quantity'] as int,
        unitPrice: (json['unit_price'] as num).toDouble(),
        total: (json['total'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'sale_id': saleId,
        'product_id': productId,
        'variant_id': variantId,
        'quantity': quantity,
        'unit_price': unitPrice,
        'total': total,
      };

  SaleItem copyWith({
    String? id,
    String? saleId,
    String? productId,
    String? variantId,
    int? quantity,
    double? unitPrice,
    double? total,
  }) {
    return SaleItem(
      id: id ?? this.id,
      saleId: saleId ?? this.saleId,
      productId: productId ?? this.productId,
      variantId: variantId ?? this.variantId,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      total: total ?? this.total,
    );
  }
}