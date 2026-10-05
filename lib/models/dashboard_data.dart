// models/dashboard_data.dart

class DashboardData {
  // User
  final String displayName;
  final String? avatarUrl;

  // Product metrics
  final int totalProducts;
  final int activeProducts;
  final int archivedProducts;
  final int productsWithVariants;
  final int totalStockUnits;
  final double totalInventoryValue;
  final int lowStockCount;
  final int outOfStockCount;
  final int productsWithoutCategory;
  final int productsWithoutSupplier;
  final int productsWithoutBarcode;
  final int suppliersCount;
  final int inventoryHealth;

  // Category
  final Map<String, int> categoryCount;
  final Map<String, double> categoryValue;

  // Sales
  final double todaySales;
  final int todayOrders;
  final int totalOrders;
  final double totalRevenue;
  final double weeklyRevenue;
  final double monthlyRevenue;
  final double avgOrderValue;
  final int itemsSoldToday;
  final double totalDiscounts;
  final double totalTaxes;
  final double netRevenue;
  final Map<String, int> paymentMethodCount;

  // Top Products
  final List<Map<String, dynamic>> topSellers;

  // Sales chart data
  final List<Map<String, dynamic>> salesChartData;

  // Stock movements
  final List<Map<String, dynamic>> groupedMovements;

  // Store Health
  final int healthScore;
  final Map<String, double> healthComponents;

  // Activity
  final List<Map<String, dynamic>> recentActivities;

  // Alerts
  final List<Map<String, dynamic>> alerts;

  // Insights
  final List<Map<String, dynamic>> insights;

  const DashboardData({
    required this.displayName,
    this.avatarUrl,
    required this.totalProducts,
    required this.activeProducts,
    required this.archivedProducts,
    required this.productsWithVariants,
    required this.totalStockUnits,
    required this.totalInventoryValue,
    required this.lowStockCount,
    required this.outOfStockCount,
    required this.productsWithoutCategory,
    required this.productsWithoutSupplier,
    required this.productsWithoutBarcode,
    required this.suppliersCount,
    required this.inventoryHealth,
    required this.categoryCount,
    required this.categoryValue,
    required this.todaySales,
    required this.todayOrders,
    required this.totalOrders,
    required this.totalRevenue,
    required this.weeklyRevenue,
    required this.monthlyRevenue,
    required this.avgOrderValue,
    required this.itemsSoldToday,
    required this.totalDiscounts,
    required this.totalTaxes,
    required this.netRevenue,
    required this.paymentMethodCount,
    required this.topSellers,
    required this.salesChartData,
    required this.groupedMovements,
    required this.healthScore,
    required this.healthComponents,
    required this.recentActivities,
    required this.alerts,
    required this.insights,
  });
}