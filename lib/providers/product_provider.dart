import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/product.dart';
import '../models/product_variant.dart';
import '../services/product_service.dart';
import '../services/stock_movement_service.dart';
import '../providers/notification_provider.dart';

class ProductProvider extends ChangeNotifier {
  final ProductService _service = ProductService();
  late final StockMovementService _movementService;
  List<Product> _products = [];
  bool _isLoading = false;
  String? _error;
  RealtimeChannel? _channel;
  bool _includeArchived = false;

  List<Product> get products => _products;
  bool get isLoading => _isLoading;
  String? get error => _error;

  int get lowStockCount {
    int count = 0;
    for (final product in _products) {
      if (product.isArchived) continue;
      if (product.hasVariants && product.variants.isNotEmpty) {
        count += product.variants
            .where((v) => !v.isArchived && v.stock <= v.reorderLevel && v.stock > 0)
            .length;
      }
      if (product.isLowStock) count++;
    }
    return count;
  }

  ProductProvider({NotificationProvider? notificationProvider}) {
    _movementService = StockMovementService(notificationProvider);
    _subscribeToRealtime();
    loadProducts(includeArchived: false);
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }

  void _subscribeToRealtime() {
    final supabase = Supabase.instance.client;
    _channel = supabase
        .channel('public:products')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'products',
          callback: (payload) {
            debugPrint('🔄 Realtime event received: ${payload.eventType} on ${payload.table}');
            _refreshProducts();
          },
        )
        .subscribe((status, [error]) {
          if (error != null) {
            debugPrint('❌ Realtime subscription error: $error');
          } else {
            debugPrint('✅ Realtime subscribed to products');
          }
        });
  }

  Future<void> _refreshProducts() async {
    try {
      _products = await _service.fetchProducts(includeArchived: _includeArchived);
      notifyListeners();
    } catch (e) {
      debugPrint('Realtime refresh error: $e');
    }
  }

  Future<void> loadProducts({bool includeArchived = false}) async {
    _includeArchived = includeArchived;
    _setLoading(true);
    try {
      _products = await _service.fetchProducts(includeArchived: includeArchived);
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  // ─── Helper: safe movement recording ──────────────────────────
  Future<void> _safeRecord(Future<void> Function() recordFn) async {
    try {
      await recordFn();
    } catch (e) {
      debugPrint('⚠️ Movement recording failed (non‑critical): $e');
    }
  }

  // ─── Helper: find product safely ──────────────────────────────
  Product? _findProduct(String id) {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  // ─── Helper: find variant safely ──────────────────────────────
  (Product, ProductVariant)? _findVariant(String variantId) {
    for (final product in _products) {
      try {
        final variant = product.variants.firstWhere((v) => v.id == variantId);
        return (product, variant);
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  // ─── Helper: recalc product stock from variants (exclude archived) ──
  void _updateProductStockFromVariants(Product product) {
    final total = product.variants
        .where((v) => !v.isArchived)
        .fold(0, (sum, v) => sum + v.stock);
    final updated = product.copyWith(
      stock: total,
      updatedAt: DateTime.now(),
    );
    final index = _products.indexWhere((p) => p.id == product.id);
    if (index != -1) {
      _products[index] = updated;
    }
  }

  // ─── Helper: update local product with variant ────────────────
  void _updateLocalProductWithVariant(String productId, ProductVariant variant) {
    final productIndex = _products.indexWhere((p) => p.id == productId);
    if (productIndex == -1) return;

    final currentProduct = _products[productIndex];
    final existingIndex = currentProduct.variants.indexWhere((v) => v.id == variant.id);
    final newVariants = List<ProductVariant>.from(currentProduct.variants);
    if (existingIndex != -1) {
      newVariants[existingIndex] = variant;
    } else {
      newVariants.add(variant);
    }

    final updatedProduct = currentProduct.copyWith(
      variants: newVariants,
      hasVariants: newVariants.isNotEmpty,
      updatedAt: DateTime.now(),
    );
    _products[productIndex] = updatedProduct;

    _updateProductStockFromVariants(updatedProduct);
    notifyListeners();
  }

  // ─── Helper: build movement note for product changes ──────────
  String _buildProductChangeNote(Product oldProduct, Product newProduct) {
    final notes = <String>[];
    if (oldProduct.stock != newProduct.stock) {
      notes.add('Stock: ${oldProduct.stock} → ${newProduct.stock}');
    }
    if (oldProduct.price != newProduct.price) {
      notes.add('Price: ₱${oldProduct.price.toStringAsFixed(2)} → ₱${newProduct.price.toStringAsFixed(2)}');
    }
    if (oldProduct.name != newProduct.name) {
      notes.add('Name: "${oldProduct.name}" → "${newProduct.name}"');
    }
    if (notes.isEmpty) {
      return 'Product updated (no inventory changes)';
    }
    return notes.join('; ');
  }

  // ─── Helper: build movement note for variant changes ──────────
  String _buildVariantChangeNote(ProductVariant oldVariant, ProductVariant newVariant) {
    final notes = <String>[];
    if (oldVariant.stock != newVariant.stock) {
      notes.add('Stock: ${oldVariant.stock} → ${newVariant.stock}');
    }
    if (oldVariant.price != newVariant.price) {
      notes.add('Price: ₱${oldVariant.price.toStringAsFixed(2)} → ₱${newVariant.price.toStringAsFixed(2)}');
    }
    if (oldVariant.variantName != newVariant.variantName) {
      notes.add('Name: "${oldVariant.variantName}" → "${newVariant.variantName}"');
    }
    if (oldVariant.unitType != newVariant.unitType) {
      notes.add('Unit: ${oldVariant.unitType} → ${newVariant.unitType}');
    }
    if (oldVariant.isDefault != newVariant.isDefault) {
      notes.add('Default: ${oldVariant.isDefault} → ${newVariant.isDefault}');
    }
    if (notes.isEmpty) {
      return 'Variant updated (no changes)';
    }
    return notes.join('; ');
  }

  // ─── Product CRUD ──────────────────────────────────────────────────

  Future<void> addProduct(Product product) async {
    _setLoading(true);
    try {
      final newProduct = await _service.createProduct(product);
      if (!_includeArchived || !newProduct.isArchived) {
        _products.insert(0, newProduct);
      }
      _error = null;

      await _safeRecord(() => _movementService.recordCreated(
            newProduct.id,
            newProduct.stock,
            notes: 'New product added: ${newProduct.name}',
          ));

      notifyListeners();
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateProduct(
    Product product, {
    bool recordMovement = true,
    String? movementTypeOverride,
    String? movementNotes,
  }) async {
    _setLoading(true);
    try {
      final oldProduct = _products.firstWhere(
        (p) => p.id == product.id,
        orElse: () => product,
      );

      debugPrint('🔍 Old product: price=${oldProduct.price}, stock=${oldProduct.stock}');
      debugPrint('🔍 New product: price=${product.price}, stock=${product.stock}');

      final updated = await _service.updateProduct(product);
      final index = _products.indexWhere((p) => p.id == product.id);
      if (index != -1) {
        _products[index] = updated;
      } else if (!_includeArchived && !updated.isArchived) {
        _products.insert(0, updated);
      }
      _error = null;

      if (recordMovement) {
        final hasStockChange = oldProduct.stock != updated.stock;
        final hasPriceChange = oldProduct.price != updated.price;
        final hasNameChange = oldProduct.name != updated.name;

        debugPrint('🔍 Changes: stock=$hasStockChange, price=$hasPriceChange, name=$hasNameChange');

        if (hasStockChange || hasPriceChange || hasNameChange) {
          final diff = updated.stock - oldProduct.stock;
          final type = movementTypeOverride ?? 'adjustment';
          final note = movementNotes ?? _buildProductChangeNote(oldProduct, updated);

          debugPrint('📦 Recording movement: type=$type, diff=$diff, note=$note');

          if (type == 'sale') {
            await _safeRecord(() => _movementService.recordSale(
                  updated.id,
                  diff.abs(),
                  notes: note,
                ));
          } else if (type == 'restock') {
            await _safeRecord(() => _movementService.recordRestock(
                  updated.id,
                  diff,
                  notes: note,
                ));
          } else {
            await _safeRecord(() => _movementService.recordAdjustment(
                  updated.id,
                  diff,
                  notes: note,
                ));
          }
          debugPrint('✅ Movement recorded for product: ${updated.name}');
        } else {
          debugPrint('ℹ️ No changes detected – skipping movement.');
        }
      }

      notifyListeners();
    } catch (e) {
      _error = e.toString();
      debugPrint('❌ updateProduct error: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ─── Record only a price change ────────────────────────────────
  Future<void> recordPriceChange(String productId, double oldPrice, double newPrice) async {
    try {
      final note = 'Price: ₱${oldPrice.toStringAsFixed(2)} → ₱${newPrice.toStringAsFixed(2)}';
      debugPrint('📝 Recording price change: $note');
      await _movementService.recordAdjustment(
        productId,
        0,
        notes: note,
      );
      debugPrint('✅ Price change recorded');
    } catch (e) {
      debugPrint('❌ recordPriceChange error: $e');
    }
  }

  // ─── Variant Management ──────────────────────────────────────────

  Future<ProductVariant> addVariant(
    ProductVariant variant, {
    Uint8List? imageBytes,
    String? imageName,
  }) async {
    _setLoading(true);
    try {
      // Step 1: Create the variant (without image)
      final newVariant = await _service.createVariant(variant);
      _updateLocalProductWithVariant(variant.productId, newVariant);

      // Step 2: Upload image if provided
      if (imageBytes != null && imageName != null) {
        try {
          final uploadedUrl = await _service.uploadVariantImage(
            bytes: imageBytes,
            filename: imageName,
            variantId: newVariant.id,
          );
          final updatedVariant = newVariant.copyWith(imageUrl: uploadedUrl);
          final finalVariant = await _service.updateVariant(updatedVariant);
          _updateLocalProductWithVariant(variant.productId, finalVariant);
          _setLoading(false);
          return finalVariant;
        } catch (uploadError) {
          debugPrint('⚠️ Variant image upload failed: $uploadError');
          // Continue with the variant without image
          // We already added the variant without image, so just return it
          _setLoading(false);
          return newVariant;
        }
      }

      // Record variant creation movement
      await _safeRecord(() => _movementService.recordCreated(
            variant.productId,
            newVariant.stock,
            notes: 'New variant "${newVariant.variantName}" added to product',
          ));

      _setLoading(false);
      return newVariant;
    } catch (e) {
      _error = e.toString();
      _setLoading(false);
      rethrow;
    }
  }

  Future<ProductVariant> updateVariant(
    ProductVariant variant, {
    Uint8List? imageBytes,
    String? imageName,
  }) async {
    _setLoading(true);
    try {
      // ─── Get the old variant from the local product ──────────────
      final product = _findProduct(variant.productId);
      if (product == null) throw Exception('Product not found');
      final oldVariant = product.variants.firstWhere(
        (v) => v.id == variant.id,
        orElse: () => variant,
      );

      // ─── Upload new image if provided ──────────────────────────
      String? finalImageUrl = variant.imageUrl;
      if (imageBytes != null && imageName != null) {
        try {
          final uploadedUrl = await _service.uploadVariantImage(
            bytes: imageBytes,
            filename: imageName,
            variantId: variant.id,
          );
          finalImageUrl = uploadedUrl;
        } catch (uploadError) {
          debugPrint('⚠️ Variant image upload failed: $uploadError');
          // Keep existing image URL, don't override with null
        }
      }

      // ─── Update the variant ─────────────────────────────────────
      final updatedVariant = variant.copyWith(imageUrl: finalImageUrl);
      final finalVariant = await _service.updateVariant(updatedVariant);
      _updateLocalProductWithVariant(variant.productId, finalVariant);

      // ─── Detect changes and record movement if needed ──────────
      final hasStockChange = oldVariant.stock != finalVariant.stock;
      final hasPriceChange = oldVariant.price != finalVariant.price;
      final hasNameChange = oldVariant.variantName != finalVariant.variantName;
      final hasUnitChange = oldVariant.unitType != finalVariant.unitType;
      final hasDefaultChange = oldVariant.isDefault != finalVariant.isDefault;

      if (hasStockChange || hasPriceChange || hasNameChange || hasUnitChange || hasDefaultChange) {
        final diff = finalVariant.stock - oldVariant.stock;
        final note = _buildVariantChangeNote(oldVariant, finalVariant);
        debugPrint('📦 Recording variant change: diff=$diff, note=$note');
        await _safeRecord(() => _movementService.recordAdjustment(
              variant.productId,
              diff,
              notes: 'Variant "${finalVariant.variantName}" changed: $note',
            ));
        debugPrint('✅ Variant change recorded');
      }

      _setLoading(false);
      return finalVariant;
    } catch (e) {
      _error = e.toString();
      _setLoading(false);
      rethrow;
    }
  }

  Future<void> deleteVariant(String variantId, String productId) async {
    _setLoading(true);
    try {
      final product = _findProduct(productId);
      if (product == null) throw Exception('Product not found');
      final variant = product.variants.firstWhere((v) => v.id == variantId);

      await _service.deleteVariant(variantId);
      final productIndex = _products.indexWhere((p) => p.id == productId);
      if (productIndex != -1) {
        final currentProduct = _products[productIndex];
        final newVariants = currentProduct.variants.where((v) => v.id != variantId).toList();
        final updatedProduct = currentProduct.copyWith(
          variants: newVariants,
          hasVariants: newVariants.isNotEmpty,
          updatedAt: DateTime.now(),
        );
        _products[productIndex] = updatedProduct;
        _updateProductStockFromVariants(updatedProduct);

        await _safeRecord(() => _movementService.recordAdjustment(
              productId,
              -variant.stock,
              notes: 'Variant "${variant.variantName}" deleted (removed ${variant.stock} units)',
            ));

        _error = null;
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ─── Variant Archive / Unarchive ──────────────────────────────

  Future<void> archiveVariant(String variantId) async {
    _setLoading(true);
    try {
      final found = _findVariant(variantId);
      if (found == null) throw Exception('Variant not found');
      final product = found.$1;
      final variant = found.$2;

      if (variant.isArchived) throw Exception('Variant is already archived');

      final archived = await _service.archiveVariant(variantId);
      _updateLocalProductWithVariant(product.id, archived);

      await _safeRecord(() => _movementService.recordArchive(
            product.id,
            notes: 'Variant "${variant.variantName}" archived (variant)',
          ));

      _error = null;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> unarchiveVariant(String variantId) async {
    _setLoading(true);
    try {
      final found = _findVariant(variantId);
      if (found == null) throw Exception('Variant not found');
      final product = found.$1;
      final variant = found.$2;

      if (!variant.isArchived) throw Exception('Variant is not archived');

      final unarchived = await _service.unarchiveVariant(variantId);
      _updateLocalProductWithVariant(product.id, unarchived);

      await _safeRecord(() => _movementService.recordUnarchive(
            product.id,
            notes: 'Variant "${variant.variantName}" unarchived (variant)',
          ));

      _error = null;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ─── Variant Stock Operations ──────────────────────────────────

  Future<void> deductVariantStock(String variantId, int quantity, {String? notes}) async {
    final found = _findVariant(variantId);
    if (found == null) throw Exception('Variant not found');
    final product = found.$1;
    final variant = found.$2;
    if (variant.isArchived) throw Exception('Cannot modify stock of an archived variant');
    if (variant.stock < quantity) throw Exception('Insufficient stock for variant');

    final updatedVariant = variant.copyWith(
      stock: variant.stock - quantity,
      updatedAt: DateTime.now(),
    );
    _updateLocalProductWithVariant(product.id, updatedVariant);

    await _safeRecord(() => _movementService.recordSale(
          product.id,
          quantity,
          notes: notes ?? 'Sale: ${updatedVariant.variantName} (${variant.stock - quantity} left)',
        ));

    notifyListeners();
  }

  Future<void> restockVariant(String variantId, int quantity, {String? notes}) async {
    final found = _findVariant(variantId);
    if (found == null) throw Exception('Variant not found');
    final product = found.$1;
    final variant = found.$2;
    if (variant.isArchived) throw Exception('Cannot modify stock of an archived variant');

    final updatedVariant = variant.copyWith(
      stock: variant.stock + quantity,
      updatedAt: DateTime.now(),
    );
    _updateLocalProductWithVariant(product.id, updatedVariant);

    await _safeRecord(() => _movementService.recordRestock(
          product.id,
          quantity,
          notes: notes ?? 'Restock: ${updatedVariant.variantName} (+$quantity)',
        ));

    notifyListeners();
  }

  Future<void> adjustVariantStock(String variantId, int delta, {String? notes}) async {
    final found = _findVariant(variantId);
    if (found == null) throw Exception('Variant not found');
    final product = found.$1;
    final variant = found.$2;
    if (variant.isArchived) throw Exception('Cannot modify stock of an archived variant');
    if (variant.stock + delta < 0) throw Exception('Resulting stock cannot be negative');

    final updatedVariant = variant.copyWith(
      stock: variant.stock + delta,
      updatedAt: DateTime.now(),
    );
    _updateLocalProductWithVariant(product.id, updatedVariant);

    final sign = delta >= 0 ? '+' : '';
    await _safeRecord(() => _movementService.recordAdjustment(
          product.id,
          delta,
          notes: notes ?? 'Manual adjustment: ${updatedVariant.variantName} ($sign$delta)',
        ));

    notifyListeners();
  }

  // ─── Stock operations (for product) ─────────────────────────────

  Future<void> deductStock(String productId, int quantity, {String? notes}) async {
    final product = _findProduct(productId);
    if (product == null) throw Exception('Product not found');
    if (product.stock < quantity) throw Exception('Insufficient stock');

    final updatedProduct = product.copyWith(
      stock: product.stock - quantity,
      updatedAt: DateTime.now(),
    );
    await updateProduct(
      updatedProduct,
      recordMovement: true,
      movementTypeOverride: 'sale',
      movementNotes: notes ?? 'Sale: -$quantity units',
    );
  }

  Future<void> restock(String productId, int quantity, {String? notes}) async {
    final product = _findProduct(productId);
    if (product == null) throw Exception('Product not found');

    final updatedProduct = product.copyWith(
      stock: product.stock + quantity,
      updatedAt: DateTime.now(),
    );
    await updateProduct(
      updatedProduct,
      recordMovement: true,
      movementTypeOverride: 'restock',
      movementNotes: notes ?? 'Restock: +$quantity units',
    );
  }

  Future<void> adjustStock(String productId, int delta, {String? notes}) async {
    final product = _findProduct(productId);
    if (product == null) throw Exception('Product not found');
    if (product.stock + delta < 0) throw Exception('Resulting stock cannot be negative');

    final updatedProduct = product.copyWith(
      stock: product.stock + delta,
      updatedAt: DateTime.now(),
    );
    await updateProduct(
      updatedProduct,
      recordMovement: true,
      movementTypeOverride: 'adjustment',
      movementNotes: notes ?? 'Manual adjustment: ${delta >= 0 ? '+' : ''}$delta units',
    );
  }

  // ─── Archive / Unarchive (Product level) ──────────────────────

  Future<Product> archiveProduct(String id) async {
    _setLoading(true);
    try {
      final product = _findProduct(id);
      if (product == null) throw Exception('Product not found');
      debugPrint('📦 Archiving product: ${product.name} (ID: $id)');

      final archived = await _service.archiveProduct(id);
      final index = _products.indexWhere((p) => p.id == id);
      if (index != -1) {
        _products[index] = archived;
      }
      _error = null;

      debugPrint('📝 Recording archive movement...');
      await _movementService.recordArchive(
        id,
        notes: 'Product archived: ${product.name}',
      );
      debugPrint('✅ Archive movement recorded');

      notifyListeners();
      return archived;
    } catch (e) {
      debugPrint('❌ Archive failed: $e');
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<Product> unarchiveProduct(String id) async {
    _setLoading(true);
    try {
      final product = _findProduct(id);
      if (product == null) throw Exception('Product not found');
      debugPrint('📦 Unarchiving product: ${product.name} (ID: $id)');

      final unarchived = await _service.unarchiveProduct(id);
      final index = _products.indexWhere((p) => p.id == id);
      if (index != -1) {
        _products[index] = unarchived;
      } else {
        _products.insert(0, unarchived);
      }
      _error = null;

      debugPrint('📝 Recording unarchive movement...');
      await _movementService.recordUnarchive(
        id,
        notes: 'Product unarchived: ${product.name}',
      );
      debugPrint('✅ Unarchive movement recorded');

      notifyListeners();
      return unarchived;
    } catch (e) {
      debugPrint('❌ Unarchive failed: $e');
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ─── Delete ──────────────────────────────────────────────────────
  Future<void> deleteProduct(String id) async {
    _setLoading(true);
    try {
      await _service.deleteProduct(id);
      _products.removeWhere((p) => p.id == id);
      _error = null;
      notifyListeners();
    } catch (e) {
      if (e is PostgrestException && e.code == '23503') {
        throw Exception('Cannot delete product because it has been used in sales.\nArchive it instead.');
      }
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ─── Search ──────────────────────────────────────────────────────
  Future<void> searchProducts(String query) async {
    if (query.isEmpty) {
      await loadProducts(includeArchived: _includeArchived);
      return;
    }
    _setLoading(true);
    try {
      _products = await _service.searchProducts(query, includeArchived: _includeArchived);
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}