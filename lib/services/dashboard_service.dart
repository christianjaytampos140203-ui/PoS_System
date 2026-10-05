// services/dashboard_service.dart
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/models/dashboard_data.dart';
import 'package:retail_pos/models/product.dart';
import 'package:retail_pos/models/sale.dart';
import 'package:retail_pos/models/stock_movement.dart';
import 'package:retail_pos/providers/auth_provider.dart';
import 'package:retail_pos/providers/category_provider.dart';
import 'package:retail_pos/providers/product_provider.dart';
import 'package:retail_pos/providers/sales_provider.dart';
import 'package:retail_pos/theme/app_colors.dart';

class DashboardService {
  Future<DashboardData> fetchDashboardData({
    required AuthProvider auth,
    required ProductProvider productProvider,
    required SalesProvider salesProvider,
    required CategoryProvider categoryProvider,
    required List<StockMovement> recentMovements,
  }) async {
    // ─── User ──────────────────────────────────────────────────────
    final user = auth.user;
    final displayName = user?.displayName ?? (user?.email.split('@').first ?? 'Admin');
    final avatarUrl = user?.avatarUrl;

    final allProducts = productProvider.products;
    final activeProducts = allProducts.where((p) => !p.isArchived).toList();
    final archivedProducts = allProducts.where((p) => p.isArchived).toList();

    // ─── Product statistics ──────────────────────────────────────
    int totalStockUnits = 0;
    double totalInventoryValue = 0.0;
    int productsWithVariants = 0;
    int lowStockCount = 0;
    int outOfStockCount = 0;
    int productsWithoutCategory = 0;
    int productsWithoutSupplier = 0;
    int productsWithoutBarcode = 0;
    final supplierSet = <String>{};

    for (final p in activeProducts) {
      final stock = p.totalStock;
      totalStockUnits += stock;
      totalInventoryValue += stock * p.price;
      if (p.variants.isNotEmpty) productsWithVariants++;
      if (stock <= 0) outOfStockCount++;
      else if (stock <= p.reorderLevel) lowStockCount++;
      if (p.category == null || p.category!.isEmpty) productsWithoutCategory++;
      if (p.supplierId == null || p.supplierId!.isEmpty) productsWithoutSupplier++;
      else supplierSet.add(p.supplierId!);
      if (p.barcode == null || p.barcode!.isEmpty) productsWithoutBarcode++;
    }

    final totalProducts = activeProducts.length;
    final suppliersCount = supplierSet.length;
    final inventoryHealth = totalProducts > 0
        ? ((totalProducts - lowStockCount - outOfStockCount) / totalProducts * 100).clamp(0, 100).toInt()
        : 0;

    // ─── Categories ──────────────────────────────────────────────
    final categoryCount = <String, int>{};
    final categoryValue = <String, double>{};
    for (final cat in categoryProvider.categories) {
      final productsInCat = activeProducts.where((p) => p.category == cat.name).toList();
      if (productsInCat.isNotEmpty) {
        categoryCount[cat.name] = productsInCat.length;
        double value = 0;
        for (final p in productsInCat) {
          value += p.totalStock * p.price;
        }
        categoryValue[cat.name] = value;
      }
    }
    final uncategorizedCount = activeProducts.where((p) => p.category == null || p.category!.isEmpty).length;
    if (uncategorizedCount > 0) {
      categoryCount['Uncategorized'] = uncategorizedCount;
      double value = 0;
      for (final p in activeProducts.where((p) => p.category == null || p.category!.isEmpty)) {
        value += p.totalStock * p.price;
      }
      categoryValue['Uncategorized'] = value;
    }

    // ─── Sales ────────────────────────────────────────────────────
    final allSales = salesProvider.sales;
    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);
    final todaySalesList = allSales.where((s) => s.createdAt.isAfter(todayStart) || s.createdAt.isAtSameMomentAs(todayStart)).toList();
    final todaySales = todaySalesList.fold(0.0, (sum, s) => sum + s.total);
    final todayOrders = todaySalesList.length;
    final totalOrders = allSales.length;
    final totalRevenue = allSales.fold(0.0, (sum, s) => sum + s.total);

