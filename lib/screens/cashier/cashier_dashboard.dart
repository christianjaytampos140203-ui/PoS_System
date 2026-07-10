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
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    if (!_isInitialized) {
      _isInitialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Provider.of<ProductProvider>(context, listen: false)
            .loadProducts(forceRefresh: false);
        Provider.of<CategoryProvider>(context, listen: false)
            .loadCategories(forceRefresh: false);
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ─── Compact Snackbar (small, top of screen) ─────────────────────
  void _showCompactSnackbar(BuildContext context, String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Center(
          child: Container(
            width: 150, // smaller width
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.sm, // reduced from md
              vertical: AppDimensions.xs,   // reduced from sm
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isError ? PhosphorIcons.warning : PhosphorIcons.checkCircle,
                  color: Colors.white,
                  size: 14, // smaller icon
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    message,
                    style: AppTypography.bodyMedium.copyWith(
                      fontSize: 11, // smaller text
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(top: 80, left: 16, right: 16), // top of screen
        padding: EdgeInsets.zero,
        backgroundColor: isError ? AppColors.error.withValues(alpha: 0.9) : AppColors.primary.withValues(alpha: 0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        duration: const Duration(milliseconds: 900),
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

    // ─── Responsive grid settings (more compact) ──────────────────
    int crossAxisCount;
    double childAspectRatio;
    double crossAxisSpacing = AppDimensions.xs;
    double mainAxisSpacing = AppDimensions.xs;

    if (isDesktop) {
      crossAxisCount = 5;       // was 4 → more columns
      childAspectRatio = 0.68;  // was 0.78 → shorter cards
    } else if (isTablet) {
      crossAxisCount = 4;       // was 3
      childAspectRatio = 0.72;  // was 0.82
    } else {
      crossAxisCount = 3;       // was 2
      childAspectRatio = 0.75;  // was 0.85
    }

    final categories = categoryProvider.categories.map((c) => c.name).toList();
    final allCategories = ['All', ...categories];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(isMobile, authProvider),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── Main content ─────────────────────────────────────────
          Expanded(
            flex: isDesktop ? 2 : 1,
            child: Padding(
              padding: EdgeInsets.all(isMobile ? AppDimensions.sm : AppDimensions.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSearchAndFilters(isMobile),
                  const SizedBox(height: AppDimensions.xs),
                  _buildQuickFilters(isMobile),
                  const SizedBox(height: AppDimensions.xs),
                  _buildCategoryFilters(allCategories, isMobile),
                  const SizedBox(height: AppDimensions.xs),
                  _buildActiveFiltersIndicator(isMobile),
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
                              padding: const EdgeInsets.only(bottom: AppDimensions.xs),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${products.length} product${products.length > 1 ? 's' : ''}',
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.textMuted,
                                      fontSize: isMobile ? 10 : 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (!isMobile)
                                    Text(
                                      '${cartProvider.itemCount} in cart',
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.primary,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: GridView.builder(
                                key: const PageStorageKey('product_grid'),
                                padding: const EdgeInsets.only(bottom: 4),
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  crossAxisSpacing: crossAxisSpacing,
                                  mainAxisSpacing: mainAxisSpacing,
                                  childAspectRatio: childAspectRatio,
                                ),
                                itemCount: products.length,
                                itemBuilder: (context, index) {
                                  final product = products[index];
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
                      elevation: AppDimensions.elevationLow,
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

  // ─── App Bar ──────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(bool isMobile, AuthProvider authProvider) {
    return AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0,
      title: Text(
        'Cashier',
        style: AppTypography.headingSmall.copyWith(
          fontSize: isMobile ? 16 : 20,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
          letterSpacing: -0.3,
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(
            PhosphorIcons.arrowsClockwise,
            size: isMobile ? 18 : 22,
            color: AppColors.textSecondary,
          ),
          onPressed: () {
            Provider.of<ProductProvider>(context, listen: false)
                .loadProducts(forceRefresh: true);
            _showCompactSnackbar(context, 'Products refreshed');
          },
          tooltip: 'Refresh products',
        ),
        IconButton(
          icon: Icon(
            PhosphorIcons.signOut,
            size: isMobile ? 18 : 22,
            color: AppColors.textSecondary,
          ),
          onPressed: () => authProvider.logout(),
          tooltip: 'Logout',
        ),
      ],
    );
  }

  // ─── Search Bar ──────────────────────────────────────────────────
  Widget _buildSearchAndFilters(bool isMobile) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.3), width: 1),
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
            fontSize: isMobile ? 12 : 14,
            color: AppColors.textMuted,
          ),
        ),
        onChanged: (value) {
          Provider.of<ProductProvider>(context, listen: false).searchProducts(value);
          setState(() {});
        },
      ),
    );
  }

  // ─── Quick Filters ──────────────────────────────────────────────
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
              fontSize: isMobile ? 10 : 12,
              color: isSelected ? Colors.white : AppColors.textSecondary,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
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
            vertical: 1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
            side: BorderSide(color: isSelected ? Colors.transparent : AppColors.border),
          ),
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        );
      }).toList(),
    );
  }

  // ─── Category Filters ─────────────────────────────────────────────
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
                  fontSize: isMobile ? 10 : 12,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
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
                vertical: 1,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                side: BorderSide(color: isSelected ? Colors.transparent : AppColors.border),
              ),
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── Active Filters Indicator ────────────────────────────────────
  Widget _buildActiveFiltersIndicator(bool isMobile) {
    if (!_hasActiveFilters) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$_activeFilterCount filter${_activeFilterCount > 1 ? 's' : ''} active',
            style: AppTypography.caption.copyWith(
              fontSize: isMobile ? 10 : 11,
              color: AppColors.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
          TextButton.icon(
            onPressed: _clearAllFilters,
            icon: Icon(
              PhosphorIcons.xCircle,
              size: isMobile ? 12 : 14,
              color: AppColors.error,
            ),
            label: Text(
              'Clear All',
              style: AppTypography.labelMedium.copyWith(
                fontSize: isMobile ? 10 : 11,
                color: AppColors.error,
                fontWeight: FontWeight.w500,
              ),
            ),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Empty State ──────────────────────────────────────────────────
  Widget _buildEmptyState(bool isMobile) {
    final double iconSize = isMobile ? 60.0 : 80.0;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(
              PhosphorIcons.package,
              size: iconSize,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            'No products available',
            style: AppTypography.headingMedium.copyWith(
              fontSize: isMobile ? 16 : 18,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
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

    if (_stockFilter == 'Low Stock') {
      filtered = filtered.where((p) => p.isLowStock && !p.isArchived).toList();
    } else if (_stockFilter == 'Out of Stock') {
      filtered = filtered.where((p) => p.totalStock <= 0 && !p.isArchived).toList();
    } else {
      filtered = filtered.where((p) => !p.isArchived).toList();
    }

    if (_selectedCategory != null && _selectedCategory != 'All') {
      filtered = filtered.where((p) => p.category == _selectedCategory).toList();
    }

    return filtered;
  }
}