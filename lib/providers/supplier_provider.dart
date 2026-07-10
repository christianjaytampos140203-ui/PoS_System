import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/supplier.dart';
import '../services/supplier_service.dart';

class SupplierProvider extends ChangeNotifier {
  final SupplierService _service = SupplierService();
  List<Supplier> _suppliers = [];
  bool _isLoading = false;
  String? _error;
  RealtimeChannel? _channel;
  Timer? _debounceTimer;
  bool _includeArchived = false; // track the current filter state
  static const _debounceDuration = Duration(milliseconds: 500);

  List<Supplier> get suppliers => _suppliers;
  bool get isLoading => _isLoading;
  String? get error => _error;

  SupplierProvider() {
    loadSuppliers(); // initial load
    _subscribeToRealtime(); // start listening for changes
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _channel?.unsubscribe();
    super.dispose();
  }

  // ─── Real‑time subscription with debounce ──────────────────────
  void _subscribeToRealtime() {
    final supabase = Supabase.instance.client;
    _channel = supabase
        .channel('public:suppliers')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'suppliers',
          callback: (payload) {
            debugPrint('🔄 Supplier real‑time event: ${payload.eventType}');
            _scheduleRefresh();
          },
        )
        .subscribe((status, [error]) {
          if (error != null) {
            debugPrint('❌ Supplier real‑time subscription error: $error');
            // Retry after a delay
            Future.delayed(const Duration(seconds: 5), () {
              if (_channel != null) {
                _channel?.subscribe();
              }
            });
          } else {
            debugPrint('✅ Subscribed to suppliers real‑time');
          }
        });
  }

  void _scheduleRefresh() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, _refreshSuppliers);
  }

  /// Refresh the supplier list silently (no loading spinner) with change detection.
  Future<void> _refreshSuppliers() async {
    try {
      final fresh = await _service.fetchSuppliers(includeArchived: _includeArchived);
      // Compare IDs to detect actual changes
      final oldIds = _suppliers.map((s) => s.id).toSet();
      final newIds = fresh.map((s) => s.id).toSet();
      if (oldIds.length != newIds.length || !oldIds.containsAll(newIds)) {
        _suppliers = fresh;
        notifyListeners();
        debugPrint('📬 Suppliers updated: ${_suppliers.length} total');
      } else {
        debugPrint('⏭️ No supplier changes – skipping rebuild');
      }
    } catch (e) {
      debugPrint('Supplier real‑time refresh error: $e');
    }
  }

  /// Load suppliers. If [forceRefresh] is false and data already exists,
  /// the network call is skipped.
  Future<void> loadSuppliers({
    bool includeArchived = false,
    bool forceRefresh = false,
  }) async {
    // Skip if we already have data and not forcing refresh
    if (!forceRefresh && _suppliers.isNotEmpty) {
      return;
    }

    _setLoading(true);
    try {
      _includeArchived = includeArchived;
      _suppliers = await _service.fetchSuppliers(includeArchived: includeArchived);
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> addSupplier(Supplier supplier) async {
    _setLoading(true);
    try {
      final newSupplier = await _service.createSupplier(supplier);
      _suppliers.insert(0, newSupplier);
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateSupplier(Supplier supplier) async {
    _setLoading(true);
    try {
      final updated = await _service.updateSupplier(supplier);
      final index = _suppliers.indexWhere((s) => s.id == supplier.id);
      if (index != -1) _suppliers[index] = updated;
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> archiveSupplier(String id) async {
    _setLoading(true);
    try {
      final updated = await _service.archiveSupplier(id);
      final index = _suppliers.indexWhere((s) => s.id == id);
      if (index != -1) _suppliers[index] = updated;
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> unarchiveSupplier(String id) async {
    _setLoading(true);
    try {
      final updated = await _service.unarchiveSupplier(id);
      final index = _suppliers.indexWhere((s) => s.id == id);
      if (index != -1) _suppliers[index] = updated;
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> deleteSupplier(String id) async {
    _setLoading(true);
    try {
      await _service.deleteSupplier(id);
      _suppliers.removeWhere((s) => s.id == id);
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> uploadAvatar(
    String supplierId,
    Uint8List bytes,
    String filename,
  ) async {
    return await _service.uploadAvatar(
      supplierId: supplierId,
      bytes: bytes,
      filename: filename,
    );
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}