    final weekAgo = today.subtract(const Duration(days: 7));
    final weeklySales = allSales.where((s) => s.createdAt.isAfter(weekAgo)).toList();
    final weeklyRevenue = weeklySales.fold(0.0, (sum, s) => sum + s.total);

    final monthAgo = today.subtract(const Duration(days: 30));
    final monthlySales = allSales.where((s) => s.createdAt.isAfter(monthAgo)).toList();
    final monthlyRevenue = monthlySales.fold(0.0, (sum, s) => sum + s.total);

    final totalDiscounts = allSales.fold(0.0, (sum, s) => sum + (s.discountAmount ?? 0));
    final totalTaxes = allSales.fold(0.0, (sum, s) => sum + (s.taxAmount ?? 0));
    final netRevenue = totalRevenue - totalDiscounts - totalTaxes;
    final avgOrderValue = totalOrders > 0 ? totalRevenue / totalOrders : 0.0;

    // Items sold today
    int itemsSoldToday = 0;
    final salesDetails = salesProvider.salesDetails;
    for (final detail in salesDetails) {
      final sale = detail['sale'] as Sale;
      if (sale.createdAt.isAfter(todayStart) || sale.createdAt.isAtSameMomentAs(todayStart)) {
        final items = detail['items'] as List?;
        if (items != null) {
          for (final item in items) {
            itemsSoldToday += (item['quantity'] as int? ?? 0);
          }
        }
      }
    }

    // Payment method breakdown
    final paymentCount = <String, int>{};
    for (final sale in allSales) {
      paymentCount[sale.paymentMethod] = (paymentCount[sale.paymentMethod] ?? 0) + 1;
    }

    // ─── Top Products ────────────────────────────────────────────
    final productSalesMap = <String, int>{};
    final productRevenueMap = <String, double>{};
    for (final detail in salesDetails) {
      final items = detail['items'] as List?;
      if (items != null) {
        for (final item in items) {
          final pid = item['product_id'] as String?;
          if (pid != null) {
            final qty = item['quantity'] as int? ?? 0;
            final subtotal = item['total'] as double? ?? 0.0;
            productSalesMap[pid] = (productSalesMap[pid] ?? 0) + qty;
            productRevenueMap[pid] = (productRevenueMap[pid] ?? 0) + subtotal;
          }
        }
      }
    }
    final topSellers = productSalesMap.entries
        .map((e) {
          final product = activeProducts.firstWhere(
            (p) => p.id == e.key,
            orElse: () => Product(
              id: e.key,
              name: 'Unknown',
              price: 0,
              stock: 0,
              reorderLevel: 0,
              unitType: 'unit',
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
            ),
          );
          if (product.name == 'Unknown') return null;
          return {
            'product': product,
            'quantity': e.value,
            'revenue': productRevenueMap[e.key] ?? 0.0,
          };
        })
        .where((e) => e != null)
        .cast<Map<String, dynamic>>()
        .toList()
      ..sort((a, b) => (b['quantity'] as int).compareTo(a['quantity'] as int));

    // ─── Sales Chart Data ────────────────────────────────────────
    final chartData = salesProvider.last7DaysSales;

    // ─── Stock Movements (grouped) ──────────────────────────────
    final groupedMovements = _groupMovements(recentMovements);

    // ─── Store Health ─────────────────────────────────────────────
    final healthComponents = _computeHealthComponents(
      totalProducts: totalProducts,
      lowStockCount: lowStockCount,
      outOfStockCount: outOfStockCount,
      allSales: allSales,
      productsWithoutCategory: productsWithoutCategory,
      productsWithoutSupplier: productsWithoutSupplier,
      productsWithoutBarcode: productsWithoutBarcode,
    );
    final healthScore = healthComponents.values.fold(0.0, (sum, v) => sum + v).round();

