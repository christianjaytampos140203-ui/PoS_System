// lib/services/stock_movement_service.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/stock_movement.dart';
import '../models/movement_group.dart';
import '../models/sale.dart';
import '../providers/notification_provider.dart';
import 'user_service.dart';

class StockMovementService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final NotificationProvider? _notificationProvider;

  StockMovementService([this._notificationProvider]);

  // ─── Existing methods ──────────────────────────────────────────────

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

  // ─── NEW: Grouped movements by sale (with standalone separation) ──

  /// Fetches stock movements grouped by sale (reference_id).
  /// Movements with no reference_id (adjustments, price changes, archives, etc.)
  /// are each placed in their own separate group so they appear individually.
  Future<List<MovementGroup>> fetchGroupedMovements() async {
    // 1. Fetch all stock movements with product name and user email.
    final movementsResponse = await _supabase
        .from('stock_movements')
        .select('''
          *,
          products(name),
          profiles(email)
        ''')
        .order('created_at', ascending: false);

    final allMovements = (movementsResponse as List).map((json) {
      final productName = json['products']?['name'] as String? ?? 'Unknown';
      final userEmail = json['profiles']?['email'] as String?;
      return StockMovement.fromJson(json, productName: productName, userEmail: userEmail);
    }).toList();

    // 2. Collect all non‑null reference_ids (valid sale IDs).
    final referenceIds = allMovements
        .where((m) => m.referenceId != null)
        .map((m) => m.referenceId!)
        .toSet()
        .toList();

    // 3. Fetch sales for those reference_ids (if any).
    Map<String, Map<String, dynamic>> saleDataMap = {};
    if (referenceIds.isNotEmpty) {
      try {
        final salesResponse = await _supabase
            .from('sales')
            .select('''
              *,
              profiles!cashier_id(email, display_name)
            ''')
            .inFilter('id', referenceIds);

        for (var saleJson in salesResponse as List) {
          final id = saleJson['id'] as String;
          final profile = saleJson['profiles'] as Map<String, dynamic>?;
          final cashierEmail = profile?['email'] as String? ?? 'Unknown';
          final cashierDisplayName = profile?['display_name'] as String? ?? cashierEmail;
          saleDataMap[id] = {
            'sale': Sale.fromJson(saleJson),
            'cashierEmail': cashierEmail,
            'cashierDisplayName': cashierDisplayName,
          };
        }
      } catch (e) {
        debugPrint('⚠️ Could not fetch sales: $e');
        // Continue with empty sale data; groups will show "Unknown" cashier.
      }
    }

    // 4. Group movements by reference_id.
    final Map<String?, List<StockMovement>> groups = {};
    for (final m in allMovements) {
      groups.putIfAbsent(m.referenceId, () => []).add(m);
    }

    // 5. Build MovementGroup objects.
    final result = <MovementGroup>[];

    // 5a. Handle movements with null reference_id: each becomes its own group.
    final nullMovements = groups.remove(null) ?? [];
    for (final movement in nullMovements) {
      // Use a unique dummy referenceId to avoid collisions.
      final dummyRef = 'standalone_${movement.id}';
      final cashierName = movement.userEmail?.split('@').first ?? 'System';
      result.add(MovementGroup(
        referenceId: dummyRef,
        sale: null,
        cashierName: cashierName,
        saleDate: movement.createdAt,
        saleTotal: null,
        movements: [movement], // only one, no dedup needed
      ));
    }

    // 5b. Handle groups with real reference_ids (sales).
    for (final entry in groups.entries) {
      final refId = entry.key;
      final movements = entry.value;
      String cashierName = 'Unknown';
      DateTime? saleDate;
      double? saleTotal;
      Sale? sale;

      if (refId != null) {
        final saleInfo = saleDataMap[refId];
        if (saleInfo != null) {
          sale = saleInfo['sale'] as Sale?;
          cashierName = saleInfo['cashierDisplayName'] as String? ?? saleInfo['cashierEmail'] as String? ?? 'Unknown';
          if (sale != null) {
            saleDate = sale.createdAt;
            saleTotal = sale.total;
          }
        } else {
          // Sale not found – fallback
          if (movements.isNotEmpty) {
            cashierName = movements.first.userEmail?.split('@').first ?? 'Unknown';
            saleDate = movements.first.createdAt;
          }
        }
      }

      // Deduplicate movements within the group (sale group)
      final dedupedMovements = _deduplicateMovements(movements);

      result.add(MovementGroup(
        referenceId: refId,
        sale: sale,
        cashierName: cashierName,
        saleDate: saleDate,
        saleTotal: saleTotal,
        movements: dedupedMovements,
      ));
    }

    // 6. Sort groups by date descending (latest first).
    result.sort((a, b) {
      final dateA = a.saleDate ?? (a.movements.isNotEmpty ? a.movements.first.createdAt : DateTime(0));
      final dateB = b.saleDate ?? (b.movements.isNotEmpty ? b.movements.first.createdAt : DateTime(0));
      return dateB.compareTo(dateA);
    });

    return result;
  }

  /// Deduplicates movements within a group by merging entries with the same product_id
  /// (and variant_id if present) by summing their quantityChange.
  List<StockMovement> _deduplicateMovements(List<StockMovement> movements) {
    final map = <String, StockMovement>{};
    for (final m in movements) {
      final key = '${m.productId}_${m.variantId ?? 'null'}';
      if (map.containsKey(key)) {
        final existing = map[key]!;
        final merged = existing.copyWith(
          quantityChange: existing.quantityChange + m.quantityChange,
          notes: existing.notes != null && m.notes != null
              ? '${existing.notes} | ${m.notes}'
              : (existing.notes ?? m.notes),
          createdAt: existing.createdAt.isAfter(m.createdAt) ? existing.createdAt : m.createdAt,
        );
        map[key] = merged;
      } else {
        map[key] = m;
      }
    }
    return map.values.toList();
  }

  // ─── Generic movement recorder ───────────────────────────────────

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
      final response = await query.count();
      final count = response.count;
      _notificationProvider?.setBadge('Stock', count);
    } catch (e) {
      debugPrint('❌ refreshBadgeForCurrentUser error: $e');
    }
  }

  // ─── Convenience methods ──────────────────────────────────────────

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