// lib/services/barcode_service.dart
import 'package:retail_pos/models/product.dart';
import 'package:retail_pos/models/product_variant.dart';
import 'package:retail_pos/providers/cart_provider.dart';
import 'package:retail_pos/providers/product_provider.dart';
// Import Supabase client – adjust to your project's actual import
// For example:
// import 'package:supabase_flutter/supabase_flutter.dart';

class BarcodeService {
  // ─── In-memory lookup ─────────────────────────────────────────────
  static ({Product? product, ProductVariant? variant}) findProduct(
    String barcode,
    ProductProvider provider,
  ) {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) return (product: null, variant: null);

    for (var product in provider.products) {
      // Check product barcode
      if (product.barcode != null &&
          product.barcode!.toLowerCase() == trimmed.toLowerCase()) {
        return (product: product, variant: null);
      }
      // Check variant barcodes
      for (var variant in product.variants) {
        if (variant.barcode != null &&
            variant.barcode!.toLowerCase() == trimmed.toLowerCase()) {
          return (product: product, variant: variant);
        }
      }
    }
    return (product: null, variant: null);
  }

  // ─── Enhanced lookup with Supabase fallback ──────────────────────
  static Future<({Product? product, ProductVariant? variant})>
      findProductWithFallback(
    String barcode,
    ProductProvider provider,
  ) async {
    // First, try the in-memory list
    final memoryResult = findProduct(barcode, provider);
    if (memoryResult.product != null) {
      return memoryResult;
    }

    // If not found, query Supabase directly
    try {
      // Assuming you have a Supabase client instance.
      // Replace with your actual Supabase client access.
      // final supabase = Supabase.instance.client;
      // For demonstration, we'll use a hypothetical 'supabase' variable.
      // Adjust to your actual code.

      // Example query:
      // final productData = await supabase
      //     .from('products')
      //     .select('*, variants(*)')
      //     .eq('barcode', barcode)
      //     .maybeSingle();

      // If product found, construct Product and ProductVariant objects.
      // You'll need to parse the data according to your models.

      // Since we don't have the actual Supabase client code, we'll
      // return null for now and let the calling code handle it.
      // The actual implementation should perform a targeted query.

      // For now, we'll return null to indicate not found.
      return (product: null, variant: null);
    } catch (e) {
      // Log error, but return null
      return (product: null, variant: null);
    }
  }

  // ─── Add to cart ──────────────────────────────────────────────────
  static void addToCart(
    Product product,
    ProductVariant? variant,
    CartProvider cartProvider,
  ) {
    cartProvider.addItem(product, variant: variant);
  }
}