import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:retail_pos/models/product.dart';

// Theme
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../theme/app_dimensions.dart';

// Providers
import '../../providers/auth_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/category_provider.dart';

// Widgets
import 'widgets/product_card.dart';
import 'widgets/cart_panel.dart';

class CashierDashboard extends StatefulWidget {
  const CashierDashboard({super.key});

  @override
  State<CashierDashboard> createState() => _CashierDashboardState();
}

class _CashierDashboardState extends State<CashierDashboard> {
  final TextEditingController _searchController = TextEditingController();
  String _stockFilter = 'All';
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProductProvider>(context, listen: false).loadProducts();
      Provider.of<CategoryProvider>(context, listen: false).loadCategories();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ─── Compact Snackbar ─────────────────────────────────────────────
  void _showCompactSnackbar(BuildContext context, String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Center(
          child: Container(
            width: 220,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.md,
              vertical: AppDimensions.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isError ? PhosphorIcons.warning : PhosphorIcons.checkCircle,
                  color: Colors.white,
                  size: AppDimensions.iconSmall,
                ),
                const SizedBox(width: AppDimensions.sm),
                Flexible(
                  child: Text(
                    message,
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(bottom: 80, left: 16, right: 16),
        padding: EdgeInsets.zero,
        backgroundColor: isError ? AppColors.error.withValues(alpha: 0.9) : AppColors.primary.withValues(alpha: 0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        duration: const Duration(milliseconds: 1200),
        elevation: 0,
      ),
    );
  }

  // ─── Filter Helpers ──────────────────────────────────────────────
  bool get _hasActiveFilters {
    return _stockFilter != 'All' ||
        (_selectedCategory != null && _selectedCategory != 'All') ||
        _searchController.text.isNotEmpty;
  }

  int get _activeFilterCount {
    int count = 0;
    if (_stockFilter != 'All') count++;
    if (_selectedCategory != null && _selectedCategory != 'All') count++;
    if (_searchController.text.isNotEmpty) count++;
    return count;
  }

  void _clearAllFilters() {
    setState(() {
      _stockFilter = 'All';
      _selectedCategory = null;
      _searchController.clear();
    });
    Provider.of<ProductProvider>(context, listen: false).searchProducts('');
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final categoryProvider = Provider.of<CategoryProvider>(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 700;
    final isTablet = screenWidth >= 700 && screenWidth < 1100;
    final isDesktop = screenWidth >= 1100;

    // Responsive grid settings – fixed to prevent shifting
    int crossAxisCount = 2;
    double childAspectRatio = 0.82;
    double crossAxisSpacing = AppDimensions.sm;
    double mainAxisSpacing = AppDimensions.sm;

    if (isDesktop) {
      crossAxisCount = 4;
      childAspectRatio = 0.72;
    } else if (isTablet) {
      crossAxisCount = 3;
      childAspectRatio = 0.78;
    } else {
      crossAxisCount = 2;
      childAspectRatio = 0.82;
    }

    final categories = categoryProvider.categories.map((c) => c.name).toList();
    final allCategories = ['All', ...categories];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Cashier',
          style: AppTypography.headingSmall.copyWith(
            fontSize: isMobile ? 18 : 20,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              PhosphorIcons.arrowsClockwise,
              size: isMobile ? 20 : 24,
              color: AppColors.textSecondary,
            ),
            onPressed: () {
              Provider.of<ProductProvider>(context, listen: false).loadProducts();
              _showCompactSnackbar(context, 'Products refreshed');
            },
            tooltip: 'Refresh products',
          ),
          IconButton(
            icon: Icon(
              PhosphorIcons.signOut,
              size: isMobile ? 20 : 24,
              color: AppColors.textSecondary,
            ),
            onPressed: () => authProvider.logout(),
          ),
        ],
        backgroundColor: AppColors.surface,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── Main content ─────────────────────────────────────────
          Expanded(
            flex: isDesktop ? 2 : 1,
            child: Padding(
              padding: EdgeInsets.all(isMobile ? AppDimensions.md : AppDimensions.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ─── Search & Filter Bar ────────────────────────────
                  _buildSearchAndFilters(isMobile),
                  const SizedBox(height: AppDimensions.sm),

                  // ─── Quick Filters (Stock) ──────────────────────────
                  _buildQuickFilters(isMobile),
                  const SizedBox(height: AppDimensions.sm),

                  // ─── Category Filter Chips ──────────────────────────
                  _buildCategoryFilters(allCategories, isMobile),
                  const SizedBox(height: AppDimensions.sm),

                  // ─── Active filters indicator & Clear All ──────────
                  if (_hasActiveFilters)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$_activeFilterCount filter${_activeFilterCount > 1 ? 's' : ''} active',
                            style: AppTypography.caption.copyWith(
                              fontSize: isMobile ? 11 : 12,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _clearAllFilters,
                            icon: Icon(
                              PhosphorIcons.xCircle,
                              size: isMobile ? 14 : 16,
                              color: AppColors.error,
                            ),
                            label: Text(
                              'Clear All',
                              style: AppTypography.labelMedium.copyWith(
                                fontSize: isMobile ? 11 : 12,
                                color: AppColors.error,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ],
                      ),
                    ),

                  // ─── Product Grid ──────────────────────────────────
                  Expanded(
                    child: Consumer3<ProductProvider, CartProvider, CategoryProvider>(
                      builder: (context, productProvider, cartProvider, categoryProvider, child) {
                        final allProducts = productProvider.products;
                        final products = _applyFilters(allProducts);

                        if (productProvider.isLoading) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        if (products.isEmpty) {
                          return _buildEmptyState(isMobile);
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                              child: Text(
                                '${products.length} product${products.length > 1 ? 's' : ''}',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textMuted,
                                  fontSize: isMobile ? 11 : 12,
                                ),
                              ),
                            ),
                            Expanded(
                              child: GridView.builder(
                                key: PageStorageKey('product_grid'),
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  crossAxisSpacing: crossAxisSpacing,
                                  mainAxisSpacing: mainAxisSpacing,
                                  childAspectRatio: childAspectRatio,
                                ),
                                itemCount: products.length,
                                itemBuilder: (context, index) {
                                  final product = products[index];
                                  // Compute reserved quantity for this product (across all variants)
                                  int reserved = 0;
                                  for (final item in cartProvider.items) {
                                    if (item.product.id == product.id) {
                                      reserved += item.quantity;
                                    }
                                  }
                                  final availableStock = product.totalStock - reserved;
                                  return ProductCard(
                                    product: product,
                                    availableStock: availableStock,
                                  );
                                },
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ─── Cart Panel ──────────────────────────────────────────
          if (isDesktop) const CartPanel() else Container(),
        ],
      ),
      floatingActionButton: !isDesktop
          ? Consumer<CartProvider>(
              builder: (context, cartProvider, child) {
                final itemCount = cartProvider.itemCount;
                return Stack(
                  children: [
                    FloatingActionButton(
                      onPressed: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (_) => Container(
                            height: MediaQuery.of(context).size.height * 0.8,
                            decoration: const BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusLarge)),
                            ),
                            child: const CartPanel(),
                          ),
                        );
                      },
                      backgroundColor: AppColors.primary,
                      child: Icon(PhosphorIcons.shoppingCart, color: Colors.white, size: isMobile ? 24 : 28),
                    ),
                    if (itemCount > 0)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: AppColors.error,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                          child: Center(
                            child: Text(
                              '$itemCount',
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            )
          : null,
    );
  }

  // ─── Widgets ──────────────────────────────────────────────────────

  Widget _buildSearchAndFilters(bool isMobile) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: isMobile ? 'Search...' : 'Search by name or barcode...',
          prefixIcon: Icon(
            PhosphorIcons.magnifyingGlass,
            color: AppColors.textMuted,
            size: isMobile ? AppDimensions.iconSmall : AppDimensions.iconMedium,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: Icon(
                    PhosphorIcons.x,
                    size: isMobile ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () {
                    _searchController.clear();
                    Provider.of<ProductProvider>(context, listen: false).searchProducts('');
                    setState(() {});
                  },
                  splashRadius: 20,
                )
              : null,
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            horizontal: isMobile ? AppDimensions.sm : AppDimensions.md,
            vertical: isMobile ? AppDimensions.sm : AppDimensions.md,
          ),
          hintStyle: AppTypography.bodyMedium.copyWith(
            fontSize: isMobile ? 13 : 14,
          ),
        ),
        onChanged: (value) {
          Provider.of<ProductProvider>(context, listen: false).searchProducts(value);
          setState(() {});
        },
      ),
    );
  }

