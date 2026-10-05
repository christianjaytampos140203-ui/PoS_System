// lib/screens/admin/tabs/OVERVIEW/overview_tab.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:retail_pos/providers/auth_provider.dart';
import 'package:retail_pos/providers/category_provider.dart';
import 'package:retail_pos/providers/dashboard_provider.dart';
import 'package:retail_pos/providers/product_provider.dart';
import 'package:retail_pos/providers/sales_provider.dart';
import 'package:retail_pos/screens/admin/tabs/OVERVIEW/WIDGETS/alerts_banner.dart';
import 'package:retail_pos/screens/admin/tabs/OVERVIEW/WIDGETS/dashboard_welcome_header.dart';
import 'package:retail_pos/screens/admin/tabs/OVERVIEW/WIDGETS/financial_summary.dart';
import 'package:retail_pos/screens/admin/tabs/OVERVIEW/WIDGETS/inventory_insight.dart';
import 'package:retail_pos/screens/admin/tabs/OVERVIEW/WIDGETS/key_metrics.dart';
import 'package:retail_pos/screens/admin/tabs/OVERVIEW/WIDGETS/quick_actions.dart';
import 'package:retail_pos/screens/admin/tabs/OVERVIEW/WIDGETS/recent_activity.dart';
import 'package:retail_pos/screens/admin/tabs/OVERVIEW/WIDGETS/sales_performance_chart.dart';
import 'package:retail_pos/screens/admin/tabs/OVERVIEW/WIDGETS/smart_insight.dart';
import 'package:retail_pos/screens/admin/tabs/OVERVIEW/WIDGETS/top_products.dart';
import 'package:retail_pos/theme/app_colors.dart';
import 'package:retail_pos/theme/app_typography.dart';

class OverviewTab extends StatefulWidget {
  const OverviewTab({super.key});

  @override
  State<OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<OverviewTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDashboard();
    });
  }

  Future<void> _loadDashboard({bool forceRefresh = false}) async {
    final provider = context.read<DashboardProvider>();
    final auth = context.read<AuthProvider>();
    final productProvider = context.read<ProductProvider>();
    final salesProvider = context.read<SalesProvider>();
    final categoryProvider = context.read<CategoryProvider>();

    await provider.loadDashboard(
      auth: auth,
      productProvider: productProvider,
      salesProvider: salesProvider,
      categoryProvider: categoryProvider,
      forceRefresh: forceRefresh,
    );
  }

  @override
  Widget build(BuildContext context) {
    final dashboardProvider = Provider.of<DashboardProvider>(context);
    final data = dashboardProvider.data;
    final isLoading = dashboardProvider.isLoading;
    final error = dashboardProvider.error;

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 700;

    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.error_outline_rounded, size: 32, color: AppColors.error),
              ),
              const SizedBox(height: 16),
              Text(
                'Error loading dashboard',
                style: AppTypography.headlineSmall.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                error,
                style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => _loadDashboard(forceRefresh: true),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (isLoading && data == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (data == null) {
      return Center(
        child: Text(
          'No data available',
          style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadDashboard(forceRefresh: true),
      color: AppColors.primary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          isSmall ? 12 : 16,
          12,
          isSmall ? 12 : 16,
          24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WelcomeHeader(
              displayName: data.displayName,
              avatarUrl: data.avatarUrl,
              healthScore: data.healthScore,
              healthComponents: data.healthComponents,
              isSmall: isSmall,
              onRefresh: () => _loadDashboard(forceRefresh: true),
            ),
            const SizedBox(height: 12),

            if (data.alerts.isNotEmpty) ...[
              AlertsBanner(alerts: data.alerts, isSmall: isSmall),
              const SizedBox(height: 12),
            ],

            KeyMetrics(data: data, isSmall: isSmall),
            const SizedBox(height: 12),

            SalesPerformanceChart(
              chartData: data.salesChartData,
              weeklyRevenue: data.weeklyRevenue,
              monthlyRevenue: data.monthlyRevenue,
              isSmall: isSmall,
            ),
            const SizedBox(height: 12),

            if (!isSmall)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        InventoryInsights(
                          categoryCount: data.categoryCount,
                          categoryValue: data.categoryValue,
                          lowStockCount: data.lowStockCount,
                          outOfStockCount: data.outOfStockCount,
                          inventoryHealth: data.inventoryHealth,
                          isSmall: isSmall,
                        ),
                        const SizedBox(height: 12),
                        FinancialSummary(
                          grossRevenue: data.totalRevenue,
                          discounts: data.totalDiscounts,
                          taxes: data.totalTaxes,
                          netRevenue: data.netRevenue,
                          paymentMethods: data.paymentMethodCount,
                          avgOrderValue: data.avgOrderValue,
                          isSmall: isSmall,
                        ),
                        const SizedBox(height: 12),
                        TopProducts(topSellers: data.topSellers, isSmall: isSmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      children: [
                        RecentActivity(events: data.recentActivities, isSmall: isSmall),
                        const SizedBox(height: 12),
                        SmartInsights(insights: data.insights, isSmall: isSmall),
                        const SizedBox(height: 12),
                        QuickActions(isSmall: isSmall),
                      ],
                    ),
                  ),
                ],
              )
            else
              Column(
                children: [
                  InventoryInsights(
                    categoryCount: data.categoryCount,
                    categoryValue: data.categoryValue,
                    lowStockCount: data.lowStockCount,
                    outOfStockCount: data.outOfStockCount,
                    inventoryHealth: data.inventoryHealth,
                    isSmall: isSmall,
                  ),
                  const SizedBox(height: 12),
                  FinancialSummary(
                    grossRevenue: data.totalRevenue,
                    discounts: data.totalDiscounts,
                    taxes: data.totalTaxes,
                    netRevenue: data.netRevenue,
                    paymentMethods: data.paymentMethodCount,
                    avgOrderValue: data.avgOrderValue,
                    isSmall: isSmall,
                  ),
                  const SizedBox(height: 12),
                  TopProducts(topSellers: data.topSellers, isSmall: isSmall),
                  const SizedBox(height: 12),
                  RecentActivity(events: data.recentActivities, isSmall: isSmall),
                  const SizedBox(height: 12),
                  SmartInsights(insights: data.insights, isSmall: isSmall),
                  const SizedBox(height: 12),
                  QuickActions(isSmall: isSmall),
                ],
              ),
          ],
        ),
      ),
    );
  }
}