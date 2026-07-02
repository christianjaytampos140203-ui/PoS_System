import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/supplier.dart';
import '../services/supplier_service.dart';

class SupplierProvider extends ChangeNotifier {
  final SupplierService _service = SupplierService();
  List<Supplier> _suppliers = [];
  bool _isLoading = false;
  String? _error;

  List<Supplier> get suppliers => _suppliers;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadSuppliers() async {
    _setLoading(true);
    try {
      _suppliers = await _service.fetchSuppliers();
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

  // ─── Avatar Upload (web‑compatible: bytes + filename) ──────────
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