  Widget _buildQuickFilters(bool isMobile) {
    final filters = ['All', 'Low Stock', 'Out of Stock'];
    return Wrap(
      spacing: AppDimensions.xs,
      runSpacing: AppDimensions.xs,
      children: filters.map((label) {
        final isSelected = _stockFilter == label;
        return FilterChip(
          label: Text(
            label,
            style: AppTypography.labelMedium.copyWith(
              fontSize: isMobile ? 11 : 13,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
          ),
          selected: isSelected,
          onSelected: (selected) {
            setState(() {
              _stockFilter = selected ? label : 'All';
            });
          },
          backgroundColor: AppColors.borderLight,
          selectedColor: AppColors.primary,
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? AppDimensions.xs : AppDimensions.sm,
            vertical: 2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
            side: BorderSide(color: isSelected ? Colors.transparent : AppColors.border),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCategoryFilters(List<String> categories, bool isMobile) {
    if (categories.length <= 1) return const SizedBox.shrink();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: categories.map((category) {
          final isSelected = _selectedCategory == category;
          return Padding(
            padding: const EdgeInsets.only(right: AppDimensions.xs),
            child: FilterChip(
              label: Text(
                category,
                style: AppTypography.labelMedium.copyWith(
                  fontSize: isMobile ? 11 : 13,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                ),
              ),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedCategory = selected ? category : null;
                  if (!selected) _selectedCategory = 'All';
                  if (_selectedCategory == 'All') _selectedCategory = null;
                });
              },
              backgroundColor: AppColors.borderLight,
              selectedColor: AppColors.primary,
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? AppDimensions.xs : AppDimensions.sm,
                vertical: 2,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                side: BorderSide(color: isSelected ? Colors.transparent : AppColors.border),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState(bool isMobile) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            PhosphorIcons.package,
            size: isMobile ? 60 : 80,
            color: AppColors.textMuted.withValues(alpha: 0.3),
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            'No products available',
            style: AppTypography.headingSmall.copyWith(
              fontSize: isMobile ? 14 : 16,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            'Try adjusting your search or filters.',
            style: AppTypography.bodyMedium.copyWith(
              fontSize: isMobile ? 13 : 14,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Filter Logic ─────────────────────────────────────────────────

  List<Product> _applyFilters(List<Product> products) {
    var filtered = products;

    // Stock filter
    if (_stockFilter == 'Low Stock') {
      filtered = filtered.where((p) => p.isLowStock && !p.isArchived).toList();
    } else if (_stockFilter == 'Out of Stock') {
      // For variant products, check if totalStock <= 0
      filtered = filtered.where((p) => p.totalStock <= 0 && !p.isArchived).toList();
    } else {
      filtered = filtered.where((p) => !p.isArchived).toList();
    }

    // Category filter
    if (_selectedCategory != null && _selectedCategory != 'All') {
      filtered = filtered.where((p) => p.category == _selectedCategory).toList();
    }

    return filtered;
  }
}