import 'package:equatable/equatable.dart';

class Sale extends Equatable {
  final String id;
  final String cashierId;
  final double total;
  final String paymentMethod;
  final double paidAmount;
  final double changeAmount;
  final double? discountAmount;
  final double? taxAmount;
  final DateTime createdAt;

  const Sale({
    required this.id,
    required this.cashierId,
    required this.total,
    required this.paymentMethod,
    required this.paidAmount,
    required this.changeAmount,
    this.discountAmount,
    this.taxAmount,
    required this.createdAt,
  });

  factory Sale.fromJson(Map<String, dynamic> json) => Sale(
        id: json['id'] as String,
        cashierId: json['cashier_id'] as String,
        total: (json['total'] as num).toDouble(),
        paymentMethod: json['payment_method'] as String,
        paidAmount: (json['paid_amount'] as num).toDouble(),
        changeAmount: (json['change_amount'] as num).toDouble(),
        discountAmount: (json['discount_amount'] as num?)?.toDouble(),
        taxAmount: (json['tax_amount'] as num?)?.toDouble(),
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'cashier_id': cashierId,
        'total': total,
        'payment_method': paymentMethod,
        'paid_amount': paidAmount,
        'change_amount': changeAmount,
        'discount_amount': discountAmount,
        'tax_amount': taxAmount,
        'created_at': createdAt.toIso8601String(),
      };

  Sale copyWith({
    String? id,
    String? cashierId,
    double? total,
    String? paymentMethod,
    double? paidAmount,
    double? changeAmount,
    double? discountAmount,
    double? taxAmount,
    DateTime? createdAt,
  }) {
    return Sale(
      id: id ?? this.id,
      cashierId: cashierId ?? this.cashierId,
      total: total ?? this.total,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paidAmount: paidAmount ?? this.paidAmount,
      changeAmount: changeAmount ?? this.changeAmount,
      discountAmount: discountAmount ?? this.discountAmount,
      taxAmount: taxAmount ?? this.taxAmount,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // ─── Computed subtotal (total + discount - tax) ──────────────
  double get subtotal => total + (discountAmount ?? 0) - (taxAmount ?? 0);

  @override
  List<Object?> get props => [
        id,
        cashierId,
        total,
        paymentMethod,
        paidAmount,
        changeAmount,
        discountAmount,
        taxAmount,
        createdAt,
      ];
}