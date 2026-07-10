import 'dart:async';
import 'package:flutter/material.dart';
import '../models/search_result.dart';
import '../services/search_service.dart';

class SearchProvider extends ChangeNotifier {
  final SearchService _service = SearchService();

  String _query = '';
  String _filter = 'all';
  bool _includeArchived = false;
  List<SearchResult> _allResults = [];        // full result set from the last search
  List<SearchResult> _filteredResults = [];   // filtered version shown in UI
  bool _isLoading = false;
  String? _error;
  Timer? _debounceTimer;

  // Keyboard navigation state
  int _selectedIndex = -1;

  String get query => _query;
  String get filter => _filter;
  bool get includeArchived => _includeArchived;
  List<SearchResult> get results => _filteredResults;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get selectedIndex => _selectedIndex;

  // ─── Search with debounce ─────────────────────────────────────────

  void search(String query, {bool debounce = true}) {
    _query = query.trim();
    _selectedIndex = -1;

    if (_query.isEmpty) {
      _allResults = [];
      _filteredResults = [];
      _debounceTimer?.cancel();
      notifyListeners();
      return;
    }

    if (debounce) {
      _debounceTimer?.cancel();
      // ─── REDUCED debounce from 300ms to 150ms ────────────────────
      _debounceTimer = Timer(const Duration(milliseconds: 150), () => _performSearch());
    } else {
      _performSearch();
    }
  }

  Future<void> _performSearch() async {
    _setLoading(true);
    _error = null;

    try {
      // Fetch all results at once (limit = 1000, suitable for most stores)
      final results = await _service.search(
        query: _query,
        filter: 'all',            // always fetch all types, we filter locally
        page: 1,
        limit: 1000,
        includeArchived: _includeArchived,
      );

      _allResults = results;
      _applyFilter();
    } catch (e) {
      _error = e.toString();
      _allResults = [];
      _filteredResults = [];
    } finally {
      _setLoading(false);
    }
  }

  // ─── Client‑side filtering ────────────────────────────────────────

  void _applyFilter() {
    if (_filter == 'all') {
      _filteredResults = List.from(_allResults);
    } else {
      _filteredResults = _allResults.where((r) => r.type == _filter).toList();
    }
    // Reset selection if out of bounds
    if (_selectedIndex >= _filteredResults.length) {
      _selectedIndex = -1;
    }
    notifyListeners();
  }

  // ─── Filter / Archived toggle ─────────────────────────────────────

  void setFilter(String newFilter) {
    if (_filter == newFilter) return;
    _filter = newFilter;
    _applyFilter();  // no new network request
  }

  void toggleIncludeArchived(bool value) {
    if (_includeArchived == value) return;
    _includeArchived = value;
    // Re‑fetch because the archived flag affects the result set
    _performSearch();
  }

  // ─── Keyboard navigation ──────────────────────────────────────────

  void selectNext() {
    if (_filteredResults.isEmpty) return;
    if (_selectedIndex < _filteredResults.length - 1) {
      _selectedIndex++;
    } else {
      _selectedIndex = 0;
    }
    notifyListeners();
  }

  void selectPrevious() {
    if (_filteredResults.isEmpty) return;
    if (_selectedIndex > 0) {
      _selectedIndex--;
    } else {
      _selectedIndex = _filteredResults.length - 1;
    }
    notifyListeners();
  }

  SearchResult? get selectedResult {
    if (_selectedIndex >= 0 && _selectedIndex < _filteredResults.length) {
      return _filteredResults[_selectedIndex];
    }
    return null;
  }

  void clearSelection() {
    _selectedIndex = -1;
    notifyListeners();
  }

  // ─── Clear ────────────────────────────────────────────────────────

  void clear() {
    _query = '';
    _allResults = [];
    _filteredResults = [];
    _selectedIndex = -1;
    _debounceTimer?.cancel();
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
}