// lib/models/product_variant.dart
class ProductVariant {
  final String id;
  final String productId;
  final String variantName;
  final double price;
  final int stock;
  final String unitType;
  final String? barcode;
  final String? sku;
  final int reorderLevel;
  final bool isDefault;
  final bool isArchived;
  final String? imageUrl;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int version; // NEW: optimistic locking

  ProductVariant({
    required this.id,
    required this.productId,
    required this.variantName,
    required this.price,
    required this.stock,
    required this.unitType,
    this.barcode,
    this.sku,
    this.reorderLevel = 5,
    this.isDefault = false,
    this.isArchived = false,
    this.imageUrl,
    required this.createdAt,
    required this.updatedAt,
    this.version = 1,
  });

  factory ProductVariant.fromJson(Map<String, dynamic> json) => ProductVariant(
        id: json['id'] as String,
        productId: json['product_id'] as String,
        variantName: json['variant_name'] as String,
        price: (json['price'] as num).toDouble(),
        stock: json['stock'] as int,
        unitType: json['unit_type'] as String,
        barcode: json['barcode'] as String?,
        sku: json['sku'] as String?,
        reorderLevel: json['reorder_level'] as int? ?? 5,
        isDefault: json['is_default'] as bool? ?? false,
        isArchived: json['is_archived'] as bool? ?? false,
        imageUrl: json['image_url'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
        version: json['version'] as int? ?? 1,
      );

  Map<String, dynamic> toJson() => {
        'product_id': productId,
        'variant_name': variantName,
        'price': price,
        'stock': stock,
        'unit_type': unitType,
        'barcode': barcode,
        'sku': sku,
        'reorder_level': reorderLevel,
        'is_default': isDefault,
        'is_archived': isArchived,
        'image_url': imageUrl,
        'version': version,
      };

  bool get isLowStock => stock <= reorderLevel;

  // ─── Change detection helpers ──────────────────────────────────────
  VariantChangeInfo compareTo(ProductVariant other) {
    final changes = <String, dynamic>{};
    if (variantName != other.variantName) changes['variantName'] = {'old': variantName, 'new': other.variantName};
    if (price != other.price) changes['price'] = {'old': price, 'new': other.price};
    if (stock != other.stock) changes['stock'] = {'old': stock, 'new': other.stock};
    if (unitType != other.unitType) changes['unitType'] = {'old': unitType, 'new': other.unitType};
    if (barcode != other.barcode) changes['barcode'] = {'old': barcode, 'new': other.barcode};
    if (sku != other.sku) changes['sku'] = {'old': sku, 'new': other.sku};
    if (reorderLevel != other.reorderLevel) changes['reorderLevel'] = {'old': reorderLevel, 'new': other.reorderLevel};
    if (isDefault != other.isDefault) changes['isDefault'] = {'old': isDefault, 'new': other.isDefault};
    if (isArchived != other.isArchived) changes['isArchived'] = {'old': isArchived, 'new': other.isArchived};
    if (imageUrl != other.imageUrl) changes['imageUrl'] = {'old': imageUrl, 'new': other.imageUrl};
    if (version != other.version) changes['version'] = {'old': version, 'new': other.version};
    return VariantChangeInfo(changes);
  }

  // ─── CopyWith ──────────────────────────────────────────────────────
  ProductVariant copyWith({
    String? id,
    String? productId,
    String? variantName,
    double? price,
    int? stock,
    String? unitType,
    String? barcode,
    String? sku,
    int? reorderLevel,
    bool? isDefault,
    bool? isArchived,
    String? imageUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? version,
  }) {
    return ProductVariant(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      variantName: variantName ?? this.variantName,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      unitType: unitType ?? this.unitType,
      barcode: barcode ?? this.barcode,
      sku: sku ?? this.sku,
      reorderLevel: reorderLevel ?? this.reorderLevel,
      isDefault: isDefault ?? this.isDefault,
      isArchived: isArchived ?? this.isArchived,
      imageUrl: imageUrl ?? this.imageUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      version: version ?? this.version,
    );
  }
}

class VariantChangeInfo {
  final Map<String, dynamic> changes;
  VariantChangeInfo(this.changes);
  bool get hasChanges => changes.isNotEmpty;
}