import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

// Theme imports
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';

// Widgets and providers
import '../widgets/product_form_dialog.dart';
import '../widgets/product_detail_dialog.dart';
import '../widgets/product_full_table.dart';
import '../../../providers/product_provider.dart';
import '../../../models/product.dart';

class ProductsTab extends StatefulWidget {
  const ProductsTab({super.key});

  @override
  State<ProductsTab> createState() => _ProductsTabState();
}

class _ProductsTabState extends State<ProductsTab> {
  final TextEditingController _searchController = TextEditingController();
  String _stockFilter = 'All';
  bool _showArchived = false;

  // ─── Sorting state ──────────────────────────────────────────────
  String _sortField = 'name';
  bool _sortAscending = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProductProvider>(context, listen: false)
          .loadProducts(includeArchived: true);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ─── Sorting logic ──────────────────────────────────────────────
  List<Product> _sortProducts(List<Product> products) {
    final sorted = List<Product>.from(products);
    final ascending = _sortAscending;

    switch (_sortField) {
      case 'name':
        sorted.sort((a, b) => ascending
            ? a.name.compareTo(b.name)
            : b.name.compareTo(a.name));
        break;
      case 'price':
        sorted.sort((a, b) => ascending
            ? a.price.compareTo(b.price)
            : b.price.compareTo(a.price));
        break;
      case 'stock':
        sorted.sort((a, b) => ascending
            ? a.totalStock.compareTo(b.totalStock)
            : b.totalStock.compareTo(a.totalStock));
        break;
      default:
        break;
    }
    return sorted;
  }

  // ─── Stock status helper ──────────────────────────────────────
  (String label, Color color, IconData icon) _getStockStatus(Product product) {
    final stock = product.totalStock;
    if (product.isArchived) {
      return ('Archived', Colors.grey, PhosphorIcons.archive);
    } else if (stock <= 0) {
      return ('Out of Stock', AppColors.error, PhosphorIcons.xCircle);
    } else if (stock <= product.reorderLevel) {
      return ('Low Stock', AppColors.warning, PhosphorIcons.warning);
    } else {
      return ('In Stock', AppColors.success, PhosphorIcons.checkCircle);
    }
  }

