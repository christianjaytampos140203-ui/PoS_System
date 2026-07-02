import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/product.dart';
import '../models/product_variant.dart';

class ProductService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<Product>> fetchProducts({bool includeArchived = false}) async {
    var query = _supabase
        .from('products')
        .select('*, suppliers(name), product_variants(*)');
    if (!includeArchived) {
      query = query.eq('is_archived', false);
    }
    final response = await query.order('name');
    return (response as List).map((json) => Product.fromJson(json)).toList();
  }

  Future<Product> createProduct(Product product) async {
    final data = product.toJson();
    data.remove('supplierName');
    data.remove('variants');

    final response = await _supabase
        .from('products')
        .insert(data)
        .select('*, suppliers(name)')
        .single();
    final productId = response['id'] as String;

    if (product.hasVariants && product.variants.isNotEmpty) {
      for (final variant in product.variants) {
        final variantData = variant.toJson();
        variantData['product_id'] = productId;
        await _supabase.from('product_variants').insert(variantData);
      }
    }

    final fullProduct = await _supabase
        .from('products')
        .select('*, suppliers(name), product_variants(*)')
        .eq('id', productId)
        .single();
    return Product.fromJson(fullProduct);
  }

  Future<Product> updateProduct(Product product) async {
    final data = product.toJson();
    data.remove('supplierName');
    data.remove('variants');

    await _supabase
        .from('products')
        .update(data)
        .eq('id', product.id);

    await _supabase
        .from('product_variants')
        .delete()
        .eq('product_id', product.id);

    if (product.hasVariants && product.variants.isNotEmpty) {
      for (final variant in product.variants) {
        final variantData = variant.toJson();
        variantData['product_id'] = product.id;
        await _supabase.from('product_variants').insert(variantData);
      }
    }

    final updatedProduct = await _supabase
        .from('products')
        .select('*, suppliers(name), product_variants(*)')
        .eq('id', product.id)
        .single();
    return Product.fromJson(updatedProduct);
  }

  Future<void> deleteProduct(String id) async {
    await _supabase.from('products').delete().eq('id', id);
  }

  Future<Product> archiveProduct(String id) async {
    final response = await _supabase
        .from('products')
        .update({'is_archived': true})
        .eq('id', id)
        .select('*, suppliers(name), product_variants(*)')
        .single();
    return Product.fromJson(response);
  }

  Future<Product> unarchiveProduct(String id) async {
    final response = await _supabase
        .from('products')
        .update({'is_archived': false})
        .eq('id', id)
        .select('*, suppliers(name), product_variants(*)')
        .single();
    return Product.fromJson(response);
  }

  Future<List<Product>> searchProducts(String query, {bool includeArchived = false}) async {
    var queryBuilder = _supabase
        .from('products')
        .select('*, suppliers(name), product_variants(*)')
        .ilike('name', '%$query%');
    if (!includeArchived) {
      queryBuilder = queryBuilder.eq('is_archived', false);
    }
    final response = await queryBuilder.order('name');
    return (response as List).map((json) => Product.fromJson(json)).toList();
  }

  // ─── Variant CRUD ──────────────────────────────────────────────
  Future<ProductVariant> createVariant(ProductVariant variant) async {
    try {
      final response = await _supabase
          .from('product_variants')
          .insert(variant.toJson())
          .select()
          .single();
      return ProductVariant.fromJson(response);
    } catch (e) {
      debugPrint('❌ createVariant failed: $e');
      debugPrint('Variant data: ${variant.toJson()}');
      rethrow;
    }
  }

  Future<ProductVariant> updateVariant(ProductVariant variant) async {
    final response = await _supabase
        .from('product_variants')
        .update(variant.toJson())
        .eq('id', variant.id)
        .select()
        .single();
    return ProductVariant.fromJson(response);
  }

  Future<ProductVariant> fetchVariant(String variantId) async {
    final response = await _supabase
        .from('product_variants')
        .select()
        .eq('id', variantId)
        .single();
    return ProductVariant.fromJson(response);
  }

  Future<void> deleteVariant(String id) async {
    await _supabase.from('product_variants').delete().eq('id', id);
  }

  Future<ProductVariant> archiveVariant(String variantId) async {
    final response = await _supabase
        .from('product_variants')
        .update({'is_archived': true})
        .eq('id', variantId)
        .select()
        .single();
    return ProductVariant.fromJson(response);
  }

  Future<ProductVariant> unarchiveVariant(String variantId) async {
    final response = await _supabase
        .from('product_variants')
        .update({'is_archived': false})
        .eq('id', variantId)
        .select()
        .single();
    return ProductVariant.fromJson(response);
  }

  // ─── Image Upload (throws detailed error) ──────────────────────
  Future<String> uploadImage({
    required Uint8List bytes,
    required String filename,
    required String productId,
  }) async {
    try {
      final extension = filename.split('.').last;
      final fileName = '${productId}_${DateTime.now().millisecondsSinceEpoch}.$extension';
      final path = 'products/$fileName';
      debugPrint('📤 Uploading image to: products/$path');

      await _supabase.storage.from('product_images').uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg', cacheControl: '3600'),
          );

      final url = _supabase.storage.from('product_images').getPublicUrl(path);
      debugPrint('✅ Image uploaded: $url');
      return url;
    } catch (e) {
      debugPrint('❌ Image upload failed: $e');
      throw Exception('Image upload failed: ${e.toString()}');
    }
  }

  Future<String> uploadVariantImage({
    required Uint8List bytes,
    required String filename,
    required String variantId,
  }) async {
    try {
      final extension = filename.split('.').last;
      final fileName = 'variant_${variantId}_${DateTime.now().millisecondsSinceEpoch}.$extension';
      final path = 'product_variants/$fileName';
      debugPrint('📤 Uploading variant image to: $path');

      await _supabase.storage.from('product_images').uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg', cacheControl: '3600'),
          );

      final url = _supabase.storage.from('product_images').getPublicUrl(path);
      debugPrint('✅ Variant image uploaded: $url');
      return url;
    } catch (e) {
      debugPrint('❌ Variant image upload failed: $e');
      throw Exception('Variant image upload failed: ${e.toString()}');
    }
  }
}