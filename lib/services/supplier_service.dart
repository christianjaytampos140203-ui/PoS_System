import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/supplier.dart';

class SupplierService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<Supplier>> fetchSuppliers() async {
    final response = await _supabase
        .from('suppliers')
        .select()
        .order('name');
    return (response as List).map((json) => Supplier.fromJson(json)).toList();
  }

  Future<Supplier> createSupplier(Supplier supplier) async {
    final response = await _supabase
        .from('suppliers')
        .insert(supplier.toJson())
        .select()
        .single();
    return Supplier.fromJson(response);
  }

  Future<Supplier> updateSupplier(Supplier supplier) async {
    final response = await _supabase
        .from('suppliers')
        .update(supplier.toJson())
        .eq('id', supplier.id)
        .select()
        .single();
    return Supplier.fromJson(response);
  }

  Future<void> deleteSupplier(String id) async {
    await _supabase.from('suppliers').delete().eq('id', id);
  }

  // ─── Avatar Upload (web-compatible: accepts bytes + filename) ──
  Future<String?> uploadAvatar({
    required String supplierId,
    required Uint8List bytes,
    required String filename,
  }) async {
    try {
      final extension = filename.split('.').last;
      final fileName = 'supplier_${supplierId}_${DateTime.now().millisecondsSinceEpoch}.$extension';
      final path = 'suppliers/$fileName';

      await _supabase.storage.from('suppliers').uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              cacheControl: '3600',
            ),
          );

      return _supabase.storage.from('suppliers').getPublicUrl(path);
    } catch (e) {
      debugPrint('❌ Supplier avatar upload error: $e');
      return null;
    }
  }
}