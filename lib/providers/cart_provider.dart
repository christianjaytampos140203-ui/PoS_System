import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../models/product_variant.dart';
import '../models/sale.dart';
import '../services/sale_service.dart';
import '../services/stock_movement_service.dart'; // NEW
import '../providers/notification_provider.dart'; // NEW
import 'auth_provider.dart';
import 'product_provider.dart';

class CartItem {
  final Product product;
  final ProductVariant? variant; // null for non‑variant products
  int quantity;

  CartItem({
    required this.product,
    this.variant,
    this.quantity = 1,
  });

  /// Unique composite key: productId + optional variantId
  String get key => variant != null ? '${product.id}_${variant!.id}' : product.id;

  /// Effective price (variant price overrides product price)
  double get effectivePrice => variant?.price ?? product.price;

  /// Effective stock (variant stock or product stock)
  int get effectiveStock => variant?.stock ?? product.stock;

  /// Total for this line item
  double get total => effectivePrice * quantity;
}

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];
  double _discount = 0.0;
  bool _isDiscountPercentage = true;
  double _taxRate = 0.12; // 12% VAT
  bool _applyTax = false;

  // ─── Getters ──────────────────────────────────────────────────────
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

  // UI controls
  double get discount => _discount;
  bool get isDiscountPercentage => _isDiscountPercentage;
  double get taxRate => _taxRate;
  bool get applyTax => _applyTax;

  // ─── Stock Management ─────────────────────────────────────────────
  /// Returns available stock for a given product/variant combination.
  int getAvailableStock(Product product, {ProductVariant? variant}) {
    final key = variant != null ? '${product.id}_${variant.id}' : product.id;
    final reserved = reservedQuantities[key] ?? 0;
    final totalStock = variant?.stock ?? product.stock;
    return totalStock - reserved;
  }

  // ─── Cart Operations ─────────────────────────────────────────────
  void addItem(Product product, {ProductVariant? variant}) {
    final available = getAvailableStock(product, variant: variant);
    if (available <= 0) return;

    final key = variant != null ? '${product.id}_${variant.id}' : product.id;
    final existingIndex = _items.indexWhere((item) => item.key == key);
    if (existingIndex != -1) {
      _items[existingIndex].quantity++;
    } else {
      _items.add(CartItem(product: product, variant: variant));
    }
    notifyListeners();
  }

  void incrementItem(Product product, {ProductVariant? variant}) {
    final key = variant != null ? '${product.id}_${variant.id}' : product.id;
    final index = _items.indexWhere((item) => item.key == key);
    if (index == -1) return;

    final available = getAvailableStock(product, variant: variant);
    if (available <= 0) return;

    _items[index].quantity++;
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

  // ─── Discount & Tax ──────────────────────────────────────────────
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

  // ─── Checkout ─────────────────────────────────────────────────────
  Future<Sale> checkout({
    required BuildContext context,
    required String paymentMethod,
    required double paidAmount,
    required double changeAmount,
  }) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final cashierId = authProvider.user!.id;

    // ─── Get services ──────────────────────────────────────────────
    final notificationProvider = Provider.of<NotificationProvider>(context, listen: false);
    final movementService = StockMovementService(notificationProvider);
    final saleService = SaleService(notificationProvider, movementService);

    // Snapshot items before they are cleared
    final itemsSnapshot = List<CartItem>.from(_items);

    final subtotal = this.subtotal;
    final discount = discountAmount;
    final tax = taxAmount;
    final totalAmount = total;

    debugPrint('🛒 Checkout: items=${itemsSnapshot.length}, subtotal=$subtotal, discount=$discount, tax=$tax, total=$totalAmount, paid=$paidAmount, change=$changeAmount');

    try {
      final sale = await saleService.checkout(
        cashierId: cashierId,
        cartItems: itemsSnapshot,
        paymentMethod: paymentMethod,
        paidAmount: paidAmount,
        changeAmount: changeAmount,
        totalAmount: totalAmount,
        discountAmount: discount,
        taxAmount: tax,
      );

      debugPrint('✅ Sale completed: #${sale.id}, total=${sale.total}, paid=${sale.paidAmount}, change=${sale.changeAmount}');

      clearCart();

      final productProvider = Provider.of<ProductProvider>(context, listen: false);
      await productProvider.loadProducts();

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
          content: Text('Checkout failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
      rethrow;
    }
  }
}