import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/stock_movement.dart';
import '../providers/notification_provider.dart';
import 'user_service.dart'; // Added for badge refresh

class StockMovementService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final NotificationProvider? _notificationProvider;

  StockMovementService([this._notificationProvider]);

  /// Fetch all stock movements.
  Future<List<StockMovement>> fetchStockMovements() async {
    try {
      final response = await _supabase
          .from('stock_movements')
          .select('*, products(name), profiles(email)')
          .order('created_at', ascending: false);

      return (response as List).map((json) {
        final productName = json['products']?['name'] as String? ?? 'Unknown';
        final userEmail = json['profiles']?['email'] as String?;
        return StockMovement.fromJson(json, productName: productName, userEmail: userEmail);
      }).toList();
    } catch (e) {
      debugPrint('❌ fetchStockMovements error: $e');
      // Fallback: fetch without profiles (email) if profiles relation fails
      try {
        final response = await _supabase
            .from('stock_movements')
            .select('*, products(name)')
            .order('created_at', ascending: false);

        return (response as List).map((json) {
          final productName = json['products']?['name'] as String? ?? 'Unknown';
          return StockMovement.fromJson(json, productName: productName, userEmail: null);
        }).toList();
      } catch (fallbackError) {
        debugPrint('❌ Fallback fetch failed: $fallbackError');
        rethrow;
      }
    }
  }

  /// Fetch stock movements for a specific product.
  Future<List<StockMovement>> fetchProductMovements(String productId) async {
    try {
      final response = await _supabase
          .from('stock_movements')
          .select('*, products(name), profiles(email)')
          .eq('product_id', productId)
          .order('created_at', ascending: false);

      return (response as List).map((json) {
        final productName = json['products']?['name'] as String? ?? 'Unknown';
        final userEmail = json['profiles']?['email'] as String?;
        return StockMovement.fromJson(json, productName: productName, userEmail: userEmail);
      }).toList();
    } catch (e) {
      debugPrint('❌ fetchProductMovements error for product $productId: $e');
      rethrow;
    }
  }

  /// Generic movement recorder – increments the Stock badge unless [incrementBadge] is false.
  /// If [variantName] is provided, it will be included in the notes.
  Future<void> recordMovement({
    required String productId,
    required int quantityChange,
    required String movementType,
    String? referenceId,
    String? notes,
    String? variantName,
    bool incrementBadge = true,
  }) async {
    final userId = _supabase.auth.currentUser?.id;

    // Build notes with variant info if provided
    String finalNotes = notes ?? '';
    if (variantName != null && variantName.isNotEmpty) {
      finalNotes = finalNotes.isEmpty
          ? 'Variant: $variantName'
          : '$finalNotes (Variant: $variantName)';
    }

    final data = {
      'product_id': productId,
      'quantity_change': quantityChange,
      'movement_type': movementType,
      'reference_id': referenceId,
      'notes': finalNotes,
      'created_by': userId,
    };

    debugPrint('📝 Recording movement: $data');
    try {
      await _supabase.from('stock_movements').insert(data);
      debugPrint('✅ Movement recorded successfully');
      if (incrementBadge) {
        // Instead of increment, refresh the badge count for the current user
        await refreshBadgeForCurrentUser();
      }
    } on PostgrestException catch (e) {
      debugPrint('❌ Database error while recording movement: ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('❌ Failed to record movement: $e');
      rethrow;
    }
  }

  // ─── Refresh stock badge for the current user ──────────────────────
  Future<void> refreshBadgeForCurrentUser() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    try {
      final userService = UserService();
      final lastViewed = await userService.getLastViewedStockMovements(userId);
      var query = _supabase
          .from('stock_movements')
          .select('id');
      if (lastViewed != null) {
        query = query.gt('created_at', lastViewed.toUtc().toIso8601String());
      }
      // Use the count() method to get the total count
      final response = await query.count();
      final count = response.count;
      _notificationProvider?.setBadge('Stock', count ?? 0);
    } catch (e) {
      debugPrint('❌ refreshBadgeForCurrentUser error: $e');
    }
  }

  // ─── Convenience methods ──────────────────────────────────────

  Future<void> recordCreated(
    String productId,
    int initialStock, {
    String? notes,
    String? variantName,
  }) async {
    await recordMovement(
      productId: productId,
      quantityChange: initialStock,
      movementType: 'created',
      notes: notes ?? 'New product created',
      variantName: variantName,
    );
  }

  Future<void> recordRestock(
    String productId,
    int quantity, {
    String? notes,
    String? variantName,
  }) async {
    await recordMovement(
      productId: productId,
      quantityChange: quantity,
      movementType: 'restock',
      notes: notes ?? 'Restock',
      variantName: variantName,
    );
  }

  Future<void> recordSale(
    String productId,
    int quantity, {
    String? notes,
    String? variantName,
    bool incrementBadge = true,
  }) async {
    await recordMovement(
      productId: productId,
      quantityChange: -quantity,
      movementType: 'sale',
      notes: notes ?? 'Sale transaction',
      variantName: variantName,
      incrementBadge: incrementBadge,
    );
  }

  Future<void> recordReturn(
    String productId,
    int quantity, {
    String? notes,
    String? variantName,
  }) async {
    await recordMovement(
      productId: productId,
      quantityChange: quantity,
      movementType: 'return',
      notes: notes ?? 'Return',
      variantName: variantName,
    );
  }

  Future<void> recordAdjustment(
    String productId,
    int quantityChange, {
    String? notes,
    String? variantName,
  }) async {
    await recordMovement(
      productId: productId,
      quantityChange: quantityChange,
      movementType: 'adjustment',
      notes: notes ?? 'Manual adjustment',
      variantName: variantName,
    );
  }

  Future<void> recordArchive(
    String productId, {
    String? notes,
    String? variantName,
  }) async {
    await recordMovement(
      productId: productId,
      quantityChange: 0,
      movementType: 'archive',
      notes: notes ?? 'Product archived',
      variantName: variantName,
    );
  }

  Future<void> recordUnarchive(
    String productId, {
    String? notes,
    String? variantName,
  }) async {
    await recordMovement(
      productId: productId,
      quantityChange: 0,
      movementType: 'unarchive',
      notes: notes ?? 'Product unarchived',
      variantName: variantName,
    );
  }
}