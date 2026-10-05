// lib/providers/product_provider.dart
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/product.dart';
import '../models/product_variant.dart';
import '../services/product_service.dart';
import '../services/stock_movement_service.dart';
import '../providers/notification_provider.dart';
import '../services/notification_service_locator.dart';
import '../services/low_stock_notifier.dart';
import '../utils/logger.dart';

class ProductProvider extends ChangeNotifier {
  final ProductService _service = ProductService();
  late final StockMovementService _movementService;
  final LowStockNotifier _lowStockNotifier = LowStockNotifier();

  List<Product> _products = [];
  bool _isLoading = false;
  String? _error;
  RealtimeChannel? _channel;
  bool _includeArchived = false;
  Timer? _debounceTimer;
  String _currentHash = '';
  static const _debounceDuration = Duration(milliseconds: 500);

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
    loadProducts(includeArchived: false, forceRefresh: false);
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
        .channel('public:products_and_variants')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'products',
          callback: (payload) {
            _scheduleRefresh();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'product_variants',
          callback: (payload) {
            _scheduleRefresh();
          },
        )
        .subscribe((status, [error]) {
          if (error != null) {
            Future.delayed(const Duration(seconds: 5), () {
              if (_channel != null) {
                _channel?.subscribe();
              }
            });
          }
        });
  }

  void _scheduleRefresh() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, _refreshProducts);
  }

  // ─── Helper: Compute hash for change detection ──────────────────
  String _computeHash(List<Product> products) {
    final buffer = StringBuffer();
    final sortedProducts = List<Product>.from(products)..sort((a, b) => a.id.compareTo(b.id));

    for (final product in sortedProducts) {
      buffer.write('${product.id}|${product.stock}|${product.price}|${product.name}|${product.isArchived}|${product.reorderLevel}|${product.version}');
      final sortedVariants = List<ProductVariant>.from(product.variants)..sort((a, b) => a.id.compareTo(b.id));
      for (final variant in sortedVariants) {
        buffer.write('|${variant.id}|${variant.stock}|${variant.price}|${variant.variantName}|${variant.isArchived}|${variant.reorderLevel}|${variant.version}');
      }
      buffer.write(';');
    }
    return buffer.toString();
  }

  // ─── Helper: Deduplicate variants in a product ──────────────────
  Product _deduplicateProductVariants(Product product) {
    final uniqueVariants = <ProductVariant>[];
    final seenIds = <String>{};
    for (final v in product.variants) {
      if (seenIds.add(v.id)) {
        uniqueVariants.add(v);
      }
    }
    return product.copyWith(variants: uniqueVariants);
  }

  Future<void> _refreshProducts() async {
    try {
      final fetched = await _service.fetchProducts(includeArchived: _includeArchived);
      final deduped = fetched.map((product) => _deduplicateProductVariants(product)).toList();
      final newHash = _computeHash(deduped);
      if (_currentHash != newHash) {
        _products = deduped;
        _currentHash = newHash;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('⚠️ Refresh error: $e');
    }
  }

  Future<void> loadProducts({bool includeArchived = false, bool forceRefresh = false}) async {
    if (!forceRefresh && _products.isNotEmpty && _includeArchived == includeArchived) {
      return;
    }

    _includeArchived = includeArchived;
    _setLoading(true);
    try {
      final fetched = await _service.fetchProducts(includeArchived: includeArchived);
      final deduped = fetched.map((product) => _deduplicateProductVariants(product)).toList();
      _products = deduped;
      _currentHash = _computeHash(deduped);
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  // ─── Fetch a single product ──────────────────────────────────────
  Future<Product?> fetchProduct(String productId) async {
    try {
      var product = await _service.fetchProduct(productId);
      if (product != null) {
        product = _deduplicateProductVariants(product);
        final index = _products.indexWhere((p) => p.id == productId);
        if (index != -1) {
          _products[index] = product;
        } else if (!_includeArchived || !product.isArchived) {
          _products.insert(0, product);
        }
        _currentHash = _computeHash(_products);
        notifyListeners();
      }
      return product;
    } catch (e) {
      return null;
    }
  }

  // ─── Helper: safe movement recording ──────────────────────────
  Future<void> _safeRecord(Future<void> Function() recordFn) async {
    try {
      await recordFn();
    } catch (e) {
      // silent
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
    final updated = product.copyWith(
      updatedAt: DateTime.now(),
    );
    final index = _products.indexWhere((p) => p.id == product.id);
    if (index != -1) {
      _products[index] = updated;
      _currentHash = _computeHash(_products);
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

    final uniqueVariants = <ProductVariant>[];
    final seenIds = <String>{};
    for (final v in newVariants) {
      if (seenIds.add(v.id)) {
        uniqueVariants.add(v);
      }
    }

    final updatedProduct = currentProduct.copyWith(
      variants: uniqueVariants,
      hasVariants: uniqueVariants.isNotEmpty,
      updatedAt: DateTime.now(),
    );
    _products[productIndex] = updatedProduct;
    _updateProductStockFromVariants(updatedProduct);
    _currentHash = _computeHash(_products);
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

  // ─── NEW: Helper to send low‑stock notifications ──────────────
  Future<void> _notifyStockChange({
    required int oldStock,
    required int newStock,
    required int reorderLevel,
    required String productName,
    String? variantName,
    required String productId,
    String? variantId,
  }) async {
    try {
      await _lowStockNotifier.checkAndNotify(
        oldStock: oldStock,
        newStock: newStock,
        reorderLevel: reorderLevel,
        productName: productName,
        variantName: variantName,
        productId: productId,
        variantId: variantId,
      );
    } catch (e) {
      // silent
    }
  }

  // ─── Product CRUD ──────────────────────────────────────────────────

  Future<void> addProduct(Product product) async {
    _setLoading(true);
    try {
      final newProduct = await _service.createProduct(product);
      final deduped = _deduplicateProductVariants(newProduct);
      if (!_includeArchived || !deduped.isArchived) {
        _products.insert(0, deduped);
      }
      _currentHash = _computeHash(_products);
      _error = null;

      await _safeRecord(() => _movementService.recordCreated(
            deduped.id,
            deduped.stock,
            notes: 'New product added: ${deduped.name}',
          ));

      notifyListeners();

      try {
        await NotificationServiceLocator.I.addNotification(
          title: 'New Product Added',
          message: '${deduped.name} was added to inventory.',
          icon: 'package',
          color: 'success',
        );
      } catch (e) {
        // silent
      }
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
      // Get old product for change detection (with current version)
      final oldProduct = _products.firstWhere(
        (p) => p.id == product.id,
        orElse: () => product,
      );

      // The service will auto-retry on version conflict
      final updated = await _service.updateProduct(product);
      final deduped = _deduplicateProductVariants(updated);
      
      // Update local list
      final index = _products.indexWhere((p) => p.id == product.id);
      if (index != -1) {
        _products[index] = deduped;
      } else if (!_includeArchived && !deduped.isArchived) {
        _products.insert(0, deduped);
      }
      _currentHash = _computeHash(_products);
      _error = null;

      final hasStockChange = oldProduct.stock != deduped.stock;
      final hasPriceChange = oldProduct.price != deduped.price;
      final hasNameChange = oldProduct.name != deduped.name;

      if (recordMovement) {
        if (hasStockChange || hasPriceChange || hasNameChange) {
          final diff = deduped.stock - oldProduct.stock;
          final type = movementTypeOverride ?? 'adjustment';
          final note = movementNotes ?? _buildProductChangeNote(oldProduct, deduped);

          if (type == 'sale') {
            await _safeRecord(() => _movementService.recordSale(
                  deduped.id,
                  diff.abs(),
                  notes: note,
                ));
          } else if (type == 'restock') {
            await _safeRecord(() => _movementService.recordRestock(
                  deduped.id,
                  diff,
                  notes: note,
                ));
          } else {
            await _safeRecord(() => _movementService.recordAdjustment(
                  deduped.id,
                  diff,
                  notes: note,
                ));
          }
        }
      }

      // ─── Low‑stock notification if stock changed ──────────────
      if (hasStockChange) {
        await _notifyStockChange(
          oldStock: oldProduct.stock,
          newStock: deduped.stock,
          reorderLevel: deduped.reorderLevel,
          productName: deduped.name,
          productId: deduped.id,
        );
      }

      notifyListeners();

      if (hasStockChange || hasPriceChange || hasNameChange) {
        try {
          String message = '';
          if (hasNameChange) message += 'Name: "${oldProduct.name}" → "${deduped.name}"';
          if (hasPriceChange) {
            if (message.isNotEmpty) message += '; ';
            message += 'Price: ₱${oldProduct.price.toStringAsFixed(2)} → ₱${deduped.price.toStringAsFixed(2)}';
          }
          if (hasStockChange) {
            if (message.isNotEmpty) message += '; ';
            message += 'Stock: ${oldProduct.stock} → ${deduped.stock}';
          }
          await NotificationServiceLocator.I.addNotification(
            title: 'Product Updated',
            message: message,
            icon: 'package',
            color: 'info',
          );
        } catch (e) {
          // silent
        }
      }
    } on Exception catch (e) {
      // If conflict persists after retry, show user-friendly error
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ─── Record only a price change ────────────────────────────────
  Future<void> recordPriceChange(String productId, double oldPrice, double newPrice) async {
    try {
      final note = 'Price: ₱${oldPrice.toStringAsFixed(2)} → ₱${newPrice.toStringAsFixed(2)}';
      await _movementService.recordAdjustment(
        productId,
        0,
        notes: note,
      );
    } catch (e) {
      // silent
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
      final newVariant = await _service.createVariant(variant);
      _updateLocalProductWithVariant(variant.productId, newVariant);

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
          _setLoading(false);
          return newVariant;
        }
      }

      await _safeRecord(() => _movementService.recordCreated(
            variant.productId,
            newVariant.stock,
            notes: 'New variant "${newVariant.variantName}" added to product',
          ));

      try {
        final product = _findProduct(variant.productId);
        final productName = product?.name ?? 'Unknown Product';
        await NotificationServiceLocator.I.addNotification(
          title: 'New Variant Added',
          message: 'Variant "${newVariant.variantName}" added to $productName.',
          icon: 'package',
          color: 'success',
        );
      } catch (e) {
        // silent
      }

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
      final product = _findProduct(variant.productId);
      if (product == null) throw Exception('Product not found');
      final oldVariant = product.variants.firstWhere(
        (v) => v.id == variant.id,
        orElse: () => variant,
      );
      final oldStock = oldVariant.stock;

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
          // silent
        }
      }

      final updatedVariant = variant.copyWith(imageUrl: finalImageUrl);
      final finalVariant = await _service.updateVariant(updatedVariant);
      _updateLocalProductWithVariant(variant.productId, finalVariant);

      final hasStockChange = oldVariant.stock != finalVariant.stock;
      final hasPriceChange = oldVariant.price != finalVariant.price;
      final hasNameChange = oldVariant.variantName != finalVariant.variantName;
      final hasUnitChange = oldVariant.unitType != finalVariant.unitType;
      final hasDefaultChange = oldVariant.isDefault != finalVariant.isDefault;

      // ─── Low‑stock notification if stock changed ──────────────
      if (hasStockChange) {
        final newStock = finalVariant.stock;
        await _notifyStockChange(
          oldStock: oldStock,
          newStock: newStock,
          reorderLevel: finalVariant.reorderLevel,
          productName: product.name,
          variantName: finalVariant.variantName,
          productId: product.id,
          variantId: finalVariant.id,
        );
      }

      if (hasStockChange || hasPriceChange || hasNameChange || hasUnitChange || hasDefaultChange) {
        final diff = finalVariant.stock - oldVariant.stock;
        final note = _buildVariantChangeNote(oldVariant, finalVariant);
        await _safeRecord(() => _movementService.recordAdjustment(
              variant.productId,
              diff,
              notes: 'Variant "${finalVariant.variantName}" changed: $note',
            ));
      }

      if (hasStockChange || hasPriceChange || hasNameChange || hasUnitChange || hasDefaultChange) {
        try {
          String message = '';
          if (hasNameChange) message += 'Name: "${oldVariant.variantName}" → "${finalVariant.variantName}"';
          if (hasPriceChange) {
            if (message.isNotEmpty) message += '; ';
            message += 'Price: ₱${oldVariant.price.toStringAsFixed(2)} → ₱${finalVariant.price.toStringAsFixed(2)}';
          }
          if (hasStockChange) {
            if (message.isNotEmpty) message += '; ';
            message += 'Stock: ${oldVariant.stock} → ${finalVariant.stock}';
          }
          await NotificationServiceLocator.I.addNotification(
            title: 'Variant Updated',
            message: message,
            icon: 'package',
            color: 'info',
          );
        } catch (e) {
          // silent
        }
      }

      _setLoading(false);
      return finalVariant;
    } on Exception catch (e) {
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
        _currentHash = _computeHash(_products);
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
      _currentHash = _computeHash(_products);
      notifyListeners();

      try {
        await NotificationServiceLocator.I.addNotification(
          title: 'Variant Archived',
          message: 'Variant "${variant.variantName}" was archived.',
          icon: 'archive',
          color: 'warning',
        );
      } catch (e) {
        // silent
      }
    } on Exception catch (e) {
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
      _currentHash = _computeHash(_products);
      notifyListeners();

      try {
        await NotificationServiceLocator.I.addNotification(
          title: 'Variant Unarchived',
          message: 'Variant "${variant.variantName}" was unarchived.',
          icon: 'package',
          color: 'info',
        );
      } catch (e) {
        // silent
      }
    } on Exception catch (e) {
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
    final oldStock = variant.stock;
    final newStock = oldStock - quantity;

    final updatedVariant = variant.copyWith(
      stock: newStock,
      updatedAt: DateTime.now(),
    );
    _updateLocalProductWithVariant(product.id, updatedVariant);

    await _safeRecord(() => _movementService.recordSale(
          product.id,
          quantity,
          notes: notes ?? 'Sale: ${updatedVariant.variantName} ($newStock left)',
        ));

    _currentHash = _computeHash(_products);
    notifyListeners();

    await _notifyStockChange(
      oldStock: oldStock,
      newStock: newStock,
      reorderLevel: updatedVariant.reorderLevel,
      productName: product.name,
      variantName: updatedVariant.variantName,
      productId: product.id,
      variantId: updatedVariant.id,
    );
  }

  Future<void> restockVariant(String variantId, int quantity, {String? notes}) async {
    final found = _findVariant(variantId);
    if (found == null) throw Exception('Variant not found');
    final product = found.$1;
    final variant = found.$2;
    if (variant.isArchived) throw Exception('Cannot modify stock of an archived variant');
    final oldStock = variant.stock;
    final newStock = oldStock + quantity;

    final updatedVariant = variant.copyWith(
      stock: newStock,
      updatedAt: DateTime.now(),
    );
    _updateLocalProductWithVariant(product.id, updatedVariant);

    await _safeRecord(() => _movementService.recordRestock(
          product.id,
          quantity,
          notes: notes ?? 'Restock: ${updatedVariant.variantName} (+$quantity)',
        ));

    _currentHash = _computeHash(_products);
    notifyListeners();

    await _notifyStockChange(
      oldStock: oldStock,
      newStock: newStock,
      reorderLevel: updatedVariant.reorderLevel,
      productName: product.name,
      variantName: updatedVariant.variantName,
      productId: product.id,
      variantId: updatedVariant.id,
    );
  }

  Future<void> adjustVariantStock(String variantId, int delta, {String? notes}) async {
    final found = _findVariant(variantId);
    if (found == null) throw Exception('Variant not found');
    final product = found.$1;
    final variant = found.$2;
    if (variant.isArchived) throw Exception('Cannot modify stock of an archived variant');
    if (variant.stock + delta < 0) throw Exception('Resulting stock cannot be negative');
    final oldStock = variant.stock;
    final newStock = oldStock + delta;

    final updatedVariant = variant.copyWith(
      stock: newStock,
      updatedAt: DateTime.now(),
    );
    _updateLocalProductWithVariant(product.id, updatedVariant);

    final sign = delta >= 0 ? '+' : '';
    await _safeRecord(() => _movementService.recordAdjustment(
          product.id,
          delta,
          notes: notes ?? 'Manual adjustment: ${updatedVariant.variantName} ($sign$delta)',
        ));

    _currentHash = _computeHash(_products);
    notifyListeners();

    await _notifyStockChange(
      oldStock: oldStock,
      newStock: newStock,
      reorderLevel: updatedVariant.reorderLevel,
      productName: product.name,
      variantName: updatedVariant.variantName,
      productId: product.id,
      variantId: updatedVariant.id,
    );
  }

  // ─── Stock operations (for product) ─────────────────────────────

  Future<void> deductStock(String productId, int quantity, {String? notes}) async {
    final product = _findProduct(productId);
    if (product == null) throw Exception('Product not found');
    if (product.stock < quantity) throw Exception('Insufficient stock');
    final oldStock = product.stock;
    final newStock = oldStock - quantity;
    final updatedProduct = product.copyWith(
      stock: newStock,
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
    final oldStock = product.stock;
    final newStock = oldStock + quantity;
    final updatedProduct = product.copyWith(
      stock: newStock,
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
    final oldStock = product.stock;
    final newStock = oldStock + delta;
    final updatedProduct = product.copyWith(
      stock: newStock,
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

      final archived = await _service.archiveProduct(id);
      final deduped = _deduplicateProductVariants(archived);
      final index = _products.indexWhere((p) => p.id == id);
      if (index != -1) {
        _products[index] = deduped;
      }
      _currentHash = _computeHash(_products);
      _error = null;

      await _movementService.recordArchive(
        id,
        notes: 'Product archived: ${product.name}',
      );

      notifyListeners();

      try {
        await NotificationServiceLocator.I.addNotification(
          title: 'Product Archived',
          message: '${product.name} was archived.',
          icon: 'archive',
          color: 'warning',
        );
      } catch (e) {
        // silent
      }

      return deduped;
    } on Exception catch (e) {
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

      final unarchived = await _service.unarchiveProduct(id);
      final deduped = _deduplicateProductVariants(unarchived);
      final index = _products.indexWhere((p) => p.id == id);
      if (index != -1) {
        _products[index] = deduped;
      } else {
        _products.insert(0, deduped);
      }
      _currentHash = _computeHash(_products);
      _error = null;

      await _movementService.recordUnarchive(
        id,
        notes: 'Product unarchived: ${product.name}',
      );

      notifyListeners();

      try {
        await NotificationServiceLocator.I.addNotification(
          title: 'Product Unarchived',
          message: '${product.name} was unarchived.',
          icon: 'package',
          color: 'info',
        );
      } catch (e) {
        // silent
      }

      return deduped;
    } on Exception catch (e) {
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
      _currentHash = _computeHash(_products);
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
      await loadProducts(includeArchived: _includeArchived, forceRefresh: false);
      return;
    }
    _setLoading(true);
    try {
      final fetched = await _service.searchProducts(query, includeArchived: _includeArchived);
      final deduped = fetched.map((product) => _deduplicateProductVariants(product)).toList();
      _products = deduped;
      _currentHash = _computeHash(deduped);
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