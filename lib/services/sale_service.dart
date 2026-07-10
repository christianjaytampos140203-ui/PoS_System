import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/sale.dart';
import '../models/sale_item.dart';
import '../providers/cart_provider.dart';
import '../providers/notification_provider.dart';
import '../services/stock_movement_service.dart';

class SaleService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final NotificationProvider? _notificationProvider;
  final StockMovementService? _movementService;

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
      // ─── Pre‑validation ──────────────────────────────────────────
      // We no longer restrict base product sales.
      // Stock validation is handled by the SQL function.
      // Base products (variant == null) are valid sellable items.

      // Build cart items JSON – conditionally include variant_id only if present
      final cartItemsJson = cartItems.map((item) {
        final map = <String, dynamic>{
          'product_id': item.product.id,
          'quantity': item.quantity,
          'unit_price': item.effectivePrice,
          'total': item.total,
        };
        // Only include variant_id if the variant exists
        if (item.variant != null) {
          map['variant_id'] = item.variant!.id;
        }
        return map;
      }).toList();

      debugPrint('🛒 Checkout called with ${cartItems.length} items, total: ₱$totalAmount');
      debugPrint('📦 Cart items JSON: $cartItemsJson');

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

      // ─── Get the sale ID from the response ──────────────────────────
      final saleId = response['id'] as String;
      debugPrint('✅ Sale completed with ID: $saleId');

      // ─── Fetch the full sale details ────────────────────────────────
      final saleDetails = await fetchSaleDetails(saleId);
      if (saleDetails == null) {
        throw Exception('Failed to retrieve sale details for ID: $saleId');
      }

      // Increment Sales badge
      _notificationProvider?.increment('Sales');

      // ─── Record stock movements for each item ──────────────────────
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
              incrementBadge: false, // already incremented above
            );
          } catch (e) {
            debugPrint('⚠️ Failed to record stock movement for ${item.product.name}: $e');
          }
        }
      }

      return saleDetails['sale'] as Sale;
    } on PostgrestException catch (e) {
      debugPrint('❌ Checkout database error: ${e.message}');
      debugPrint('❌ Details: ${e.details}');
      // Provide a more user-friendly message based on error context
      if (e.message.contains('stock')) {
        throw Exception('Insufficient stock for one or more items. Please check your inventory.');
      } else if (e.message.contains('variant')) {
        throw Exception('Invalid variant selected. Please try again.');
      }
      throw Exception('Checkout failed: ${e.message}');
    } catch (e) {
      debugPrint('❌ Checkout error: $e');
      rethrow;
    }
  }

  // ─── Fetch all sales (basic) ──────────────────────────────────────
  Future<List<Sale>> fetchAllSales() async {
    try {
      final response = await _supabase
          .from('sales')
          .select()
          .order('created_at', ascending: false);
      return (response as List).map((json) => Sale.fromJson(json)).toList();
    } catch (e) {
      debugPrint('❌ fetchAllSales error: $e');
      rethrow;
    }
  }

  // ─── Fetch sales with details (cashier info + items + variants) ──
  Future<List<Map<String, dynamic>>> fetchSalesWithDetails() async {
    try {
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

        // Fetch items with product and variant names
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
    } catch (e) {
      debugPrint('❌ fetchSalesWithDetails error: $e');
      rethrow;
    }
  }

  // ─── Fetch a single sale with full details ──────────────────────
  Future<Map<String, dynamic>?> fetchSaleDetails(String saleId) async {
    try {
      final saleData = await _supabase
          .from('sales')
          .select('*, profiles(email, display_name)')
          .eq('id', saleId)
          .single();

      final sale = Sale.fromJson(saleData);
      final profile = saleData['profiles'] as Map<String, dynamic>?;
      final cashierEmail = profile?['email'] as String? ?? 'Unknown';
      final cashierDisplayName = profile?['display_name'] as String? ?? cashierEmail;

      final itemsData = await _supabase
          .from('sale_items')
          .select('''
            *,
            products(name, price),
            product_variants(variant_name)
          ''')
          .eq('sale_id', saleId);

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

      return {
        'sale': sale,
        'cashier_email': cashierEmail,
        'cashier_display_name': cashierDisplayName,
        'items': items,
      };
    } catch (e) {
      debugPrint('❌ fetchSaleDetails error: $e');
      return null;
    }
  }

  // ─── Fetch sales for a specific cashier ──────────────────────────
  Future<List<Sale>> fetchCashierSales(String cashierId) async {
    try {
      final response = await _supabase
          .from('sales')
          .select()
          .eq('cashier_id', cashierId)
          .order('created_at', ascending: false);
      return (response as List).map((json) => Sale.fromJson(json)).toList();
    } catch (e) {
      debugPrint('❌ fetchCashierSales error: $e');
      rethrow;
    }
  }

  // ─── Fetch items for a single sale ──────────────────────────────
  Future<List<SaleItem>> fetchSaleItems(String saleId) async {
    try {
      final response = await _supabase
          .from('sale_items')
          .select('*, product_variants(variant_name)')
          .eq('sale_id', saleId);
      return (response as List).map((json) => SaleItem.fromJson(json)).toList();
    } catch (e) {
      debugPrint('❌ fetchSaleItems error: $e');
      rethrow;
    }
  }
}