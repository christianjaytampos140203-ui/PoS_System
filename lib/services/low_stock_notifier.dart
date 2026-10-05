// lib/services/low_stock_notifier.dart
import 'package:retail_pos/services/notification_service_locator.dart';
import 'package:retail_pos/services/notification_stream_service.dart';

/// Service that detects stock state transitions and creates appropriate
/// system notifications for low stock, out of stock, and restocked events.
class LowStockNotifier {
  final NotificationStreamService _notificationService =
      NotificationServiceLocator.I;

  /// Called after a stock change to determine if a notification should be created.
  ///
  /// Parameters:
  /// - oldStock: stock before the change
  /// - newStock: stock after the change
  /// - reorderLevel: threshold for low stock
  /// - productName: name of the product
  /// - variantName: (optional) name of the variant
  /// - productId: ID of the product (for entity tracking)
  /// - variantId: (optional) ID of the variant
  ///
  /// Returns true if a notification was created.
  Future<bool> checkAndNotify({
    required int oldStock,
    required int newStock,
    required int reorderLevel,
    required String productName,
    String? variantName,
    required String productId,
    String? variantId,
  }) async {
    // Skip if product/variant is archived? We rely on caller not to call for archived items.
    if (oldStock == newStock) return false;

    // Detect state transitions
    bool created = false;

    // 1. Low stock: from normal to low (newStock > 0 && newStock <= reorderLevel)
    if (oldStock > reorderLevel && newStock <= reorderLevel && newStock > 0) {
      created = await _createLowStockNotification(
        productName: productName,
        variantName: variantName,
        stock: newStock,
        productId: productId,
        variantId: variantId,
      );
    }
    // 2. Out of stock: from >0 to 0
    else if (oldStock > 0 && newStock == 0) {
      created = await _createOutOfStockNotification(
        productName: productName,
        variantName: variantName,
        productId: productId,
        variantId: variantId,
      );
    }
    // 3. Restocked: from low/out to normal (newStock > reorderLevel)
    else if (oldStock <= reorderLevel && newStock > reorderLevel) {
      created = await _createRestockedNotification(
        productName: productName,
        variantName: variantName,
        stock: newStock,
        productId: productId,
        variantId: variantId,
      );
    }

    return created;
  }

  Future<bool> _createLowStockNotification({
    required String productName,
    String? variantName,
    required int stock,
    required String productId,
    String? variantId,
  }) async {
    final title = 'Low Stock';
    final entityName = variantName != null
        ? '$productName — $variantName'
        : productName;
    final message = '$entityName has only $stock units remaining.';

    await _notificationService.addNotification(
      title: title,
      message: message,
      icon: 'warning',
      color: 'warning',
      entityType: variantId != null ? 'variant' : 'product',
      entityId: variantId ?? productId,
    );
    return true;
  }

  Future<bool> _createOutOfStockNotification({
    required String productName,
    String? variantName,
    required String productId,
    String? variantId,
  }) async {
    final title = 'Out of Stock';
    final entityName = variantName != null
        ? '$productName — $variantName'
        : productName;
    final message = '$entityName is now out of stock.';

    await _notificationService.addNotification(
      title: title,
      message: message,
      icon: 'x_circle',
      color: 'error',
      entityType: variantId != null ? 'variant' : 'product',
      entityId: variantId ?? productId,
    );
    return true;
  }

  Future<bool> _createRestockedNotification({
    required String productName,
    String? variantName,
    required int stock,
    required String productId,
    String? variantId,
  }) async {
    final title = 'Restocked';
    final entityName = variantName != null
        ? '$productName — $variantName'
        : productName;
    final message = '$entityName has been restocked to $stock units.';

    await _notificationService.addNotification(
      title: title,
      message: message,
      icon: 'check_circle',
      color: 'success',
      entityType: variantId != null ? 'variant' : 'product',
      entityId: variantId ?? productId,
    );
    return true;
  }
}