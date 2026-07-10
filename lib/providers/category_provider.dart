import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:retail_pos/models/category.dart';
import '../services/category_service.dart';
import '../services/notification_service_locator.dart';

class CategoryProvider extends ChangeNotifier {
  final CategoryService _service = CategoryService();
  List<Category> _categories = [];
  bool _isLoading = false;
  String? _error;
  bool _includeArchived = false;
  RealtimeChannel? _channel;
  Timer? _debounceTimer;
  static const _debounceDuration = Duration(milliseconds: 500);

  List<Category> get categories => _categories;
  bool get isLoading => _isLoading;
  String? get error => _error;

  CategoryProvider() {
    loadCategories();
    _subscribeToRealtime();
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
        .channel('public:categories')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'categories',
          callback: (payload) {
            debugPrint('🔄 Category real‑time event: ${payload.eventType}');
            _scheduleRefresh();
          },
        )
        .subscribe((status, [error]) {
          if (error != null) {
            debugPrint('❌ Category real‑time subscription error: $error');
            // Retry after a delay
            Future.delayed(const Duration(seconds: 5), () {
              if (_channel != null) {
                _channel?.subscribe();
              }
            });
          } else {
            debugPrint('✅ Subscribed to categories real‑time');
          }
        });
  }

  void _scheduleRefresh() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, _refreshCategories);
  }

  /// Refresh the category list silently (no loading spinner) with change detection.
  Future<void> _refreshCategories() async {
    try {
      final fresh = await _service.fetchCategories(includeArchived: _includeArchived);
      // Compare IDs to detect actual changes
      final oldIds = _categories.map((c) => c.id).toSet();
      final newIds = fresh.map((c) => c.id).toSet();
      if (oldIds.length != newIds.length || !oldIds.containsAll(newIds)) {
        _categories = fresh;
        notifyListeners();
        debugPrint('📬 Categories updated: ${_categories.length} total');
      } else {
        debugPrint('⏭️ No category changes – skipping rebuild');
      }
    } catch (e) {
      debugPrint('Category real‑time refresh error: $e');
    }
  }

  /// Load categories. If [forceRefresh] is false and data already exists,
  /// the network call is skipped (caching).
  Future<void> loadCategories({
    bool includeArchived = false,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _categories.isNotEmpty) {
      return;
    }

    _setLoading(true);
    try {
      _includeArchived = includeArchived;
      _categories = await _service.fetchCategories(includeArchived: includeArchived);
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> addCategory(Category category) async {
    _setLoading(true);
    try {
      final newCategory = await _service.createCategory(category);
      _categories.insert(0, newCategory);
      _error = null;
      notifyListeners();

      try {
        await NotificationServiceLocator.I.addNotification(
          title: 'New Category Added',
          message: 'Category "${newCategory.name}" was created.',
          icon: 'folder',
          color: 'success',
        );
      } catch (e) {
        debugPrint('⚠️ Failed to add category notification: $e');
      }
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateCategory(Category category) async {
    _setLoading(true);
    try {
      final updated = await _service.updateCategory(category);
      final index = _categories.indexWhere((c) => c.id == category.id);
      if (index != -1) _categories[index] = updated;
      _error = null;
      notifyListeners();

      try {
        await NotificationServiceLocator.I.addNotification(
          title: 'Category Updated',
          message: 'Category "${updated.name}" was updated.',
          icon: 'folder',
          color: 'info',
        );
      } catch (e) {
        debugPrint('⚠️ Failed to add category update notification: $e');
      }
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ─── Archive category ────────────────────────────────────────────
  Future<void> archiveCategory(String id) async {
    _setLoading(true);
    try {
      final updated = await _service.archiveCategory(id);
      final index = _categories.indexWhere((c) => c.id == id);
      if (index != -1) {
        _categories[index] = updated;
        if (!_includeArchived) {
          _categories.removeAt(index);
        }
      }
      _error = null;
      notifyListeners();

      try {
        await NotificationServiceLocator.I.addNotification(
          title: 'Category Archived',
          message: 'Category "${updated.name}" was archived.',
          icon: 'archive',
          color: 'warning',
        );
      } catch (e) {
        debugPrint('⚠️ Failed to add archive notification: $e');
      }
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ─── Unarchive category ──────────────────────────────────────────
  Future<void> unarchiveCategory(String id) async {
    _setLoading(true);
    try {
      final updated = await _service.unarchiveCategory(id);
      final index = _categories.indexWhere((c) => c.id == id);
      if (index != -1) {
        _categories[index] = updated;
      } else if (_includeArchived) {
        await loadCategories(includeArchived: _includeArchived, forceRefresh: true);
        return;
      }
      _error = null;
      notifyListeners();

      try {
        await NotificationServiceLocator.I.addNotification(
          title: 'Category Unarchived',
          message: 'Category "${updated.name}" was unarchived.',
          icon: 'folder',
          color: 'info',
        );
      } catch (e) {
        debugPrint('⚠️ Failed to add unarchive notification: $e');
      }
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> deleteCategory(String id) async {
    _setLoading(true);
    try {
      await _service.deleteCategory(id);
      _categories.removeWhere((c) => c.id == id);
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}