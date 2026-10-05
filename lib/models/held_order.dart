// lib/models/held_order.dart
import 'package:equatable/equatable.dart';

class HeldOrder extends Equatable {
  final String id;
  final String cashierId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? customerName;
  final String? notes;
  final double subtotal;
  final double discountAmount;
  final double taxAmount;
  final double total;
  final double taxRate;
  final bool applyTax;
  final List<HeldOrderItem> items;

  const HeldOrder({
    required this.id,
    required this.cashierId,
    required this.createdAt,
    required this.updatedAt,
    this.customerName,
    this.notes,
    required this.subtotal,
    required this.discountAmount,
    required this.taxAmount,
    required this.total,
    required this.taxRate,
    required this.applyTax,
    this.items = const [],
  });

  factory HeldOrder.fromJson(Map<String, dynamic> json, {List<HeldOrderItem>? items}) {
    return HeldOrder(
      id: json['id'] as String,
      cashierId: json['cashier_id'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      customerName: json['customer_name'] as String?,
      notes: json['notes'] as String?,
      subtotal: (json['subtotal'] as num).toDouble(),
      discountAmount: (json['discount_amount'] as num).toDouble(),
      taxAmount: (json['tax_amount'] as num).toDouble(),
      total: (json['total'] as num).toDouble(),
      taxRate: (json['tax_rate'] as num).toDouble(),
      applyTax: json['apply_tax'] as bool,
      items: items ?? [],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'cashier_id': cashierId,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
    'customer_name': customerName,
    'notes': notes,
    'subtotal': subtotal,
    'discount_amount': discountAmount,
    'tax_amount': taxAmount,
    'total': total,
    'tax_rate': taxRate,
    'apply_tax': applyTax,
  };

  @override
  List<Object?> get props => [id, cashierId, createdAt, updatedAt, customerName, notes, subtotal, discountAmount, taxAmount, total, taxRate, applyTax, items];
}

class HeldOrderItem extends Equatable {
  final String id;
  final String heldOrderId;
  final String productId;
  final String? variantId;
  final int quantity;
  final double unitPrice;
  final String productName;
  final String? variantName;

  const HeldOrderItem({
    required this.id,
    required this.heldOrderId,
    required this.productId,
    this.variantId,
    required this.quantity,
    required this.unitPrice,
    required this.productName,
    this.variantName,
  });

  factory HeldOrderItem.fromJson(Map<String, dynamic> json) {
    return HeldOrderItem(
      id: json['id'] as String,
      heldOrderId: json['held_order_id'] as String,
      productId: json['product_id'] as String,
      variantId: json['variant_id'] as String?,
      quantity: json['quantity'] as int,
      unitPrice: (json['unit_price'] as num).toDouble(),
      productName: json['product_name'] as String,
      variantName: json['variant_name'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'held_order_id': heldOrderId,
    'product_id': productId,
    'variant_id': variantId,
    'quantity': quantity,
    'unit_price': unitPrice,
    'product_name': productName,
    'variant_name': variantName,
  };

  @override
  List<Object?> get props => [id, heldOrderId, productId, variantId, quantity, unitPrice, productName, variantName];
}