// lib/services/product_service.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/product.dart';
import '../models/product_variant.dart';
import '../utils/logger.dart';

class ProductService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ─── Fetch all products ──────────────────────────────────────────
  Future<List<Product>> fetchProducts({bool includeArchived = false}) async {
    try {
      var query = _supabase
          .from('products')
          .select('*, suppliers(name), product_variants(*)');
      if (!includeArchived) {
        query = query.eq('is_archived', false);
      }
      final response = await query.order('name');
      return (response as List).map((json) => Product.fromJson(json)).toList();
    } catch (e) {
      AppLogger.error('fetchProducts error', error: e);
      rethrow;
    }
  }

  // ─── Fetch a single product with full details ──────────────────
  Future<Product?> fetchProduct(String productId) async {
    try {
      final response = await _supabase
          .from('products')
          .select('*, suppliers(name), product_variants(*)')
          .eq('id', productId)
          .maybeSingle();
      if (response == null) return null;
      return Product.fromJson(response);
    } catch (e) {
      AppLogger.error('fetchProduct error for $productId', error: e);
      return null;
    }
  }

  // ─── Create Product ──────────────────────────────────────────────
  Future<Product> createProduct(Product product) async {
    try {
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
    } catch (e) {
      AppLogger.error('createProduct error', error: e);
      rethrow;
    }
  }

  // ─── Update Product (with auto‑retry on version conflict) ──────
  Future<Product> updateProduct(Product product, {int retryCount = 0}) async {
    try {
      // Log the current version being sent
      debugPrint('🔄 updateProduct: id=${product.id}, version=${product.version} (retry $retryCount)');

      final data = product.toJson();
      data.remove('supplierName');
      data.remove('variants');
      
      final newVersion = product.version + 1;
      data['version'] = newVersion;

      final response = await _supabase
          .from('products')
          .update(data)
          .eq('id', product.id)
          .eq('version', product.version) // check old version
          .select('*, suppliers(name), product_variants(*)');

      if (response.isEmpty) {
        debugPrint('⚠️ Version conflict for product ${product.id}: client version=${product.version}, DB version is different');
        
        if (retryCount < 1) {
          // Fetch latest product from DB
          final latest = await fetchProduct(product.id);
          if (latest == null) {
            throw Exception('Product not found after conflict.');
          }
          debugPrint('🔄 Fetched latest product version: ${latest.version}');

          // Merge user's changes onto the latest product
          final merged = latest.copyWith(
            name: product.name,
            barcode: product.barcode,
            price: product.price,
            stock: product.stock,
            unitType: product.unitType,
            reorderLevel: product.reorderLevel,
            category: product.category,
            imageUrl: product.imageUrl,
            supplierId: product.supplierId,
            isArchived: product.isArchived,
            hasVariants: product.hasVariants,
            // Keep variants from latest (they may have changed), but if user updated variants, we should merge too.
            // For now, we keep latest variants; variant updates are handled separately.
            variants: latest.variants,
          );
          // Retry with merged product (increments retryCount)
          return await updateProduct(merged, retryCount: retryCount + 1);
        } else {
          throw Exception('Product was modified by another user. Please refresh and try again.');
        }
      }

      debugPrint('✅ Product updated successfully: id=${product.id}, new version=${newVersion}');
      return Product.fromJson(response.first);
    } on PostgrestException catch (e) {
      debugPrint('❌ PostgrestException: ${e.message}');
      if (e.code == 'PGRST204' && retryCount < 1) {
        final latest = await fetchProduct(product.id);
        if (latest == null) throw Exception('Product not found after conflict.');
        final merged = latest.copyWith(
          name: product.name,
          barcode: product.barcode,
          price: product.price,
          stock: product.stock,
          unitType: product.unitType,
          reorderLevel: product.reorderLevel,
          category: product.category,
          imageUrl: product.imageUrl,
          supplierId: product.supplierId,
          isArchived: product.isArchived,
          hasVariants: product.hasVariants,
          variants: latest.variants,
        );
        return await updateProduct(merged, retryCount: retryCount + 1);
      }
      rethrow;
    } catch (e) {
      debugPrint('❌ updateProduct error: $e');
      rethrow;
    }
  }

  // ─── Delete Product ──────────────────────────────────────────────
  Future<void> deleteProduct(String id) async {
    try {
      await _supabase.from('products').delete().eq('id', id);
      debugPrint('✅ Product deleted: $id');
    } catch (e) {
      debugPrint('❌ deleteProduct error: $e');
      rethrow;
    }
  }

  // ─── Archive Product (with auto‑retry) ──────────────────────────
  Future<Product> archiveProduct(String id, {int retryCount = 0}) async {
    try {
      final current = await _supabase
          .from('products')
          .select('version')
          .eq('id', id)
          .maybeSingle();
      if (current == null) throw Exception('Product not found');
      final currentVersion = current['version'] as int? ?? 1;

      final response = await _supabase
          .from('products')
          .update({
            'is_archived': true,
            'version': currentVersion + 1,
          })
          .eq('id', id)
          .eq('version', currentVersion)
          .select('*, suppliers(name), product_variants(*)');

      if (response.isEmpty) {
        if (retryCount < 1) {
          debugPrint('🔄 Retry archive for $id');
          return await archiveProduct(id, retryCount: retryCount + 1);
        }
        throw Exception('Product was modified by another user. Please refresh and try again.');
      }
      debugPrint('✅ Product archived: $id');
      return Product.fromJson(response.first);
    } catch (e) {
      debugPrint('❌ archiveProduct error: $e');
      rethrow;
    }
  }

  // ─── Unarchive Product (with auto‑retry) ────────────────────────
  Future<Product> unarchiveProduct(String id, {int retryCount = 0}) async {
    try {
      final current = await _supabase
          .from('products')
          .select('version')
          .eq('id', id)
          .maybeSingle();
      if (current == null) throw Exception('Product not found');
      final currentVersion = current['version'] as int? ?? 1;

      final response = await _supabase
          .from('products')
          .update({
            'is_archived': false,
            'version': currentVersion + 1,
          })
          .eq('id', id)
          .eq('version', currentVersion)
          .select('*, suppliers(name), product_variants(*)');

      if (response.isEmpty) {
        if (retryCount < 1) {
          debugPrint('🔄 Retry unarchive for $id');
          return await unarchiveProduct(id, retryCount: retryCount + 1);
        }
        throw Exception('Product was modified by another user. Please refresh and try again.');
      }
      debugPrint('✅ Product unarchived: $id');
      return Product.fromJson(response.first);
    } catch (e) {
      debugPrint('❌ unarchiveProduct error: $e');
      rethrow;
    }
  }

  // ─── Search Products ─────────────────────────────────────────────
  Future<List<Product>> searchProducts(String query, {bool includeArchived = false}) async {
    try {
      var queryBuilder = _supabase
          .from('products')
          .select('*, suppliers(name), product_variants(*)')
          .ilike('name', '%$query%');
      if (!includeArchived) {
        queryBuilder = queryBuilder.eq('is_archived', false);
      }
      final response = await queryBuilder.order('name');
      return (response as List).map((json) => Product.fromJson(json)).toList();
    } catch (e) {
      debugPrint('❌ searchProducts error: $e');
      rethrow;
    }
  }

  // ─── Variant CRUD (with auto‑retry) ─────────────────────────────
  Future<ProductVariant> createVariant(ProductVariant variant) async {
    try {
      final response = await _supabase
          .from('product_variants')
          .insert(variant.toJson())
          .select()
          .single();
      debugPrint('✅ Variant created: ${variant.variantName}');
      return ProductVariant.fromJson(response);
    } catch (e) {
      debugPrint('❌ createVariant error: $e');
      rethrow;
    }
  }

  Future<ProductVariant> updateVariant(ProductVariant variant, {int retryCount = 0}) async {
    try {
      debugPrint('🔄 updateVariant: id=${variant.id}, version=${variant.version} (retry $retryCount)');

      final data = variant.toJson();
      final newVersion = variant.version + 1;
      data['version'] = newVersion;

      final response = await _supabase
          .from('product_variants')
          .update(data)
          .eq('id', variant.id)
          .eq('version', variant.version)
          .select();

      if (response.isEmpty) {
        if (retryCount < 1) {
          final latest = await fetchVariant(variant.id);
          if (latest == null) throw Exception('Variant not found after conflict.');
          final merged = latest.copyWith(
            variantName: variant.variantName,
            price: variant.price,
            stock: variant.stock,
            unitType: variant.unitType,
            barcode: variant.barcode,
            sku: variant.sku,
            reorderLevel: variant.reorderLevel,
            isDefault: variant.isDefault,
            isArchived: variant.isArchived,
            imageUrl: variant.imageUrl,
          );
          return await updateVariant(merged, retryCount: retryCount + 1);
        }
        throw Exception('Variant was modified by another user. Please refresh and try again.');
      }

      debugPrint('✅ Variant updated: ${variant.variantName}');
      return ProductVariant.fromJson(response.first);
    } catch (e) {
      debugPrint('❌ updateVariant error: $e');
      rethrow;
    }
  }

  Future<ProductVariant> fetchVariant(String variantId) async {
    try {
      final response = await _supabase
          .from('product_variants')
          .select()
          .eq('id', variantId)
          .maybeSingle();
      if (response == null) throw Exception('Variant not found');
      return ProductVariant.fromJson(response);
    } catch (e) {
      debugPrint('❌ fetchVariant error: $e');
      rethrow;
    }
  }

  Future<void> deleteVariant(String id) async {
    try {
      await _supabase.from('product_variants').delete().eq('id', id);
      debugPrint('✅ Variant deleted: $id');
    } catch (e) {
      debugPrint('❌ deleteVariant error: $e');
      rethrow;
    }
  }

  Future<ProductVariant> archiveVariant(String variantId, {int retryCount = 0}) async {
    try {
      final current = await _supabase
          .from('product_variants')
          .select('version')
          .eq('id', variantId)
          .maybeSingle();
      if (current == null) throw Exception('Variant not found');
      final currentVersion = current['version'] as int? ?? 1;

      final response = await _supabase
          .from('product_variants')
          .update({
            'is_archived': true,
            'version': currentVersion + 1,
          })
          .eq('id', variantId)
          .eq('version', currentVersion)
          .select();

      if (response.isEmpty) {
        if (retryCount < 1) {
          debugPrint('🔄 Retry archive variant $variantId');
          return await archiveVariant(variantId, retryCount: retryCount + 1);
        }
        throw Exception('Variant was modified by another user. Please refresh and try again.');
      }
      debugPrint('✅ Variant archived: $variantId');
      return ProductVariant.fromJson(response.first);
    } catch (e) {
      debugPrint('❌ archiveVariant error: $e');
      rethrow;
    }
  }

  Future<ProductVariant> unarchiveVariant(String variantId, {int retryCount = 0}) async {
    try {
      final current = await _supabase
          .from('product_variants')
          .select('version')
          .eq('id', variantId)
          .maybeSingle();
      if (current == null) throw Exception('Variant not found');
      final currentVersion = current['version'] as int? ?? 1;

      final response = await _supabase
          .from('product_variants')
          .update({
            'is_archived': false,
            'version': currentVersion + 1,
          })
          .eq('id', variantId)
          .eq('version', currentVersion)
          .select();

      if (response.isEmpty) {
        if (retryCount < 1) {
          debugPrint('🔄 Retry unarchive variant $variantId');
          return await unarchiveVariant(variantId, retryCount: retryCount + 1);
        }
        throw Exception('Variant was modified by another user. Please refresh and try again.');
      }
      debugPrint('✅ Variant unarchived: $variantId');
      return ProductVariant.fromJson(response.first);
    } catch (e) {
      debugPrint('❌ unarchiveVariant error: $e');
      rethrow;
    }
  }

  // ─── Image Upload ──────────────────────────────────────────────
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