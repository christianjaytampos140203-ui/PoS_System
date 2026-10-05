// lib/providers/cart_provider.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../models/product_variant.dart';
import '../models/sale.dart';
import '../services/sale_service.dart';
import '../services/stock_movement_service.dart';
import '../providers/notification_provider.dart';
import '../services/notification_service_locator.dart';
import '../services/low_stock_notifier.dart';
import 'auth_provider.dart';
import 'product_provider.dart';
import 'sales_provider.dart';

class CartItem {
  final Product product;
  final ProductVariant? variant;
  int quantity;

  CartItem({
    required this.product,
    this.variant,
    this.quantity = 1,
  });

  String get key => variant != null ? '${product.id}_${variant!.id}' : product.id;
  double get effectivePrice => variant?.price ?? product.price;
  int get effectiveStock => variant?.stock ?? product.stock;
  double get total => effectivePrice * quantity;
  bool get isAvailable {
    if (product.isArchived) return false;
    if (variant != null && variant!.isArchived) return false;
    return effectiveStock > 0;
  }
}

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];
  double _discount = 0.0;
  bool _isDiscountPercentage = true;
  double _taxRate = 0.12;
  bool _applyTax = false;

  Map<String, int> get reservedQuantities {
    final map = <String, int>{};
    for (final item in _items) {
      final key = item.key;
      map[key] = (map[key] ?? 0) + item.quantity;
    }
    return map;
  }

  List<CartItem> get items => _items;
  double get subtotal => _items.fold(0, (sum, item) => sum + item.total);
  double get discountAmount {
    if (_discount == 0) return 0;
    return _isDiscountPercentage
        ? subtotal * (_discount / 100)
        : _discount.clamp(0, subtotal);
  }
  double get taxableAmount => subtotal - discountAmount;
  double get taxAmount => _applyTax ? taxableAmount * _taxRate : 0;
  double get total => taxableAmount + taxAmount;
  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);

  double get discount => _discount;
  bool get isDiscountPercentage => _isDiscountPercentage;
  double get taxRate => _taxRate;
  bool get applyTax => _applyTax;

  int getAvailableStock(Product product, {ProductVariant? variant}) {
    if (product.isArchived) return 0;
    if (variant != null && variant.isArchived) return 0;
    final key = variant != null ? '${product.id}_${variant.id}' : product.id;
    final reserved = reservedQuantities[key] ?? 0;
    final totalStock = variant?.stock ?? product.stock;
    return totalStock - reserved;
  }

  bool canAddItem(Product product, {ProductVariant? variant}) {
    if (product.isArchived) return false;
    if (variant != null && variant.isArchived) return false;
    return getAvailableStock(product, variant: variant) > 0;
  }

  void addItem(Product product, {ProductVariant? variant}) {
    if (!canAddItem(product, variant: variant)) {
      debugPrint('⚠️ Cannot add item: product or variant is archived or out of stock');
      return;
    }
    final key = variant != null ? '${product.id}_${variant.id}' : product.id;
    final existingIndex = _items.indexWhere((item) => item.key == key);
    if (existingIndex != -1) {
      final newQuantity = _items[existingIndex].quantity + 1;
      final totalStock = variant?.stock ?? product.stock;
      if (newQuantity > totalStock) {
        debugPrint('⚠️ Cannot increase quantity beyond available stock');
        return;
      }
      _items[existingIndex].quantity = newQuantity;
    } else {
      _items.add(CartItem(product: product, variant: variant, quantity: 1));
    }
    notifyListeners();
  }

  void incrementItem(Product product, {ProductVariant? variant}) {
    final key = variant != null ? '${product.id}_${variant.id}' : product.id;
    final index = _items.indexWhere((item) => item.key == key);
    if (index == -1) return;
    final item = _items[index];
    final available = getAvailableStock(product, variant: variant);
    if (available <= 0) {
      debugPrint('⚠️ Cannot increment: no available stock');
      return;
    }
    final totalStock = variant?.stock ?? product.stock;
    if (item.quantity + 1 > totalStock) {
      debugPrint('⚠️ Cannot exceed available stock');
      return;
    }
    item.quantity++;
    notifyListeners();
  }

  void decrementItem(Product product, {ProductVariant? variant}) {
    final key = variant != null ? '${product.id}_${variant.id}' : product.id;
    final index = _items.indexWhere((item) => item.key == key);
    if (index == -1) return;
    final item = _items[index];
    if (item.quantity > 1) {
      item.quantity--;
    } else {
      _items.removeAt(index);
    }
    notifyListeners();
  }

  void removeItem(Product product, {ProductVariant? variant}) {
    final key = variant != null ? '${product.id}_${variant.id}' : product.id;
    _items.removeWhere((item) => item.key == key);
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
  }

  void setItemQuantity(Product product, ProductVariant? variant, int newQuantity) {
    if (newQuantity < 0) {
      throw Exception('Quantity cannot be negative');
    }
    if (product.isArchived || (variant != null && variant.isArchived)) {
      throw Exception('Cannot modify an archived product or variant');
    }
    final key = variant != null ? '${product.id}_${variant.id}' : product.id;
    final existingIndex = _items.indexWhere((item) => item.key == key);
    if (newQuantity == 0) {
      if (existingIndex != -1) {
        _items.removeAt(existingIndex);
        notifyListeners();
      }
      return;
    }
    final totalStock = variant?.stock ?? product.stock;
    int currentReserved = 0;
    if (existingIndex != -1) {
      currentReserved = _items[existingIndex].quantity;
    }
    final totalReserved = reservedQuantities[key] ?? 0;
    final reservedExcludingCurrent = totalReserved - currentReserved;
    final availableForNew = totalStock - reservedExcludingCurrent;
    if (newQuantity > availableForNew) {
      throw Exception('Not enough stock. Available: $availableForNew, requested: $newQuantity');
    }
    if (existingIndex != -1) {
      _items[existingIndex].quantity = newQuantity;
    } else {
      _items.add(CartItem(product: product, variant: variant, quantity: newQuantity));
    }
    notifyListeners();
  }

  // ─── NEW: Add a held item with snapshot price ──────────────────
  void addHeldItem({
    required Product product,
    ProductVariant? variant,
    required int quantity,
    required double unitPrice,
  }) {
    // Clone product with snapshot price
    Product clonedProduct = product.copyWith(price: unitPrice);
    ProductVariant? clonedVariant;
    if (variant != null) {
      clonedVariant = variant.copyWith(price: unitPrice);
    }
    final key = clonedVariant != null ? '${clonedProduct.id}_${clonedVariant.id}' : clonedProduct.id;
    final existingIndex = _items.indexWhere((item) => item.key == key);
    if (existingIndex != -1) {
      _items[existingIndex] = CartItem(
        product: clonedProduct,
        variant: clonedVariant,
        quantity: quantity,
      );
    } else {
      _items.add(CartItem(
        product: clonedProduct,
        variant: clonedVariant,
        quantity: quantity,
      ));
    }
    notifyListeners();
  }

  void setDiscount(double value, {bool isPercentage = true}) {
    _discount = value.clamp(0, isPercentage ? 100 : subtotal);
    _isDiscountPercentage = isPercentage;
    notifyListeners();
  }

  void toggleTax(bool apply) {
    _applyTax = apply;
    notifyListeners();
  }

  void setTaxRate(double rate) {
    _taxRate = rate.clamp(0, 1);
    notifyListeners();
  }

  // ─── UPDATED CHECKOUT ──────────────────────────────────────────────────
  Future<Sale> checkout({
    required BuildContext context,
    required String paymentMethod,
    required double paidAmount,
    required double changeAmount,
  }) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final cashierId = authProvider.user!.id;
    final notificationProvider = Provider.of<NotificationProvider>(context, listen: false);
    final movementService = StockMovementService(notificationProvider);
    final saleService = SaleService(notificationProvider, movementService);
    final itemsSnapshot = List<CartItem>.from(_items);

    // Validate items
    for (final item in itemsSnapshot) {
      if (!item.isAvailable) {
        throw Exception('Item "${item.product.name}" is not available for checkout.');
      }
      if (item.quantity > item.effectiveStock) {
        throw Exception('Insufficient stock for "${item.product.name}". Available: ${item.effectiveStock}, Requested: ${item.quantity}');
      }
    }

    // Generate idempotency key
    final idempotencyKey = _generateIdempotencyKey();

    // We pass discount as percentage (if percentage) or flat? For simplicity, we send percentage.
    // In current UI, discount can be either percentage or fixed. We'll send as percentage if isPercentage, else compute percentage based on subtotal.
    double discountPercentage = 0;
    if (_discount > 0) {
      if (_isDiscountPercentage) {
        discountPercentage = _discount; // already percentage
      } else {
        // Fixed amount: convert to percentage of subtotal
        discountPercentage = (_discount / subtotal) * 100;
      }
    }

    final subtotalBefore = subtotal;
    final discountBefore = discountAmount;
    final taxBefore = taxAmount;
    final totalBefore = total;

    debugPrint('🛒 Checkout: items=${itemsSnapshot.length}, subtotal=$subtotalBefore, discount=$discountBefore, tax=$taxBefore, total=$totalBefore, paid=$paidAmount, change=$changeAmount');

    try {
      final sale = await saleService.checkout(
        cashierId: cashierId,
        cartItems: itemsSnapshot,
        paymentMethod: paymentMethod,
        paidAmount: paidAmount,
        changeAmount: changeAmount,
        idempotencyKey: idempotencyKey,
        discountPercentage: discountPercentage,
        taxRate: _taxRate,
        applyTax: _applyTax,
      );

      debugPrint('✅ Sale completed: #${sale.id}, total=${sale.total}, paid=${sale.paidAmount}, change=${sale.changeAmount}');

      // Notification
      try {
        final shortId = sale.id.length >= 8 ? sale.id.substring(0, 8).toUpperCase() : sale.id.toUpperCase();
        await NotificationServiceLocator.I.addNotification(
          title: 'New Sale #$shortId',
          message: 'Total: ₱${sale.total.toStringAsFixed(2)}',
          icon: 'shoppingCart',
          color: 'info',
        );
      } catch (e) {
        debugPrint('⚠️ Failed to add sale notification: $e');
      }

      final salesProvider = Provider.of<SalesProvider>(context, listen: false);
      final productProvider = Provider.of<ProductProvider>(context, listen: false);
      await Future.wait([
        salesProvider.loadSalesWithDetails(forceRefresh: true),
        productProvider.loadProducts(forceRefresh: true),
      ]);

      debugPrint('🔄 Sales and Products refreshed in parallel after checkout');

      // Low stock notifications
      final lowStockNotifier = LowStockNotifier();
      for (final item in itemsSnapshot) {
        final product = productProvider.products.firstWhere(
          (p) => p.id == item.product.id,
          orElse: () => item.product,
        );
        if (product.isArchived) continue;
        if (item.variant != null) {
          final variant = product.variants.firstWhere(
            (v) => v.id == item.variant!.id,
            orElse: () => item.variant!,
          );
          if (variant.isArchived) continue;
          await lowStockNotifier.checkAndNotify(
            oldStock: item.variant!.stock,
            newStock: variant.stock,
            reorderLevel: variant.reorderLevel,
            productName: product.name,
            variantName: variant.variantName,
            productId: product.id,
            variantId: variant.id,
          );
        } else {
          await lowStockNotifier.checkAndNotify(
            oldStock: item.product.stock,
            newStock: product.stock,
            reorderLevel: product.reorderLevel,
            productName: product.name,
            productId: product.id,
          );
        }
      }

      clearCart();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sale completed! Total: ₱${sale.total.toStringAsFixed(2)}'),
          backgroundColor: Colors.green,
        ),
      );
      return sale;
    } catch (e) {
      debugPrint('❌ Checkout failed: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Checkout failed: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
      rethrow;
    }
  }

  // ─── Idempotency key generator ──────────────────────────────────────
  String _generateIdempotencyKey() {
    // Generate a unique key: timestamp + random + cashier ID (if available, else fallback)
    final now = DateTime.now().millisecondsSinceEpoch;
    final random = Random().nextInt(1000000).toString().padLeft(6, '0');
    // We don't have cashier ID here; it will be added in the service call if needed.
    // But we can include a prefix to make it unique even across cashiers.
    return '${now}_$random';
  }
}