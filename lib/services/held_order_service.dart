// lib/services/held_order_service.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/held_order.dart';

class HeldOrderService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Fetch all held orders for a specific cashier.
  Future<List<HeldOrder>> fetchHeldOrders(String cashierId) async {
    try {
      final headerResponse = await _supabase
          .from('held_orders')
          .select()
          .eq('cashier_id', cashierId)
          .order('created_at', ascending: false);

      if (headerResponse.isEmpty) return [];

      final orderIds = (headerResponse as List).map((o) => o['id'] as String).toList();

      final itemsResponse = await _supabase
          .from('held_order_items')
          .select()
          .inFilter('held_order_id', orderIds);

      final Map<String, List<HeldOrderItem>> itemsMap = {};
      for (var itemJson in itemsResponse as List) {
        final item = HeldOrderItem.fromJson(itemJson);
        itemsMap.putIfAbsent(item.heldOrderId, () => []).add(item);
      }

      return (headerResponse as List).map((json) {
        final id = json['id'] as String;
        return HeldOrder.fromJson(json, items: itemsMap[id] ?? []);
      }).toList();
    } catch (e) {
      debugPrint('❌ fetchHeldOrders error: $e');
      rethrow;
    }
  }

  /// Create a new held order using the database RPC function.
  /// This ensures header and items are inserted in a single transaction.
  Future<HeldOrder> createHeldOrder({
    required String cashierId,
    required List<HeldOrderItem> items,
    required double subtotal,
    required double discountAmount,
    required double taxAmount,
    required double total,
    required double taxRate,
    required bool applyTax,
    String? customerName,
    String? notes,
  }) async {
    try {
      // Prepare items as JSON array for the RPC
      final itemsJson = items.map((item) {
        return {
          'product_id': item.productId,
          'variant_id': item.variantId,
          'quantity': item.quantity,
          'unit_price': item.unitPrice,
          'product_name': item.productName,
          'variant_name': item.variantName,
        };
      }).toList();

      // Call the RPC function
      final result = await _supabase.rpc('create_held_order', params: {
        'p_cashier_id': cashierId,
        'p_items': itemsJson,
        'p_subtotal': subtotal,
        'p_discount_amount': discountAmount,
        'p_tax_amount': taxAmount,
        'p_total': total,
        'p_tax_rate': taxRate,
        'p_apply_tax': applyTax,
        'p_customer_name': customerName,
        'p_notes': notes,
      });

      final heldOrderId = result as String;
      debugPrint('✅ Held order created with ID: $heldOrderId');

      // Fetch the newly created held order with its items
      return await fetchHeldOrder(heldOrderId);
    } catch (e) {
      debugPrint('❌ createHeldOrder error: $e');
      rethrow;
    }
  }

  /// Fetch a single held order with its items.
  Future<HeldOrder> fetchHeldOrder(String id) async {
    final headerResponse = await _supabase
        .from('held_orders')
        .select()
        .eq('id', id)
        .single();

    final itemsResponse = await _supabase
        .from('held_order_items')
        .select()
        .eq('held_order_id', id);

    final items = (itemsResponse as List).map((json) => HeldOrderItem.fromJson(json)).toList();
    return HeldOrder.fromJson(headerResponse, items: items);
  }

  /// Delete a held order (cascade delete items).
  Future<void> deleteHeldOrder(String id) async {
    try {
      await _supabase.from('held_orders').delete().eq('id', id);
      debugPrint('✅ Deleted held order $id');
    } catch (e) {
      debugPrint('❌ deleteHeldOrder error: $e');
      rethrow;
    }
  }
}