import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/sale.dart';
import '../models/sale_item.dart';
import '../providers/cart_provider.dart';
import '../providers/notification_provider.dart';
import '../services/stock_movement_service.dart'; // NEW

class SaleService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final NotificationProvider? _notificationProvider;
  final StockMovementService? _movementService; // NEW

  SaleService([this._notificationProvider, this._movementService]);

  // ─── Checkout ──────────────────────────────────────────────────────
  Future<Sale> checkout({
    required String cashierId,
    required List<CartItem> cartItems,
    required String paymentMethod,
    required double paidAmount,
    required double changeAmount,
    required double totalAmount,
    required double discountAmount,
    required double taxAmount,
  }) async {
    try {
      final cartItemsJson = cartItems.map((item) => {
            'product_id': item.product.id,
            'variant_id': item.variant?.id,
            'quantity': item.quantity,
            'unit_price': item.effectivePrice,
            'total': item.total,
          }).toList();

      final response = await _supabase.rpc('checkout', params: {
        'p_cashier_id': cashierId,
        'p_cart_items': cartItemsJson,
        'p_payment_method': paymentMethod,
        'p_paid_amount': paidAmount,
        'p_change_amount': changeAmount,
        'p_total_amount': totalAmount,
        'p_discount_amount': discountAmount,
        'p_tax_amount': taxAmount,
      });

      // Increment Sales badge
      _notificationProvider?.increment('Sales');

      // ─── Record stock movements for each item ──────────────────
      if (_movementService != null) {
        for (final item in cartItems) {
          final variantName = item.variant?.variantName;
          final productName = item.product.name;
          final note = 'Sale: $productName${variantName != null ? ' ($variantName)' : ''}';
          try {
            await _movementService.recordSale(
              item.product.id,
              item.quantity,
              notes: note,
              variantName: variantName,
              incrementBadge: false, // Do not increment badge again – already incremented above
            );
          } catch (e) {
            // Log but don't fail the checkout – the sale is already committed
            debugPrint('⚠️ Failed to record stock movement for ${item.product.name}: $e');
          }
        }
      }

      return Sale.fromJson(response);
    } catch (e) {
      debugPrint('Checkout error: $e');
      rethrow;
    }
  }

  // ─── Fetch all sales (basic) ──────────────────────────────────────
  Future<List<Sale>> fetchAllSales() async {
    final response = await _supabase
        .from('sales')
        .select()
        .order('created_at', ascending: false);
    return (response as List).map((json) => Sale.fromJson(json)).toList();
  }

  // ─── Fetch sales with details (cashier info + items + variants) ──
  Future<List<Map<String, dynamic>>> fetchSalesWithDetails() async {
    final salesData = await _supabase
        .from('sales')
        .select('*, profiles(email, display_name)')
        .order('created_at', ascending: false);

    final List<Map<String, dynamic>> result = [];
    for (var saleJson in salesData as List) {
      final sale = Sale.fromJson(saleJson);
      final profile = saleJson['profiles'] as Map<String, dynamic>?;
      final cashierEmail = profile?['email'] as String? ?? 'Unknown';
      final cashierDisplayName = profile?['display_name'] as String? ?? cashierEmail;

      // Fetch product name AND variant name (if present)
      final itemsData = await _supabase
          .from('sale_items')
          .select('''
            *,
            products(name, price),
            product_variants(variant_name)
          ''')
          .eq('sale_id', sale.id);

      final items = (itemsData as List).map((item) {
        final variant = item['product_variants'] as Map<String, dynamic>?;
        return {
          'product_name': item['products']['name'] as String? ?? 'Unknown',
          'variant_name': variant?['variant_name'] as String?,
          'quantity': item['quantity'] as int,
          'unit_price': (item['unit_price'] as num).toDouble(),
          'total': (item['total'] as num).toDouble(),
        };
      }).toList();

      result.add({
        'sale': sale,
        'cashier_email': cashierEmail,
        'cashier_display_name': cashierDisplayName,
        'items': items,
      });
    }
    return result;
  }

  // ─── Fetch sales for a specific cashier ──────────────────────────
  Future<List<Sale>> fetchCashierSales(String cashierId) async {
    final response = await _supabase
        .from('sales')
        .select()
        .eq('cashier_id', cashierId)
        .order('created_at', ascending: false);
    return (response as List).map((json) => Sale.fromJson(json)).toList();
  }

  // ─── Fetch items for a single sale (with variant info) ──────────
  Future<List<SaleItem>> fetchSaleItems(String saleId) async {
    final response = await _supabase
        .from('sale_items')
        .select('*, product_variants(variant_name)')
        .eq('sale_id', saleId);
    return (response as List).map((json) => SaleItem.fromJson(json)).toList();
  }
}