    // ─── Recent Activity ──────────────────────────────────────────
    final recentActivities = _buildActivityEvents(allSales, recentMovements);

    // ─── Alerts ────────────────────────────────────────────────────
    final alerts = _buildAlerts(
      outOfStockCount: outOfStockCount,
      lowStockCount: lowStockCount,
      productsWithoutCategory: productsWithoutCategory,
      productsWithoutSupplier: productsWithoutSupplier,
      productsWithoutBarcode: productsWithoutBarcode,
      archivedCount: archivedProducts.length,
    );

    // ─── Insights ──────────────────────────────────────────────────
    final insights = _buildInsights(
      totalProducts: totalProducts,
      lowStockCount: lowStockCount,
      outOfStockCount: outOfStockCount,
      todaySales: todaySales,
      weeklyRevenue: weeklyRevenue,
      categoryCount: categoryCount,
      productsWithoutSupplier: productsWithoutSupplier,
      archivedCount: archivedProducts.length,
    );

    return DashboardData(
      displayName: displayName,
      avatarUrl: avatarUrl,
      totalProducts: totalProducts,
      activeProducts: activeProducts.length,
      archivedProducts: archivedProducts.length,
      productsWithVariants: productsWithVariants,
      totalStockUnits: totalStockUnits,
      totalInventoryValue: totalInventoryValue,
      lowStockCount: lowStockCount,
      outOfStockCount: outOfStockCount,
      productsWithoutCategory: productsWithoutCategory,
      productsWithoutSupplier: productsWithoutSupplier,
      productsWithoutBarcode: productsWithoutBarcode,
      suppliersCount: suppliersCount,
      inventoryHealth: inventoryHealth,
      categoryCount: categoryCount,
      categoryValue: categoryValue,
      todaySales: todaySales,
      todayOrders: todayOrders,
      totalOrders: totalOrders,
      totalRevenue: totalRevenue,
      weeklyRevenue: weeklyRevenue,
      monthlyRevenue: monthlyRevenue,
      avgOrderValue: avgOrderValue,
      itemsSoldToday: itemsSoldToday,
      totalDiscounts: totalDiscounts,
      totalTaxes: totalTaxes,
      netRevenue: netRevenue,
      paymentMethodCount: paymentCount,
      topSellers: topSellers,
      salesChartData: chartData,
      groupedMovements: groupedMovements,
      healthScore: healthScore,
      healthComponents: healthComponents,
      recentActivities: recentActivities,
      alerts: alerts,
      insights: insights,
    );
  }

  // ─── Helper: group movements ─────────────────────────────────────
  List<Map<String, dynamic>> _groupMovements(List<StockMovement> movements) {
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    final groups = <String, List<StockMovement>>{};

    for (final m in movements) {
      String key;
      if (m.createdAt.year == today.year && m.createdAt.month == today.month && m.createdAt.day == today.day) {
        key = 'Today';
      } else if (m.createdAt.year == yesterday.year && m.createdAt.month == yesterday.month && m.createdAt.day == yesterday.day) {
        key = 'Yesterday';
      } else {
        key = DateFormat('MMM dd').format(m.createdAt);
      }
      groups.putIfAbsent(key, () => []).add(m);
    }

    final sortedKeys = groups.keys.toList()..sort((a, b) {
      if (a == 'Today') return -1;
      if (b == 'Today') return 1;
      if (a == 'Yesterday') return -1;
      if (b == 'Yesterday') return 1;
      return b.compareTo(a);
    });

    return sortedKeys.map((key) => {'date': key, 'movements': groups[key]!}).toList();
  }

  // ─── Helper: health components ──────────────────────────────────
  Map<String, double> _computeHealthComponents({
    required int totalProducts,
    required int lowStockCount,
    required int outOfStockCount,
    required List<Sale> allSales,
    required int productsWithoutCategory,
    required int productsWithoutSupplier,
    required int productsWithoutBarcode,
  }) {
    final inventoryAvailability = totalProducts > 0
        ? ((totalProducts - lowStockCount - outOfStockCount) / totalProducts * 100).clamp(0.0, 100.0)
        : 0.0;

    final salesActivity = allSales.any((s) => s.createdAt.isAfter(DateTime.now().subtract(const Duration(days: 7)))) ? 100.0 : 0.0;

    final stockAccuracy = totalProducts > 0
        ? ((totalProducts - productsWithoutBarcode) / totalProducts * 100).clamp(0.0, 100.0)
        : 0.0;

    final supplierCompletion = totalProducts > 0
        ? ((totalProducts - productsWithoutSupplier) / totalProducts * 100).clamp(0.0, 100.0)
        : 0.0;

    final categoryCompletion = totalProducts > 0
        ? ((totalProducts - productsWithoutCategory) / totalProducts * 100).clamp(0.0, 100.0)
        : 0.0;

    const weights = {
      'Inventory Availability': 0.30,
      'Sales Activity': 0.25,
      'Stock Accuracy': 0.15,
      'Supplier Assignment': 0.15,
      'Category Completion': 0.15,
    };

    return {
      'Inventory Availability': inventoryAvailability * weights['Inventory Availability']!,
      'Sales Activity': salesActivity * weights['Sales Activity']!,
      'Stock Accuracy': stockAccuracy * weights['Stock Accuracy']!,
      'Supplier Assignment': supplierCompletion * weights['Supplier Assignment']!,
      'Category Completion': categoryCompletion * weights['Category Completion']!,
    };
  }

  // ─── Helper: build alerts ──────────────────────────────────────
  List<Map<String, dynamic>> _buildAlerts({
    required int outOfStockCount,
    required int lowStockCount,
    required int productsWithoutCategory,
    required int productsWithoutSupplier,
    required int productsWithoutBarcode,
    required int archivedCount,
  }) {
    final alerts = <Map<String, dynamic>>[];
    if (outOfStockCount > 0) {
      alerts.add({
        'title': 'Out of Stock',
        'value': '$outOfStockCount products',
        'icon': PhosphorIcons.xCircle,
        'color': AppColors.error,
        'priority': 'Critical',
      });
    }
    if (lowStockCount > 0) {
      alerts.add({
        'title': 'Low Stock',
        'value': '$lowStockCount products',
        'icon': PhosphorIcons.warning,
        'color': AppColors.warning,
        'priority': 'High',
      });
    }
    if (productsWithoutCategory > 0) {
      alerts.add({
        'title': 'No Category',
        'value': '$productsWithoutCategory products',
        'icon': PhosphorIcons.folder,
        'color': AppColors.primaryLight,
        'priority': 'Medium',
      });
    }
    if (productsWithoutSupplier > 0) {
      alerts.add({
        'title': 'No Supplier',
        'value': '$productsWithoutSupplier products',
        'icon': PhosphorIcons.truck,
        'color': AppColors.warning,
        'priority': 'Medium',
      });
    }
    if (productsWithoutBarcode > 0) {
      alerts.add({
        'title': 'Missing Barcode',
        'value': '$productsWithoutBarcode products',
        'icon': PhosphorIcons.barcode,
        'color': AppColors.textMuted,
        'priority': 'Low',
      });
    }
    if (archivedCount > 0) {
      alerts.add({
        'title': 'Archived Products',
        'value': '$archivedCount products',
        'icon': PhosphorIcons.archive,
        'color': AppColors.primaryLight,
        'priority': 'Info',
      });
    }
    return alerts;
  }

  // ─── Helper: build insights ─────────────────────────────────────
  List<Map<String, dynamic>> _buildInsights({
    required int totalProducts,
    required int lowStockCount,
    required int outOfStockCount,
    required double todaySales,
    required double weeklyRevenue,
    required Map<String, int> categoryCount,
    required int productsWithoutSupplier,
    required int archivedCount,
  }) {
    final insights = <Map<String, dynamic>>[];
    if (lowStockCount > 0) {
      insights.add({
        'title': '$lowStockCount products need restocking',
        'description': 'Review low stock items to avoid stockouts.',
        'icon': PhosphorIcons.warning,
        'color': AppColors.warning,
        'action': 'View Products',
      });
    }
    if (outOfStockCount > 0) {
      insights.add({
        'title': '$outOfStockCount products out of stock',
        'description': 'Restock these items immediately to meet demand.',
        'icon': PhosphorIcons.xCircle,
        'color': AppColors.error,
        'action': 'Restock Now',
      });
    }
    if (todaySales > 0) {
      insights.add({
        'title': 'Today\'s sales: ₱${todaySales.toStringAsFixed(2)}',
        'description': 'Sales are looking good. Keep it up!',
        'icon': PhosphorIcons.trendUp,
        'color': AppColors.success,
        'action': 'View Sales',
      });
    } else {
      insights.add({
        'title': 'No sales today',
        'description': 'Consider running a promotion or checking store activity.',
        'icon': PhosphorIcons.trendDown,
        'color': AppColors.textMuted,
        'action': 'View Reports',
      });
    }
    if (weeklyRevenue > 0) {
      insights.add({
        'title': 'Weekly revenue: ₱${weeklyRevenue.toStringAsFixed(2)}',
        'description': 'Compare with last week to track growth.',
        'icon': PhosphorIcons.chartLine,
        'color': AppColors.info,
        'action': 'View Analytics',
      });
    }
    if (categoryCount.isEmpty) {
      insights.add({
        'title': 'No categories assigned',
        'description': 'Categorize your products for better organization.',
        'icon': PhosphorIcons.folder,
        'color': AppColors.warning,
        'action': 'Manage Categories',
      });
    }
    if (productsWithoutSupplier > 0) {
      insights.add({
        'title': '$productsWithoutSupplier products without supplier',
        'description': 'Assign suppliers to improve procurement.',
        'icon': PhosphorIcons.truck,
        'color': AppColors.warning,
        'action': 'Assign Suppliers',
      });
    }
    if (archivedCount > 0) {
      insights.add({
        'title': '$archivedCount products archived',
        'description': 'Archived products are hidden from the cashier dashboard.',
        'icon': PhosphorIcons.archive,
        'color': AppColors.primaryLight,
        'action': 'View Archived',
      });
    }
    if (insights.isEmpty) {
      insights.add({
        'title': 'All systems are healthy',
        'description': 'Your store is in great shape. Keep up the good work!',
        'icon': PhosphorIcons.checkCircle,
        'color': AppColors.success,
        'action': 'View Dashboard',
      });
    }
    return insights;
  }

  // ─── Helper: build activity events ─────────────────────────────
  List<Map<String, dynamic>> _buildActivityEvents(List<Sale> sales, List<StockMovement> movements) {
    final events = <Map<String, dynamic>>[];
    for (final sale in sales.take(3)) {
      events.add({
        'type': 'sale',
        'title': 'Sale #${sale.id.substring(0, 8).toUpperCase()}',
        'subtitle': '₱${sale.total.toStringAsFixed(2)} - ${sale.paymentMethod.toUpperCase()}',
        'time': sale.createdAt,
        'icon': PhosphorIcons.receipt,
        'color': AppColors.success,
      });
    }
    for (final movement in movements.take(3)) {
      final icon = movement.quantityChange > 0 ? PhosphorIcons.plusCircle : PhosphorIcons.minusCircle;
      final color = movement.quantityChange > 0 ? AppColors.success : AppColors.error;
      events.add({
        'type': 'stock',
        'title': movement.productName,
        'subtitle': '${movement.quantityChange > 0 ? '+' : ''}${movement.quantityChange} units (${movement.movementType})',
        'time': movement.createdAt,
        'icon': icon,
        'color': color,
      });
    }
    events.sort((a, b) => b['time'].compareTo(a['time']));
    return events.take(10).toList();
  }
}