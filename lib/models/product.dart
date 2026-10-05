// lib/models/product.dart
import 'product_variant.dart';

class Product {
  final String id;
  final String name;
  final String? barcode;
  final double price;
  final int stock;
  final String unitType;
  final int reorderLevel;
  final String? category;
  final String? imageUrl;
  final bool isArchived;
  final String? supplierId;
  final String? supplierName;
  final bool hasVariants;
  final List<ProductVariant> variants;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int version;

  Product({
    required this.id,
    required this.name,
    this.barcode,
    required this.price,
    required this.stock,
    required this.unitType,
    required this.reorderLevel,
    this.category,
    this.imageUrl,
    this.isArchived = false,
    this.supplierId,
    this.supplierName,
    this.hasVariants = false,
    this.variants = const [],
    required this.createdAt,
    required this.updatedAt,
    this.version = 1,
  });

  int get totalStock {
    if (hasVariants && variants.isNotEmpty) {
      final variantSum = variants
          .where((v) => !v.isArchived)
          .fold(0, (sum, v) => sum + v.stock);
      return stock + variantSum;
    }
    return stock;
  }

  List<ProductVariant> get activeVariants => variants.where((v) => !v.isArchived).toList();

  bool get isLowStock => totalStock <= reorderLevel && totalStock > 0 && !isArchived;

  // ─── NEW: base stock status ──────────────────────────────────────
  bool get isBaseOutOfStock => stock <= 0;
  bool get isBaseLowStock => stock > 0 && stock <= reorderLevel;
  bool get hasLowStockVariants => variants.any((v) => !v.isArchived && v.isLowStock);
  bool get hasOutOfStockVariants => variants.any((v) => !v.isArchived && v.stock <= 0);

  // ─── Change detection helpers ──────────────────────────────────────
  ProductChangeInfo compareTo(Product other) {
    final changes = <String, dynamic>{};
    if (name != other.name) changes['name'] = {'old': name, 'new': other.name};
    if (barcode != other.barcode) changes['barcode'] = {'old': barcode, 'new': other.barcode};
    if (price != other.price) changes['price'] = {'old': price, 'new': other.price};
    if (stock != other.stock) changes['stock'] = {'old': stock, 'new': other.stock};
    if (unitType != other.unitType) changes['unitType'] = {'old': unitType, 'new': other.unitType};
    if (reorderLevel != other.reorderLevel) changes['reorderLevel'] = {'old': reorderLevel, 'new': other.reorderLevel};
    if (category != other.category) changes['category'] = {'old': category, 'new': other.category};
    if (supplierId != other.supplierId) changes['supplierId'] = {'old': supplierId, 'new': other.supplierId};
    if (isArchived != other.isArchived) changes['isArchived'] = {'old': isArchived, 'new': other.isArchived};
    if (version != other.version) changes['version'] = {'old': version, 'new': other.version};
    return ProductChangeInfo(changes);
  }

  Product copyWith({
    String? id,
    String? name,
    String? barcode,
    double? price,
    int? stock,
    String? unitType,
    int? reorderLevel,
    String? category,
    String? imageUrl,
    bool? isArchived,
    String? supplierId,
    String? supplierName,
    bool? hasVariants,
    List<ProductVariant>? variants,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? version,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      unitType: unitType ?? this.unitType,
      reorderLevel: reorderLevel ?? this.reorderLevel,
      category: category ?? this.category,
      imageUrl: imageUrl ?? this.imageUrl,
      isArchived: isArchived ?? this.isArchived,
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      hasVariants: hasVariants ?? this.hasVariants,
      variants: variants ?? this.variants,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      version: version ?? this.version,
    );
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    final supplierData = json['suppliers'] as Map<String, dynamic>?;
    final variantsData = json['product_variants'] as List? ?? [];
    final variants = variantsData
        .whereType<Map<String, dynamic>>()
        .map((v) => ProductVariant.fromJson(v))
        .toList();

    final hasVariants = (json['has_variants'] as bool? ?? false) && variants.isNotEmpty;

    return Product(
      id: json['id'] as String,
      name: json['name'] as String,
      barcode: json['barcode'] as String?,
      price: (json['price'] as num).toDouble(),
      stock: json['stock'] as int,
      unitType: json['unit_type'] as String,
      reorderLevel: json['reorder_level'] as int? ?? 5,
      category: json['category'] as String?,
      imageUrl: json['image_url'] as String?,
      isArchived: json['is_archived'] as bool? ?? false,
      supplierId: json['supplier_id'] as String?,
      supplierName: supplierData?['name'] as String?,
      hasVariants: hasVariants,
      variants: variants,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      version: json['version'] as int? ?? 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'barcode': barcode,
        'price': price,
        'stock': stock,
        'unit_type': unitType,
        'reorder_level': reorderLevel,
        'category': category,
        'image_url': imageUrl,
        'is_archived': isArchived,
        'supplier_id': supplierId,
        'has_variants': hasVariants,
        'version': version,
      };
}

class ProductChangeInfo {
  final Map<String, dynamic> changes;
  ProductChangeInfo(this.changes);
  bool get hasChanges => changes.isNotEmpty;
}