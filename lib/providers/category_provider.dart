import 'package:flutter/material.dart';
import '../models/category .dart';
import '../services/category_service.dart';

class CategoryProvider extends ChangeNotifier {
  final CategoryService _service = CategoryService();
  List<Category> _categories = [];
  bool _isLoading = false;
  String? _error;

  List<Category> get categories => _categories;
  bool get isLoading => _isLoading;
  String? get error => _error;

  CategoryProvider() {
    loadCategories(); // auto‑load on creation
  }

  Future<void> loadCategories() async {
    _setLoading(true);
    try {
      _categories = await _service.fetchCategories();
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