  @override
  Widget build(BuildContext context) {
    final productProvider = Provider.of<ProductProvider>(context);
    final allProducts = productProvider.products;

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 600;
    final isMedium = screenWidth >= 600 && screenWidth < 900;
    final padding = isSmall ? AppDimensions.md : AppDimensions.lg;
    final titleFontSize = isSmall ? 18.0 : (isMedium ? 20.0 : 24.0);
    final summaryCardFontSize = isSmall ? 14.0 : 18.0;

    // ─── Filter and sort products ──────────────────────────────
    List<Product> filteredProducts = allProducts.where((p) {
      // 1. Archived filter
      if (_showArchived) {
        if (!p.isArchived) return false;
      } else {
        if (p.isArchived) return false;
      }

      // 2. Stock filter – using totalStock (includes variants)
      if (_stockFilter == 'All') {
        // keep all
      } else if (_stockFilter == 'In Stock') {
        if (!(p.totalStock > p.reorderLevel && p.totalStock > 0)) return false;
      } else if (_stockFilter == 'Low Stock') {
        if (!(p.totalStock <= p.reorderLevel && p.totalStock > 0)) return false;
      } else if (_stockFilter == 'Out of Stock') {
        if (!(p.totalStock <= 0)) return false;
      }

      // 3. Search filter – searches name, category, and barcode
      final query = _searchController.text.trim().toLowerCase();
      if (query.isNotEmpty) {
        final nameMatch = p.name.toLowerCase().contains(query);
        final categoryMatch = (p.category?.toLowerCase().contains(query) ?? false);
        final barcodeMatch = (p.barcode?.toLowerCase().contains(query) ?? false);
        if (!nameMatch && !categoryMatch && !barcodeMatch) {
          return false;
        }
      }

      return true;
    }).toList();

    final sortedProducts = _sortProducts(filteredProducts);

    // ─── Summary stats ──────────────────────────────────────────
    final activeProducts = allProducts.where((p) => !p.isArchived).toList();
    final totalProducts = activeProducts.length;

    int lowStockCount = 0;
    int outOfStockCount = 0;
    double totalInventoryValue = 0.0;

    for (final product in activeProducts) {
      if (product.totalStock <= 0) {
        outOfStockCount++;
      } else if (product.isLowStock) {
        lowStockCount++;
      }
      totalInventoryValue += product.price * product.totalStock;
    }

    return Padding(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ─── Header ──────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    PhosphorIcons.package,
                    size: isSmall ? AppDimensions.iconMedium : AppDimensions.iconLarge,
                    color: AppColors.textPrimary.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Text(
                    'Product Management',
                    style: AppTypography.headingLarge.copyWith(
                      fontSize: titleFontSize,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  IconButton(
                    icon: Icon(
                      PhosphorIcons.arrowsOut,
                      size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                    ),
                    color: AppColors.textSecondary,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProductFullTable(products: allProducts),
                        ),
                      );
                    },
                    tooltip: 'View Full Table',
                  ),
                  if (!isSmall) const SizedBox(width: AppDimensions.md),
                  ElevatedButton.icon(
                    onPressed: () => _showProductForm(context, null),
                    icon: Icon(
                      PhosphorIcons.plus,
                      size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                    ),
                    label: isSmall ? const Text('Add') : const Text('Add Product'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: AppDimensions.elevationLow,
                      padding: EdgeInsets.symmetric(
                        horizontal: isSmall ? AppDimensions.sm : AppDimensions.lg,
                        vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                      ),
                      textStyle: AppTypography.buttonText.copyWith(
                        fontSize: isSmall ? 12 : 14,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.lg),

          // ─── Summary Cards ──────────────────────────────────────
          Wrap(
            spacing: AppDimensions.md,
            runSpacing: AppDimensions.md,
            children: [
              _buildSummaryCard(
                'Total Products',
                '$totalProducts',
                PhosphorIcons.package,
                isSmall,
                summaryCardFontSize,
              ),
              _buildSummaryCard(
                'Low Stock',
                '$lowStockCount',
                PhosphorIcons.warning,
                isSmall,
                summaryCardFontSize,
                color: lowStockCount > 0 ? AppColors.warning : AppColors.success,
              ),
              _buildSummaryCard(
                'Out of Stock',
                '$outOfStockCount',
                PhosphorIcons.xCircle,
                isSmall,
                summaryCardFontSize,
                color: outOfStockCount > 0 ? AppColors.error : AppColors.success,
              ),
              _buildSummaryCard(
                'Inventory Value',
                '₱${totalInventoryValue.toStringAsFixed(2)}',
                PhosphorIcons.storefront,
                isSmall,
                summaryCardFontSize,
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.lg),

          // ─── Search, Filter & Show Archived ──────────────────────
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
              vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              border: Border.all(color: AppColors.border),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 700;
                if (isNarrow) {
                  return Column(
                    children: [
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: AppColors.borderLight,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                        ),
                        child: _buildSearchField(isSmall),
                      ),
                      const SizedBox(height: AppDimensions.sm),
                      Row(
                        children: [
                          Expanded(
                            child: _buildStockFilterDropdown(isSmall),
                          ),
                          const SizedBox(width: AppDimensions.md),
                          Expanded(
                            child: _buildArchivedSwitch(isSmall),
                          ),
                        ],
                      ),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.borderLight,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                        ),
                        child: _buildSearchField(isSmall),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.md),
                    _buildStockFilterDropdown(isSmall),
                    const SizedBox(width: AppDimensions.md),
                    _buildArchivedSwitch(isSmall),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: AppDimensions.md),

          // ─── Sorting Controls ──────────────────────────────────
          Row(
            children: [
              Text(
                'Sort by:',
                style: AppTypography.labelMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                  fontSize: isSmall ? 12 : 14,
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              DropdownButton<String>(
                value: _sortField,
                items: const [
                  DropdownMenuItem(value: 'name', child: Text('Name')),
                  DropdownMenuItem(value: 'price', child: Text('Price')),
                  DropdownMenuItem(value: 'stock', child: Text('Stock')),
                ],
                onChanged: (value) => setState(() => _sortField = value!),
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: isSmall ? 12 : 14,
                ),
                underline: Container(),
                padding: const EdgeInsets.symmetric(horizontal: AppDimensions.sm),
                dropdownColor: AppColors.surface,
                elevation: AppDimensions.elevationLow.toInt(),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
              const SizedBox(width: AppDimensions.sm),
              IconButton(
                icon: Icon(
                  _sortAscending ? PhosphorIcons.arrowUp : PhosphorIcons.arrowDown,
                  size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                ),
                color: AppColors.textSecondary,
                onPressed: () => setState(() => _sortAscending = !_sortAscending),
                tooltip: _sortAscending ? 'Ascending' : 'Descending',
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.sm),

          // ─── Product List ──────────────────────────────────────────
          Expanded(
            child: productProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : sortedProducts.isEmpty
                    ? _buildEmptyState()
                    : Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border, width: 1),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                          color: AppColors.surface,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.cardShadow.withValues(alpha: 0.04),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
                          child: _buildMinimalProductList(sortedProducts, isSmall),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  // ─── Search Field ──────────────────────────────────────────────
  Widget _buildSearchField(bool isSmall) {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: isSmall ? 'Search...' : 'Search by name, category, barcode...',
        prefixIcon: Icon(
          PhosphorIcons.magnifyingGlass,
          size: AppDimensions.iconSmall,
          color: AppColors.textSecondary,
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: Icon(PhosphorIcons.x, size: AppDimensions.iconSmall),
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
                splashRadius: 20,
              )
            : null,
        border: InputBorder.none,
        contentPadding: EdgeInsets.symmetric(
          horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
          vertical: isSmall ? AppDimensions.sm : AppDimensions.md,
        ),
        hintStyle: AppTypography.bodyMedium.copyWith(
          fontSize: isSmall ? 12 : 14,
        ),
      ),
      onChanged: (value) {
        setState(() {});
      },
    );
  }

  // ─── Stock Filter Dropdown ──────────────────────────────────────
  Widget _buildStockFilterDropdown(bool isSmall) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm),
      decoration: BoxDecoration(
        color: AppColors.borderLight,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
      ),
      child: DropdownButton<String>(
        value: _stockFilter,
        items: ['All', 'In Stock', 'Low Stock', 'Out of Stock'].map((label) {
          return DropdownMenuItem(value: label, child: Text(label));
        }).toList(),
        onChanged: (value) => setState(() => _stockFilter = value!),
        style: AppTypography.bodyMedium.copyWith(
          color: AppColors.textPrimary,
          fontSize: isSmall ? 12 : 14,
        ),
        underline: Container(),
        padding: EdgeInsets.symmetric(horizontal: isSmall ? AppDimensions.xs : AppDimensions.sm),
        dropdownColor: AppColors.surface,
        elevation: AppDimensions.elevationLow.toInt(),
        borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
      ),
    );
  }

  // ─── Archived Switch ────────────────────────────────────────────
  Widget _buildArchivedSwitch(bool isSmall) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          _showArchived ? 'Showing Archived' : 'Show Archived',
          style: AppTypography.labelMedium.copyWith(
            fontSize: isSmall ? 11 : 13,
          ),
        ),
        Switch(
          value: _showArchived,
          onChanged: (value) {
            setState(() {
              _showArchived = value;
            });
          },
          activeThumbColor: AppColors.primary,
        ),
      ],
    );
  }

  // ─── Empty State ──────────────────────────────────────────────────
  Widget _buildEmptyState() {
    final isArchivedView = _showArchived;
    final hasSearch = _searchController.text.isNotEmpty;

    String title;
    String subtitle;
    IconData icon;

    if (isArchivedView) {
      title = 'No Archived Products';
      subtitle = 'Archived products will appear here once you archive them.';
      icon = PhosphorIcons.archive;
    } else if (hasSearch) {
      title = 'No Results Found';
      subtitle = 'Try adjusting your search or filters.';
      icon = PhosphorIcons.magnifyingGlass;
    } else {
      title = 'No Products';
      subtitle = 'Add your first product using the "Add Product" button.';
      icon = PhosphorIcons.package;
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 80,
            color: AppColors.textMuted.withValues(alpha: 0.3),
          ),
          const SizedBox(height: AppDimensions.md),
          Text(
            title,
            style: AppTypography.headingSmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          Text(
            subtitle,
            style: AppTypography.bodyMedium,
          ),
        ],
      ),
    );
  }

  // ─── Summary Card ──────────────────────────────────────────────
  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon,
    bool isSmall,
    double fontSize, {
    Color? color,
  }) {
    return SizedBox(
      width: isSmall ? 150 : 200,
      child: Card(
        elevation: AppDimensions.elevationLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppDimensions.sm,
            horizontal: AppDimensions.sm,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                color: color ?? AppColors.primary,
              ),
              const SizedBox(width: AppDimensions.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.labelMedium.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: isSmall ? 10 : 12,
                    ),
                  ),
                  Text(
                    value,
                    style: AppTypography.headingSmall.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color ?? AppColors.textPrimary,
                      fontSize: fontSize,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── MINIMALIST PRODUCT LIST ─────────────────────────────────────
  Widget _buildMinimalProductList(List<Product> products, bool isSmall) {
    final Map<String, List<Product>> grouped = {};
    for (var product in products) {
      final category = product.category ?? 'Uncategorized';
      grouped.putIfAbsent(category, () => []).add(product);
    }

    final sortedKeys = grouped.keys.toList()..sort();

    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
              vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9),
            ),
            child: Row(
              children: [
                _headerLabel('', flex: 1, alignment: Alignment.center, isSmall: isSmall),
                _headerLabel('Product Name', flex: 3, alignment: Alignment.centerLeft, isSmall: isSmall),
                _headerLabel('Price', flex: 1, alignment: Alignment.centerRight, isSmall: isSmall),
                _headerLabel('Stock', flex: 1, alignment: Alignment.centerRight, isSmall: isSmall),
                _headerLabel('Status', flex: 1, alignment: Alignment.center, isSmall: isSmall), // NEW
                _headerLabel('Actions', flex: 2, alignment: Alignment.center, isSmall: isSmall),
              ],
            ),
          ),
          // Categories
          ...sortedKeys.map((category) {
            final categoryProducts = grouped[category]!;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category header
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
                    vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
                  ),
                  color: AppColors.borderLight.withValues(alpha: 0.5),
                  child: Row(
                    children: [
                      Icon(
                        PhosphorIcons.folder,
                        size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Text(
                        category,
                        style: AppTypography.labelLarge.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                          fontSize: isSmall ? 12 : 14,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Text(
                        '(${categoryProducts.length} items)',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textMuted,
                          fontSize: isSmall ? 10 : 12,
                        ),
                      ),
                      const Spacer(),
                    ],
                  ),
                ),
                // Products in this category
                ...categoryProducts.map((product) {
                  return _buildMinimalProductCard(product, isSmall);
                }),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildMinimalProductCard(Product product, bool isSmall) {
    final isArchived = product.isArchived;
    final totalStock = product.totalStock;
    final lowStock = product.isLowStock;
    final hasVariants = product.variants.isNotEmpty;
    final (statusLabel, statusColor, statusIcon) = _getStockStatus(product);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(0),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.2)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isSmall ? AppDimensions.sm : AppDimensions.md,
          vertical: isSmall ? AppDimensions.xs : AppDimensions.sm,
        ),
        child: Row(
          children: [
            // Image
            Expanded(
              flex: 1,
              child: Center(
                child: SizedBox(
                  width: isSmall ? 32 : 44,
                  height: isSmall ? 32 : 44,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                    child: product.imageUrl != null && product.imageUrl!.isNotEmpty
                        ? Image.network(
                            product.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _buildPlaceholder(),
                          )
                        : _buildPlaceholder(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            // Name
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          product.name,
                          style: AppTypography.bodyMedium.copyWith(
                            fontWeight: isArchived ? FontWeight.w400 : FontWeight.w500,
                            color: isArchived ? Colors.grey.shade600 : AppColors.textPrimary,
                            decoration: isArchived ? TextDecoration.lineThrough : null,
                            fontSize: isSmall ? 12 : 14,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isArchived)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                          ),
                          child: Text(
                            'Archived',
                            style: AppTypography.labelSmall.copyWith(
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w600,
                              fontSize: isSmall ? 8 : 10,
                            ),
                          ),
                        ),
                      if (!isArchived && lowStock)
                        Container(
                          width: isSmall ? 6 : 8,
                          height: isSmall ? 6 : 8,
                          margin: const EdgeInsets.only(left: AppDimensions.xs),
                          decoration: const BoxDecoration(
                            color: AppColors.warning,
                            shape: BoxShape.circle,
                          ),
                        ),
                      if (hasVariants)
                        Container(
                          margin: const EdgeInsets.only(left: AppDimensions.xs),
                          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.info.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                          ),
                          child: Text(
                            '${product.variants.length} var.',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.info,
                              fontWeight: FontWeight.w600,
                              fontSize: isSmall ? 8 : 10,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (product.barcode != null && product.barcode!.isNotEmpty)
                    Text(
                      'SKU: ${product.barcode}',
                      style: AppTypography.caption.copyWith(
                        color: isArchived ? Colors.grey.shade500 : AppColors.textMuted,
                        fontSize: isSmall ? 10 : 12,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            // Price
            Expanded(
              flex: 1,
              child: Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '₱${product.price.toStringAsFixed(2)}',
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: isArchived ? FontWeight.w400 : FontWeight.w600,
                    color: isArchived ? Colors.grey.shade600 : AppColors.textPrimary,
                    fontSize: isSmall ? 12 : 14,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            // Stock
            Expanded(
              flex: 1,
              child: Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                  decoration: BoxDecoration(
                    color: isArchived
                        ? Colors.grey.shade200
                        : lowStock
                            ? const Color(0xFFFEF3C7)
                            : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                  ),
                  child: Text(
                    totalStock.toString(),
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: isArchived
                          ? FontWeight.normal
                          : lowStock
                              ? FontWeight.w600
                              : FontWeight.normal,
                      color: isArchived
                          ? Colors.grey.shade600
                          : lowStock
                              ? const Color(0xFFB45309)
                              : AppColors.textPrimary,
                      fontSize: isSmall ? 12 : 14,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            // Status (new column)
            Expanded(
              flex: 1,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isSmall ? 2 : 4,
                  vertical: isSmall ? 1 : 2,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                  border: Border.all(color: statusColor.withValues(alpha: 0.3), width: 0.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      statusIcon,
                      size: isSmall ? 10 : 12,
                      color: statusColor,
                    ),
                    const SizedBox(width: 2),
                    Flexible(
                      child: Text(
                        statusLabel,
                        style: AppTypography.labelSmall.copyWith(
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                          fontSize: isSmall ? 8 : 10,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            // Actions
            Expanded(
              flex: 2,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: Icon(
                      PhosphorIcons.eye,
                      size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                    ),
                    color: AppColors.info,
                    onPressed: () => showDialog(
                      context: context,
                      builder: (_) => ProductDetailDialog(
                        product: product,
                        onEdit: () => _showProductForm(context, product),
                      ),
                    ),
                    splashRadius: 20,
                    tooltip: 'View Details',
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(
                      minWidth: isSmall ? 24 : 32,
                      minHeight: isSmall ? 24 : 32,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      PhosphorIcons.pencil,
                      size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                    ),
                    color: AppColors.primary,
                    onPressed: () => _showProductForm(context, product),
                    splashRadius: 20,
                    tooltip: 'Edit',
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(
                      minWidth: isSmall ? 24 : 32,
                      minHeight: isSmall ? 24 : 32,
                    ),
                  ),
                  if (!isArchived)
                    IconButton(
                      icon: Icon(
                        PhosphorIcons.archive,
                        size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                      ),
                      color: AppColors.textSecondary,
                      onPressed: () => _confirmArchive(context, product.id),
                      splashRadius: 20,
                      tooltip: 'Archive',
                      padding: EdgeInsets.zero,
                      constraints: BoxConstraints(
                        minWidth: isSmall ? 24 : 32,
                        minHeight: isSmall ? 24 : 32,
                      ),
                    )
                  else
                    IconButton(
                      icon: Icon(
                        PhosphorIcons.archive,
                        size: isSmall ? AppDimensions.iconSmall : AppDimensions.iconMedium,
                      ),
                      color: AppColors.success,
                      onPressed: () => _confirmUnarchive(context, product.id),
                      splashRadius: 20,
                      tooltip: 'Unarchive',
                      padding: EdgeInsets.zero,
                      constraints: BoxConstraints(
                        minWidth: isSmall ? 24 : 32,
                        minHeight: isSmall ? 24 : 32,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Shared Widgets ──────────────────────────────────────────────
  Widget _headerLabel(
    String text, {
    int flex = 1,
    Alignment alignment = Alignment.centerLeft,
    required bool isSmall,
  }) {
    return Expanded(
      flex: flex,
      child: Align(
        alignment: alignment,
        child: Text(
          text,
          style: AppTypography.labelLarge.copyWith(
            fontWeight: FontWeight.w600,
            color: const Color(0xFF475569),
            fontSize: isSmall ? 10 : 13,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      color: AppColors.borderLight,
      child: const Icon(
        PhosphorIcons.image,
        color: AppColors.textMuted,
        size: AppDimensions.iconMedium,
      ),
    );
  }

  // ─── Actions ──────────────────────────────────────────────────
  void _showProductForm(BuildContext context, Product? product) {
    showDialog(
      context: context,
      builder: (_) => ProductFormDialog(
        product: product,
        onSave: () {
          Provider.of<ProductProvider>(context, listen: false)
              .loadProducts(includeArchived: true);
        },
      ),
    );
  }

  void _confirmArchive(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Archive Product'),
        content: const Text('This product will be archived and hidden from the cashier dashboard.\nYou can unarchive it later.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final provider = Provider.of<ProductProvider>(context, listen: false);
              try {
                await provider.archiveProduct(id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Product archived successfully')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Archive failed: $e'), backgroundColor: AppColors.error),
                  );
                }
              }
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
  }

  void _confirmUnarchive(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Unarchive Product'),
        content: const Text('This product will be restored and visible in the cashier dashboard.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final provider = Provider.of<ProductProvider>(context, listen: false);
              try {
                await provider.unarchiveProduct(id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Product unarchived successfully')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Unarchive failed: $e'), backgroundColor: AppColors.error),
                  );
                }
              }
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.success),
            child: const Text('Unarchive'),
          ),
        ],
      ),
    );
  }
}