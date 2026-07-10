import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/supplier.dart';

class SupplierService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ─── Fetch suppliers ──────────────────────────────────────────────
  Future<List<Supplier>> fetchSuppliers({bool includeArchived = false}) async {
    try {
      var query = _supabase
          .from('suppliers')
          .select();
      if (!includeArchived) {
        query = query.eq('is_archived', false);
      }
      final response = await query.order('name');
      return (response as List).map((json) => Supplier.fromJson(json)).toList();
    } catch (e) {
      debugPrint('❌ fetchSuppliers error: $e');
      rethrow;
    }
  }

  // ─── Create supplier ──────────────────────────────────────────────
  Future<Supplier> createSupplier(Supplier supplier) async {
    try {
      final response = await _supabase
          .from('suppliers')
          .insert(supplier.toJson())
          .select()
          .single();
      debugPrint('✅ Supplier created: ${supplier.name}');
      return Supplier.fromJson(response);
    } catch (e) {
      debugPrint('❌ createSupplier error: $e');
      rethrow;
    }
  }

  // ─── Update supplier ──────────────────────────────────────────────
  Future<Supplier> updateSupplier(Supplier supplier) async {
    try {
      final response = await _supabase
          .from('suppliers')
          .update(supplier.toJson())
          .eq('id', supplier.id)
          .select()
          .single();
      debugPrint('✅ Supplier updated: ${supplier.name}');
      return Supplier.fromJson(response);
    } catch (e) {
      debugPrint('❌ updateSupplier error: $e');
      rethrow;
    }
  }

  // ─── Archive supplier ─────────────────────────────────────────────
  Future<Supplier> archiveSupplier(String id) async {
    try {
      final response = await _supabase
          .from('suppliers')
          .update({'is_archived': true})
          .eq('id', id)
          .select()
          .single();
      debugPrint('✅ Supplier archived: $id');
      return Supplier.fromJson(response);
    } catch (e) {
      debugPrint('❌ archiveSupplier error: $e');
      rethrow;
    }
  }

  // ─── Unarchive supplier ───────────────────────────────────────────
  Future<Supplier> unarchiveSupplier(String id) async {
    try {
      final response = await _supabase
          .from('suppliers')
          .update({'is_archived': false})
          .eq('id', id)
          .select()
          .single();
      debugPrint('✅ Supplier unarchived: $id');
      return Supplier.fromJson(response);
    } catch (e) {
      debugPrint('❌ unarchiveSupplier error: $e');
      rethrow;
    }
  }

  // ─── Delete supplier ──────────────────────────────────────────────
  Future<void> deleteSupplier(String id) async {
    try {
      await _supabase.from('suppliers').delete().eq('id', id);
      debugPrint('✅ Supplier deleted: $id');
    } catch (e) {
      debugPrint('❌ deleteSupplier error: $e');
      rethrow;
    }
  }

  // ─── Avatar Upload ────────────────────────────────────────────────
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

      final url = _supabase.storage.from('suppliers').getPublicUrl(path);
      debugPrint('✅ Supplier avatar uploaded: $url');
      return url;
    } catch (e) {
      debugPrint('❌ Supplier avatar upload error: $e');
      return null;
    }
  }
}